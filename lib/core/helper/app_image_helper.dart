import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../style/app_colors.dart';

enum ImageCropPreset {
  avatar, // 1:1, circular UI hint
  cover, // 16:9
  event, // 4:3
  document, // free ratio (national ID etc.)
  free, // free ratio, no UI hint
}

class AppImageHelper {
  AppImageHelper._();

  static final ImagePicker _picker = ImagePicker();

  /// Pick ONE image from [source] and crop it with [preset].
  /// Returns null if user cancels at any step.
  static Future<File?> pickAndCrop({
    required ImageSource source,
    required ImageCropPreset preset,
    String? cropTitle, // localization key; falls back to preset name
  }) async {
    final image = await _picker.pickImage(source: source, imageQuality: 85);

    if (image == null) return null;

    final title = cropTitle != null && cropTitle.isNotEmpty
        ? cropTitle.tr()
        : _defaultTitleForPreset(preset);

    final CropAspectRatio? aspectRatio;
    final CropStyle cropStyle;
    final bool lockAspectRatio;
    final List<CropAspectRatioPreset> presets;

    switch (preset) {
      case ImageCropPreset.avatar:
        aspectRatio = const CropAspectRatio(ratioX: 1, ratioY: 1);
        cropStyle = CropStyle.circle;
        lockAspectRatio = true;
        presets = [CropAspectRatioPreset.square];
        break;
      case ImageCropPreset.cover:
        aspectRatio = const CropAspectRatio(ratioX: 16, ratioY: 9);
        cropStyle = CropStyle.rectangle;
        lockAspectRatio = true;
        presets = [CropAspectRatioPreset.ratio16x9];
        break;
      case ImageCropPreset.event:
        aspectRatio = const CropAspectRatio(ratioX: 4, ratioY: 3);
        cropStyle = CropStyle.rectangle;
        lockAspectRatio = true;
        presets = [CropAspectRatioPreset.ratio4x3];
        break;
      case ImageCropPreset.document:
      case ImageCropPreset.free:
        aspectRatio = null;
        cropStyle = CropStyle.rectangle;
        lockAspectRatio = false;
        presets = [CropAspectRatioPreset.original];
        break;
    }

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: image.path,
      aspectRatio: aspectRatio,
      compressQuality: 85,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: title,
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: Colors.white,
          cropStyle: cropStyle,
          lockAspectRatio: lockAspectRatio,
          aspectRatioPresets: presets,
          initAspectRatio: presets.first,
        ),
        IOSUiSettings(
          title: title,
          cropStyle: cropStyle,
          aspectRatioLockEnabled: lockAspectRatio,
          resetAspectRatioEnabled: !lockAspectRatio,
          aspectRatioPresets: presets,
        ),
      ],
    );

    if (croppedFile == null) return null;

    return File(croppedFile.path);
  }

  /// Pick ONE image from gallery WITHOUT cropping (for document/multi attachments).
  /// Use this for chat image attachments and multi-file pickers.
  static Future<File?> pickOnly({
    required ImageSource source,
    int quality = 85,
  }) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: quality,
    );

    if (image == null) return null;

    return File(image.path);
  }

  /// يقصّ الصور فقط (jpg / jpeg / png) واحدة تلو الأخرى،
  /// ويترك باقي الملفات (pdf / doc) كما هي.
  /// إذا ألغى المستخدم قص صورة، تُتخطى هذه الصورة فقط.
  static Future<List<File>> cropPickedFiles(List<File> files) async {
    final result = <File>[];

    for (final file in files) {
      if (!_isImagePath(file.path)) {
        result.add(file);
        continue;
      }

      final cropped = await _cropFree(file.path);
      if (cropped != null) result.add(cropped);
    }

    return result;
  }

  static bool _isImagePath(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') || p.endsWith('.jpeg') || p.endsWith('.png');
  }

  static Future<File?> _cropFree(String path) async {
    final title = 'core.image.crop_document'.tr();

    final cropped = await ImageCropper().cropImage(
      sourcePath: path,
      compressQuality: 85,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: title,
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: Colors.white,
          cropStyle: CropStyle.rectangle,
          lockAspectRatio: false,
          aspectRatioPresets: [CropAspectRatioPreset.original],
          initAspectRatio: CropAspectRatioPreset.original,
        ),
        IOSUiSettings(
          title: title,
          cropStyle: CropStyle.rectangle,
          aspectRatioLockEnabled: false,
          resetAspectRatioEnabled: true,
          aspectRatioPresets: [CropAspectRatioPreset.original],
        ),
      ],
    );

    if (cropped == null) return null;
    return File(cropped.path);
  }

  static String _defaultTitleForPreset(ImageCropPreset preset) {
    switch (preset) {
      case ImageCropPreset.avatar:
        return 'core.image.crop_avatar'.tr();
      case ImageCropPreset.cover:
        return 'core.image.crop_cover'.tr();
      case ImageCropPreset.event:
        return 'core.image.crop_event'.tr();
      case ImageCropPreset.document:
        return 'core.image.crop_document'.tr();
      case ImageCropPreset.free:
        return 'core.image.crop_document'.tr();
    }
  }
}
