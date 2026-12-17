import 'dart:async';
import 'dart:io';

import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../../core/helper/app_image_helper.dart';
import 'package:sanad_app/core/shared/widgets/custom_button.dart';
import 'package:sanad_app/core/shared/widgets/custom_field_text.dart';
import 'package:sanad_app/core/validator/app_validators.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/constant/app_size.dart';
import '../../../../../core/helper/app_toast.dart';
import '../../../../../core/shared/widgets/custom_field_dropdown.dart';
import '../../../../../core/style/app_colors.dart';
import '../../data/models/emergency_model.dart';
import '../../data/params/emergency_param.dart';
import '../controllers/emergency_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:dio/dio.dart';

class OrganizationEmergencyForm extends StatefulWidget {
  final EmergencyCubit emergencyCubit;
  final EmergencyModel? emergency;

  const OrganizationEmergencyForm({
    super.key,
    required this.emergencyCubit,
    this.emergency,
  });

  bool get isEditing => emergency != null;

  @override
  State<OrganizationEmergencyForm> createState() =>
      _OrganizationEmergencyFormState();
}

class _OrganizationEmergencyFormState extends State<OrganizationEmergencyForm> {
  EmergencyCubit get cubit => widget.emergencyCubit;

  bool get isEditing => cubit.isEditing;

  bool get hasLocation => cubit.hasLocation;

  String? get locationUrl => cubit.locationUrl;

  int get _currentEmergencyPhotosCount => cubit.currentEmergencyPhotosCount;

  int get _currentSupportingDocumentsCount =>
      cubit.currentSupportingDocumentsCount;

  @override
  void initState() {
    super.initState();

    final emergency = widget.emergency;

    if (emergency != null) {
      cubit.fillFormForEditing(emergency);
    } else {
      cubit.clearForm();
    }
  }

  // ============================================================
  // Limit Message
  // ============================================================

  void _showAttachmentLimitMessage({required String type, required int max}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'shared.cases.upload_max'.tr(
              namedArgs: {'max': '$max', 'type': type},
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // Pick Emergency Photos
  // ============================================================

  Future<void> _pickEmergencyPhotos() async {
    final remaining = cubit.remainingEmergencyPhotos;

    if (remaining <= 0) {
      _showAttachmentLimitMessage(
        type: 'photos',
        max: cubit.maxEmergencyPhotos,
      );
      return;
    }

    final file = await AppImageHelper.pickAndCrop(
      source: ImageSource.gallery,
      preset: ImageCropPreset.free,
    );

    if (file == null || !mounted) return;

    setState(() {
      final availableSlots =
          cubit.maxEmergencyPhotos - cubit.emergencyPhotos.length;

      if (availableSlots <= 0) return;

      cubit.emergencyPhotos.add(file);
    });
  }

  // ============================================================
  // Pick Supporting Documents
  // ============================================================

  Future<void> _pickSupportingDocuments() async {
    final remaining = cubit.remainingSupportingDocuments;

    if (remaining <= 0) {
      _showAttachmentLimitMessage(
        type: 'supporting documents',
        max: cubit.maxSupportingDocuments,
      );
      return;
    }

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
      allowMultiple: true,
    );

    if (files.isEmpty) return;

    final validFiles = files
        .where((file) => file.path != null)
        .take(remaining)
        .toList();

    final totalValidFiles = files.where((file) => file.path != null).length;

    final skippedCount = totalValidFiles - validFiles.length;

    if (skippedCount > 0) {
      _showAttachmentLimitMessage(
        type: 'supporting documents',
        max: cubit.maxSupportingDocuments,
      );
    }

    if (!mounted || validFiles.isEmpty) return;

    setState(() {
      final availableSlots =
          cubit.maxSupportingDocuments - cubit.supportingDocuments.length;

      if (availableSlots <= 0) return;

      cubit.supportingDocuments.addAll(
        validFiles.take(availableSlots).map((file) => File(file.path!)),
      );
    });
  }

  // ============================================================
  // Pick Current Location (GPS)
  // ============================================================

  Future<void> _pickCurrentLocation() async {
    if (cubit.isLocating) return;

    setState(() {
      cubit.isLocating = true;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        AppToast.error('shared.emergency.gps_disabled'.tr());
        return;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        AppToast.error('shared.emergency.location_permission_forever'.tr());
        return;
      }

      if (permission == LocationPermission.denied) {
        AppToast.error('shared.emergency.location_permission_denied'.tr());
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      setState(() {
        cubit.latitude = position.latitude;
        cubit.longitude = position.longitude;
      });
    } on TimeoutException {
      AppToast.error('shared.emergency.location_failed'.tr());
    } catch (e) {
      debugPrint('GET EMERGENCY LOCATION ERROR: $e');
      AppToast.error('shared.emergency.location_failed'.tr());
    } finally {
      if (mounted) {
        setState(() {
          cubit.isLocating = false;
        });
      }
    }
  }

  // ============================================================
  // Pick Location from Map
  // ============================================================

  Future<void> _pickLocationFromMap() async {
    // الإحداثيات الابتدائية: لو عنده موقع GPS حالي استخدمه، وإلا القاهرة
    final initialLat = cubit.latitude ?? 30.0444;
    final initialLng = cubit.longitude ?? 31.2357;

    final result = await Navigator.of(context).push<Map<String, double>>(
      MaterialPageRoute(
        builder: (_) => _MapPickerPage(
          initialLatitude: initialLat,
          initialLongitude: initialLng,
        ),
      ),
    );

    if (result == null || !mounted) return;

    setState(() {
      cubit.latitude = result['lat'];
      cubit.longitude = result['lng'];
    });
  }

  // ============================================================
  // Toggle Skill
  // ============================================================

  void _toggleSkill(String skill) {
    setState(() {
      if (!cubit.selectedSkills.remove(skill)) {
        cubit.selectedSkills.add(skill);
      }
    });
  }

  // ============================================================
  // Submit
  // ============================================================

  Future<void> _submit() async {
    if (!cubit.formKey.currentState!.validate()) return;

    if (!hasLocation) {
      AppToast.error('shared.emergency.reports.location_required'.tr());
      return;
    }

    final certifications = cubit.certificationsController.text
        .split(RegExp(r'[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final bloodType =
        cubit.selectedBloodType.value == null ||
            cubit.selectedBloodType.value == 'Any'
        ? null
        : cubit.selectedBloodType.value;

    final newAttachments = <File>[
      ...cubit.emergencyPhotos,
      ...cubit.supportingDocuments,
    ];

    FocusScope.of(context).unfocus();

    if (isEditing) {
      final emergency = widget.emergency!;

      final param = UpdateEmergencyParam(
        name: cubit.titleController.text.trim(),
        description: cubit.descriptionController.text.trim(),
        category: cubit.selectedCategory.value!,
        urgency: cubit.selectedUrgency.value!,
        contactPhone: cubit.contactController.text.trim(),
        volunteers: int.tryParse(cubit.volunteersController.text.trim()),
        skills: cubit.selectedSkills.toList(),
        certifications: certifications,
        locationDescription: cubit.locationController.text.trim().isNotEmpty
            ? cubit.locationController.text.trim()
            : null,
        locationUrl: locationUrl ?? emergency.location?.url,
        bloodType: bloodType,
        attachments: newAttachments,
        deletedAttachmentIds: cubit.deletedAttachmentIds.toList(),
      );

      final success = await widget.emergencyCubit.updateEmergency(
        emergency.id,
        param,
        context: context,
      );

      if (success && mounted) {
        Navigator.pop(context);
      }

      return;
    }

    final param = CreateEmergencyParam(
      name: cubit.titleController.text.trim(),
      description: cubit.descriptionController.text.trim(),
      category: cubit.selectedCategory.value!,
      urgency: cubit.selectedUrgency.value!,
      contactPhone: cubit.contactController.text.trim(),
      volunteers: int.tryParse(cubit.volunteersController.text.trim()),
      skills: cubit.selectedSkills.toList(),
      certifications: certifications,
      locationDescription: cubit.locationController.text.trim().isNotEmpty
          ? cubit.locationController.text.trim()
          : null,
      locationUrl: locationUrl,
      bloodType: bloodType,
      attachments: newAttachments,
    );

    widget.emergencyCubit.createEmergency(param);
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final titleColor =
        theme.textTheme.bodyMedium?.color ?? AppColors.textPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,

        leading: IconButton(
          onPressed: () {
            if (widget.emergencyCubit.isCreatingEmergency) return;
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.red,
            size: AppSize.getSize(20),
          ),
        ),

        title: Text(
          isEditing
              ? 'shared.emergency.edit_title'.tr()
              : 'shared.emergency.title'.tr(),
          style: TextStyle(
            fontSize: AppSize.font(18),
            fontWeight: FontWeight.w600,
            color: Colors.red,
          ),
        ),

        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.red),
      ),

      body: BlocListener<EmergencyCubit, EmergencyState>(
        bloc: widget.emergencyCubit,

        listener: (context, state) {
          if (state is EmergencyCreated) {
            Navigator.pop(context);
          }
        },

        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),

            padding: AppSize.padding(
              horizontal: AppSize.getWidth(16),
              top: AppSize.getHeight(10),
              bottom: AppSize.getHeight(30),
            ),

            child: Form(
              key: cubit.formKey,

              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  // Page Title
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'shared.emergency.reports.title'.tr(),
                      style: TextStyle(
                        fontSize: AppSize.font(24),
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),

                  SizedBox(height: AppSize.getHeight(6)),

                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'shared.emergency.desc'.tr(),
                      style: TextStyle(
                        fontSize: AppSize.font(14),
                        fontWeight: FontWeight.w300,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: .65,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: AppSize.getHeight(24)),

                  // Emergency Title
                  CustomFieldText(
                    controller: cubit.titleController,
                    title: 'shared.emergency.reports.emergency_title'.tr(),
                    hintText: 'shared.emergency.reports.brief'.tr(),
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    validator: AppValidators.required,
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Category
                  CustomFieldDropdown<String>(
                    title: 'shared.emergency.reports.category'.tr(),
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    hintText: 'shared.emergency.reports.select_category'.tr(),
                    validator: AppValidators.dropdownRequired<String>,
                    selected: cubit.selectedCategory,
                    items: cubit.categories.map((category) {
                      return DropdownItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (_) {},
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Description
                  CustomFieldText(
                    controller: cubit.descriptionController,
                    title: 'shared.emergency.reports.description'.tr(),
                    hintText: 'shared.emergency.reports.detailed'.tr(),
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    minLines: 5,
                    validator: AppValidators.required,
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Urgency
                  CustomFieldDropdown<String>(
                    title: 'shared.emergency.reports.urgency_level'.tr(),
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    hintText: 'shared.emergency.reports.select_urgency'.tr(),
                    validator: AppValidators.dropdownRequired<String>,
                    selected: cubit.selectedUrgency,
                    items: cubit.urgencyLevels.map((level) {
                      return DropdownItem(value: level, child: Text(level));
                    }).toList(),
                    onChanged: (_) {},
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // ============================================================
                  // Location Section
                  // ============================================================
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'shared.emergency.reports.location'.tr(),
                      style: TextStyle(
                        fontSize: AppSize.font(15),
                        color: titleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  SizedBox(height: AppSize.getHeight(10)),

                  // ---- اسم/وصف الموقع (نصي) ----
                  CustomFieldText(
                    controller: cubit.locationController,
                    title: 'shared.emergency.reports.location_name'.tr(),
                    hintText: 'shared.emergency.reports.location_name_hint'
                        .tr(),
                    titleSize: AppSize.font(14),
                    titleColor: titleColor.withValues(alpha: .75),
                    borderRadius: 20,
                  ),

                  SizedBox(height: AppSize.getHeight(10)),

                  // ---- زرا اختيار الموقع ----
                  Row(
                    children: [
                      // GPS
                      Expanded(
                        child: _LocationOptionButton(
                          icon: Icons.my_location_rounded,
                          label: cubit.isLocating
                              ? 'shared.emergency.reports.getting_location'.tr()
                              : (cubit.latitude != null
                                    ? 'shared.emergency.reports.location_picked'
                                          .tr()
                                    : 'shared.emergency.reports.pick_location'
                                          .tr()),
                          loading: cubit.isLocating,
                          isSelected: cubit.latitude != null,
                          color: AppColors.primary,
                          onTap: _pickCurrentLocation,
                        ),
                      ),

                      SizedBox(width: AppSize.getWidth(10)),

                      // Map Picker
                      Expanded(
                        child: _LocationOptionButton(
                          icon: Icons.map_rounded,
                          label: 'shared.emergency.reports.pick_from_map'.tr(),
                          isSelected:
                              cubit.latitude != null && !cubit.isLocating,
                          color: AppColors.laserBlue,
                          onTap: _pickLocationFromMap,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Volunteers Needed
                  CustomFieldText(
                    controller: cubit.volunteersController,
                    title: 'shared.emergency.reports.volunteers_needed'.tr(),
                    hintText: '20',
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      final error = AppValidators.onlyNumbers(value);
                      if (error != null) return error;

                      if (value != null &&
                          value.isNotEmpty &&
                          value.startsWith('0')) {
                        return 'shared.emergency.reports.number_must_be_positive'
                            .tr();
                      }
                      return null;
                    },
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Required Skills
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'shared.emergency.reports.required_skills'.tr(),
                      style: TextStyle(
                        fontSize: AppSize.font(15),
                        color: titleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  SizedBox(height: AppSize.getHeight(10)),

                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: AppSize.getWidth(8),
                      runSpacing: AppSize.getHeight(8),
                      children: cubit.skills.map((skill) {
                        return _SkillChip(
                          label: skill,
                          selected: cubit.selectedSkills.contains(skill),
                          onTap: () => _toggleSkill(skill),
                        );
                      }).toList(),
                    ),
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Blood Type
                  CustomFieldDropdown<String>(
                    title: 'shared.emergency.reports.required_blood_type'.tr(),
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    hintText: 'shared.emergency.reports.any'.tr(),
                    selected: cubit.selectedBloodType,
                    items: cubit.bloodTypes.map((type) {
                      return DropdownItem(value: type, child: Text(type));
                    }).toList(),
                    onChanged: (_) {},
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Contact
                  CustomFieldText(
                    controller: cubit.contactController,
                    title: 'shared.emergency.reports.contact_info'.tr(),
                    hintText: '1xxxxxxxxx',
                    isRequired: true,
                    titleSize: AppSize.font(15),
                    titleColor: titleColor,
                    borderRadius: 20,
                    keyboardType: TextInputType.phone,
                    prefixText: '+20 ',
                    validator: AppValidators.egyptianPhoneWithoutZero,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                      FilteringTextInputFormatter.deny(RegExp(r'^0')),
                    ],
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Emergency Photos
                  _MultiAttachmentsField(
                    title: 'shared.emergency.reports.upload_images'.tr(),
                    icon: Icons.add_photo_alternate_outlined,
                    maxFiles: cubit.maxEmergencyPhotos,
                    currentFilesCount: _currentEmergencyPhotosCount,
                    existingFiles: cubit.existingPhotos,
                    newFiles: cubit.emergencyPhotos,
                    onAdd: _pickEmergencyPhotos,
                    onRemoveExisting: (attachment) {
                      setState(() {
                        cubit.existingPhotos.remove(attachment);
                        if (attachment.id != null) {
                          cubit.deletedAttachmentIds.add(attachment.id!);
                        }
                      });
                    },
                    onRemoveNew: (index) {
                      setState(() {
                        cubit.emergencyPhotos.removeAt(index);
                      });
                    },
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  // Supporting Documents
                  _MultiAttachmentsField(
                    title: 'shared.emergency.reports.upload_documents'.tr(),
                    icon: Icons.upload_file_outlined,
                    maxFiles: cubit.maxSupportingDocuments,
                    currentFilesCount: _currentSupportingDocumentsCount,
                    existingFiles: cubit.existingDocuments,
                    newFiles: cubit.supportingDocuments,
                    onAdd: _pickSupportingDocuments,
                    onRemoveExisting: (attachment) {
                      setState(() {
                        cubit.existingDocuments.remove(attachment);
                        if (attachment.id != null) {
                          cubit.deletedAttachmentIds.add(attachment.id!);
                        }
                      });
                    },
                    onRemoveNew: (index) {
                      setState(() {
                        cubit.supportingDocuments.removeAt(index);
                      });
                    },
                  ),

                  SizedBox(height: AppSize.getHeight(25)),

                  // Buttons
                  BlocBuilder<EmergencyCubit, EmergencyState>(
                    bloc: widget.emergencyCubit,
                    builder: (context, state) {
                      final isLoading =
                          widget.emergencyCubit.isCreatingEmergency ||
                          widget.emergencyCubit.isUpdatingEmergency;

                      return Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              onTap: isLoading
                                  ? null
                                  : () => Navigator.pop(context),
                              title: 'shared.emergency.reports.cancel'.tr(),
                              textColor: AppColors.primary,
                              bgColor: Colors.transparent,
                              borderColor: AppColors.primary,
                              height: AppSize.getHeight(40),
                            ),
                          ),

                          SizedBox(width: AppSize.getWidth(12)),

                          Expanded(
                            child: CustomButton(
                              loading: isLoading,
                              onTap: isLoading
                                  ? null
                                  : () {
                                      FocusScope.of(context).unfocus();
                                      _submit();
                                    },
                              title:
                                  (isEditing
                                          ? 'shared.emergency.reports.save_changes'
                                          : 'shared.emergency.reports.submit_emergency')
                                      .tr(),
                              textColor: AppColors.white,
                              bgColor: AppColors.red,
                              height: AppSize.getHeight(40),
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  SizedBox(height: AppSize.getHeight(20)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Map Picker Page — خريطة تفاعلية كاملة بـ flutter_map (OpenStreetMap)
// ============================================================================

class _MapPickerPage extends StatefulWidget {
  const _MapPickerPage({
    required this.initialLatitude,
    required this.initialLongitude,
  });

  final double initialLatitude;
  final double initialLongitude;

  @override
  State<_MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<_MapPickerPage> {
  late final MapController _mapController;
  late LatLng _center;
  bool _isLocating = false;

  // ---- Search ----
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounce;
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _center = LatLng(widget.initialLatitude, widget.initialLongitude);
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ---- GPS ----
  Future<void> _goToMyLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        AppToast.error('shared.emergency.gps_disabled'.tr());
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        AppToast.error('shared.emergency.location_permission_denied'.tr());
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      final newPos = LatLng(position.latitude, position.longitude);
      _mapController.move(newPos, 16);
      setState(() => _center = newPos);
    } catch (_) {
      AppToast.error('shared.emergency.location_failed'.tr());
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  // ---- Search with Nominatim ----
  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _searchResults = [];
        _showResults = false;
      });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 600),
      () => _doSearch(query.trim()),
    );
  }

  Future<void> _doSearch(String query) async {
    if (!mounted) return;
    setState(() => _isSearching = true);

    try {
      final dio = Dio();
      final response = await dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'json',
          'limit': '6',
          'addressdetails': '1',
        },
        options: Options(
          headers: {'Accept-Language': 'ar,en', 'User-Agent': 'SanadApp/1.0'},
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (!mounted) return;

      final results = (response.data as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      setState(() {
        _searchResults = results;
        _showResults = results.isNotEmpty;
      });
    } catch (_) {
      if (mounted) setState(() => _searchResults = []);
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _selectResult(Map<String, dynamic> result) {
    final lat = double.tryParse(result['lat']?.toString() ?? '');
    final lng = double.tryParse(result['lon']?.toString() ?? '');
    if (lat == null || lng == null) return;

    final pos = LatLng(lat, lng);
    _mapController.move(pos, 15);
    setState(() {
      _center = pos;
      _showResults = false;
      _searchResults = [];
    });
    _searchController.clear();
    _searchFocus.unfocus();
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMove || event is MapEventMoveEnd) {
      setState(() => _center = event.camera.center);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.red,
            size: AppSize.getSize(20),
          ),
        ),
        title: Text(
          'shared.emergency.reports.location'.tr(),
          style: TextStyle(
            fontSize: AppSize.font(18),
            fontWeight: FontWeight.w600,
            color: AppColors.red,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // ---- الخريطة ----
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 15,
              onMapEvent: _onMapEvent,
              onTap: (_, __) {
                if (_showResults) {
                  setState(() => _showResults = false);
                  _searchFocus.unfocus();
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.sanad.app',
              ),
            ],
          ),

          // ---- Pin ثابت في المنتصف ----
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_pin,
                  color: AppColors.red,
                  size: AppSize.getSize(48),
                  shadows: const [
                    Shadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                Container(
                  width: AppSize.getSize(10),
                  height: AppSize.getSize(4),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
            ),
          ),

          // ---- Search Bar (أعلى الشاشة) ----
          Positioned(
            top: AppSize.getHeight(12),
            left: AppSize.getWidth(12),
            right: AppSize.getWidth(12),
            child: Column(
              children: [
                // حقل البحث
                Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(14),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'ابحث عن مكان...',
                      hintStyle: TextStyle(
                        fontSize: AppSize.font(13),
                        color: textColor.withValues(alpha: .45),
                      ),
                      prefixIcon: _isSearching
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: SizedBox(
                                width: AppSize.getSize(18),
                                height: AppSize.getSize(18),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : Icon(
                              Icons.search_rounded,
                              color: AppColors.primary,
                              size: AppSize.getSize(22),
                            ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close,
                                color: textColor.withValues(alpha: .4),
                                size: AppSize.getSize(18),
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchResults = [];
                                  _showResults = false;
                                });
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: theme.cardColor,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: AppSize.getHeight(12),
                        horizontal: AppSize.getWidth(14),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // نتائج البحث
                if (_showResults && _searchResults.isNotEmpty)
                  Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      constraints: BoxConstraints(
                        maxHeight: AppSize.getHeight(260),
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.symmetric(
                          vertical: AppSize.getHeight(6),
                        ),
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: textColor.withValues(alpha: .08),
                        ),
                        itemBuilder: (context, i) {
                          final item = _searchResults[i];
                          final displayName =
                              item['display_name']?.toString() ?? '';
                          // اختصر الاسم — السطر الأول فقط
                          final parts = displayName.split(',');
                          final title = parts.first.trim();
                          final subtitle = parts.length > 1
                              ? parts.skip(1).take(2).join(',').trim()
                              : '';

                          return ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.location_on_outlined,
                              color: AppColors.red,
                              size: AppSize.getSize(20),
                            ),
                            title: Text(
                              title,
                              style: TextStyle(
                                fontSize: AppSize.font(13),
                                fontWeight: FontWeight.w600,
                                color: textColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: subtitle.isNotEmpty
                                ? Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: AppSize.font(11),
                                      color: textColor.withValues(alpha: .55),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            onTap: () => _selectResult(item),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // ---- زر موقعي (أسفل اليمين) ----
          Positioned(
            bottom: AppSize.getHeight(130),
            right: AppSize.getWidth(16),
            child: FloatingActionButton.small(
              heroTag: 'my_location',
              onPressed: _goToMyLocation,
              backgroundColor: theme.cardColor,
              child: _isLocating
                  ? SizedBox(
                      width: AppSize.getSize(18),
                      height: AppSize.getSize(18),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : Icon(
                      Icons.my_location_rounded,
                      color: AppColors.primary,
                      size: AppSize.getSize(20),
                    ),
            ),
          ),

          // ---- شريط أسفل الشاشة ----
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: AppSize.padding(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .10),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                        size: AppSize.getSize(14),
                      ),
                      SizedBox(width: AppSize.getWidth(6)),
                      Expanded(
                        child: Text(
                          'shared.emergency.reports.location_hint'.tr(),
                          style: TextStyle(
                            fontSize: AppSize.font(12),
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppSize.getHeight(8)),
                  Row(
                    children: [
                      Icon(
                        Icons.location_pin,
                        color: AppColors.red,
                        size: AppSize.getSize(18),
                      ),
                      SizedBox(width: AppSize.getWidth(6)),
                      Text(
                        '${_center.latitude.toStringAsFixed(6)}, '
                        '${_center.longitude.toStringAsFixed(6)}',
                        style: TextStyle(
                          fontSize: AppSize.font(13),
                          color: textColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppSize.getHeight(10)),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop({
                        'lat': _center.latitude,
                        'lng': _center.longitude,
                      }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: AppSize.padding(vertical: 14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_rounded, size: AppSize.getSize(18)),
                          SizedBox(width: AppSize.getWidth(8)),
                          Text(
                            'shared.emergency.reports.confirm'.tr(),
                            style: TextStyle(
                              fontSize: AppSize.font(15),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Location Option Button
// ============================================================================

class _LocationOptionButton extends StatelessWidget {
  const _LocationOptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    this.isSelected = false,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool isSelected;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: AppSize.getHeight(72),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: .12)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: .5)
                : color.withValues(alpha: .25),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              SizedBox(
                width: AppSize.getSize(22),
                height: AppSize.getSize(22),
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            else
              Icon(icon, color: color, size: AppSize.getSize(22)),
            SizedBox(height: AppSize.getHeight(6)),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppSize.font(12),
                color: color,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Multi Attachments Field
// ============================================================================

class _MultiAttachmentsField extends StatelessWidget {
  final String title;
  final IconData icon;
  final int maxFiles;
  final int currentFilesCount;

  final List<EmergencyAttachment> existingFiles;
  final List<File> newFiles;

  final VoidCallback onAdd;
  final void Function(EmergencyAttachment attachment) onRemoveExisting;
  final void Function(int index) onRemoveNew;

  const _MultiAttachmentsField({
    required this.title,
    required this.icon,
    required this.maxFiles,
    required this.currentFilesCount,
    required this.existingFiles,
    required this.newFiles,
    required this.onAdd,
    required this.onRemoveExisting,
    required this.onRemoveNew,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final secondaryColor = textColor.withValues(alpha: .65);
    final borderColor = textColor.withValues(alpha: .18);

    final canAdd = currentFilesCount < maxFiles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: AppSize.font(15),
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
            Text(
              '$currentFilesCount/$maxFiles',
              style: TextStyle(
                fontSize: AppSize.font(11),
                color: secondaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        SizedBox(height: AppSize.getHeight(8)),
        Wrap(
          spacing: AppSize.getWidth(8),
          runSpacing: AppSize.getHeight(8),
          children: [
            for (final attachment in existingFiles)
              _ExistingAttachmentChip(
                attachment: attachment,
                icon: icon,
                onRemove: () => onRemoveExisting(attachment),
              ),
            for (int i = 0; i < newFiles.length; i++)
              _AttachmentChip(
                name: newFiles[i].path.split('/').last,
                icon: icon,
                onRemove: () => onRemoveNew(i),
              ),
            if (canAdd)
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  width: AppSize.getSize(90),
                  height: AppSize.getSize(90),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add,
                        color: secondaryColor,
                        size: AppSize.getSize(24),
                      ),
                      SizedBox(height: AppSize.getHeight(4)),
                      Text(
                        'shared.emergency.reports.add_file'.tr(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppSize.font(11),
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ExistingAttachmentChip extends StatelessWidget {
  final EmergencyAttachment attachment;
  final IconData icon;
  final VoidCallback onRemove;

  const _ExistingAttachmentChip({
    required this.attachment,
    required this.icon,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final url = attachment.url;

    return Container(
      width: AppSize.getSize(90),
      height: AppSize.getSize(90),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: textColor.withValues(alpha: .18)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: AppSize.padding(all: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (attachment.isImage && url.isNotEmpty)
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          url,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            icon,
                            color: textColor.withValues(alpha: .65),
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(
                      icon,
                      color: textColor.withValues(alpha: .65),
                      size: AppSize.getSize(24),
                    ),
                  SizedBox(height: AppSize.getHeight(4)),
                  Text(
                    attachment.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppSize.font(9),
                      color: textColor.withValues(alpha: .75),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close,
                  color: Colors.white,
                  size: AppSize.getSize(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentChip extends StatelessWidget {
  final String name;
  final IconData icon;
  final VoidCallback onRemove;

  const _AttachmentChip({
    required this.name,
    required this.icon,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final secondaryColor = textColor.withValues(alpha: .65);
    final borderColor = textColor.withValues(alpha: .18);

    return Container(
      width: AppSize.getSize(90),
      height: AppSize.getSize(90),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Stack(
        children: [
          Padding(
            padding: AppSize.padding(all: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: secondaryColor, size: AppSize.getSize(22)),
                SizedBox(height: AppSize.getHeight(4)),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppSize.font(9),
                    color: secondaryColor,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close,
                  color: Colors.white,
                  size: AppSize.getSize(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Skill Chip
// ============================================================================

class _SkillChip extends StatelessWidget {
  const _SkillChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: AppSize.padding(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppSize.font(12),
            fontWeight: FontWeight.w500,
            color: selected ? AppColors.white : AppColors.primary,
          ),
        ),
      ),
    );
  }
}
