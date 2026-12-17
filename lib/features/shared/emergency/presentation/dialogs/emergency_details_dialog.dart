import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/shared/widgets/custom_button.dart';
import '../../../../../core/shared/dialogs/confirm_dialog.dart';
import '../../../../../core/shared/widgets/custom_icon.dart';
import '../../../../../core/helper/app_navigator.dart';
import '../../../../../core/constant/app_assets.dart';
import '../../data/params/emergency_param.dart';
import '../../data/models/emergency_model.dart';
import '../../../../../core/constant/app_size.dart';
import '../../../../../core/helper/app_toast.dart';
import '../../../../../core/style/app_colors.dart';
import '../forms/report_emergency_form.dart';
import '../controllers/emergency_cubit.dart';
import '../helpers/emergency_helpers.dart';

class EmergencyDetailsDialog extends StatelessWidget {
  const EmergencyDetailsDialog({
    super.key,
    required this.emergency,
    required this.emergencyCubit,
    required this.isOrg,
    required this.currentUserId,
  });

  final EmergencyModel emergency;
  final EmergencyCubit emergencyCubit;
  final bool isOrg;
  final int? currentUserId;

  // ============================================================
  // Actions
  // ============================================================

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());

    try {
      final opened = await launchUrl(uri);

      if (!opened) {
        AppToast.error('shared.emergency.card.call_failed'.tr());
      }
    } catch (_) {
      AppToast.error('shared.emergency.card.call_failed'.tr());
    }
  }

  Future<void> _openLocation(String url) async {
    final uri = Uri.tryParse(url.trim());

    if (uri == null) {
      AppToast.error('shared.emergency.card.no_location'.tr());
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        AppToast.error('shared.emergency.card.no_location'.tr());
      }
    } catch (_) {
      AppToast.error('shared.emergency.card.no_location'.tr());
    }
  }

  void _share(EmergencyModel e) {
    final buffer = StringBuffer()
      ..writeln(e.name)
      ..writeln(e.description);

    if (e.locationText.isNotEmpty) {
      buffer.writeln(e.locationText);
    }

    final url = e.location?.url ?? '';

    if (url.isNotEmpty) {
      buffer.writeln(url);
    }

    if (e.contactPhone.isNotEmpty) {
      buffer.writeln(e.contactPhone);
    }

    SharePlus.instance.share(
      ShareParams(text: buffer.toString().trim(), subject: e.name),
    );
  }

  // ============================================================
  // Edit Emergency
  // ============================================================

  void _editEmergency(BuildContext context, EmergencyModel e) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrganizationEmergencyForm(
          emergencyCubit: emergencyCubit,
          emergency: e,
        ),
      ),
    );
  }

  // ============================================================
  // Complete Emergency (one-way — active → inactive only)
  // ============================================================

  Future<void> _confirmComplete(BuildContext context, EmergencyModel e) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: 'shared.emergency.card.complete_title'.tr(),
        message: 'shared.emergency.card.complete_message'.tr(),
        confirmText: 'shared.emergency.card.complete_confirm'.tr(),
        cancelText: 'shared.emergency.card.delete_cancel'.tr(),
        isDestructive: false,
        onConfirm: () {},
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    final param = UpdateEmergencyParam.statusOnly(active: false);

    final success = await emergencyCubit.updateEmergency(
      e.id,
      param,
      context: context,
    );

    if (!context.mounted) return;

    if (success) {
      AppToast.success('shared.emergency.card.status_updated'.tr());
    } else {
      AppToast.error('shared.emergency.card.status_update_failed'.tr());
    }
  }

  // ============================================================
  // Delete Emergency
  // ============================================================

  void _deleteEmergency(BuildContext context, EmergencyModel e) {
    showDialog<void>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: 'shared.emergency.card.delete_title'.tr(),
        message: 'shared.emergency.card.delete_message'.tr(),
        confirmText: 'shared.emergency.card.delete_confirm'.tr(),
        cancelText: 'shared.emergency.card.delete_cancel'.tr(),
        isDestructive: true,
        onConfirm: () async {
          final success = await emergencyCubit.deleteEmergency(e.id);

          if (!context.mounted) return;

          if (success) {
            AppToast.success('shared.emergency.card.delete_success'.tr());

            AppNavigator.pop();
          } else {
            AppToast.error('shared.emergency.card.delete_failed'.tr());
          }
        },
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================

  Widget _chip(String label, Color color) {
    return Container(
      padding: AppSize.padding(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: AppSize.font(12),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final textColor = theme.colorScheme.onSurface;
    final secondaryColor = textColor.withValues(alpha: .6);

    final dialogColor =
        theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface;

    return BlocBuilder<EmergencyCubit, EmergencyState>(
      bloc: emergencyCubit,
      builder: (context, state) {
        final e = emergencyCubit.findById(emergency.id) ?? emergency;

        final urgencyColor = EmergencyHelpers.urgencyColor(e.urgency);

        final location = e.locationText;
        final locationUrl = e.location?.url ?? '';

        final percent = (e.progress * 100).round();

        final isOwner =
            isOrg &&
            (e.creator?.id == currentUserId || emergencyCubit.isMine(e.id));

        final canJoin = !isOrg;
        final hasLocation = locationUrl.isNotEmpty;

        final showActions = !isOwner && (canJoin || hasLocation);

        final isJoining = emergencyCubit.isJoining(e.id);
        final joinDisabled = e.joined || e.isFull || !e.active;

        final joinTitle = e.joined
            ? 'shared.emergency.card.joined'.tr()
            : e.isFull
            ? 'shared.emergency.card.full'.tr()
            : 'shared.emergency.card.join'.tr();

        return Dialog(
          backgroundColor: dialogColor,
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),

          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.85,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==================================================
                // Image Slider + Fixed Badge + Fixed Close Button
                // ==================================================
                SizedBox(
                  height: AppSize.getHeight(210),
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _EmergencyDetailsImageCarousel(
                        imageUrls: e.attachments
                            .where(
                              (attachment) =>
                                  attachment.isImage &&
                                  attachment.url.isNotEmpty,
                            )
                            .map((attachment) => attachment.url)
                            .toList(),
                        fallbackUrl: e.coverUrl ?? '',
                        fallbackColor: urgencyColor,
                      ),

                      // Gradient overlay
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [.35, 1],
                              colors: [
                                Colors.black.withValues(alpha: .12),
                                Colors.black.withValues(alpha: .35),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Fixed urgency badge
                      Positioned(
                        top: AppSize.getHeight(12),
                        left: AppSize.getWidth(12),
                        child: IgnorePointer(
                          child: EmergencyBadge(
                            label: EmergencyHelpers.urgencyLabel(e.urgency),
                            color: urgencyColor,
                            icon: AppIcons.siren,
                          ),
                        ),
                      ),

                      // Fixed close button
                      Positioned(
                        top: AppSize.getHeight(10),
                        right: AppSize.getWidth(10),
                        child: Material(
                          color: Colors.white.withValues(alpha: .95),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).pop(),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: CustomIcon(
                                icon: AppIcons.close,
                                color: AppColors.black,
                                width: AppSize.getSize(16),
                                height: AppSize.getSize(16),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ==================================================
                // Fixed Content Area
                // ==================================================
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return ClipRect(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: Padding(
                              padding: AppSize.padding(all: 20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Title
                                  Text(
                                    e.name,
                                    style: TextStyle(
                                      fontSize: AppSize.font(20),
                                      fontWeight: FontWeight.w700,
                                      color: textColor,
                                    ),
                                  ),

                                  // Creator
                                  if ((e.creator?.name ?? '').isNotEmpty) ...[
                                    SizedBox(height: AppSize.getHeight(8)),
                                    Row(
                                      children: [
                                        CustomIcon(
                                          icon: AppIcons.organization,
                                          color: urgencyColor,
                                          width: AppSize.getSize(16),
                                          height: AppSize.getSize(16),
                                        ),
                                        SizedBox(width: AppSize.getWidth(6)),
                                        Expanded(
                                          child: Text(
                                            e.creator!.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: AppSize.font(15),
                                              fontWeight: FontWeight.w500,
                                              color: urgencyColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  SizedBox(height: AppSize.getHeight(14)),

                                  // Time + Location + Category
                                  Wrap(
                                    spacing: AppSize.getWidth(14),
                                    runSpacing: AppSize.getHeight(8),
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CustomIcon(
                                            icon: AppIcons.time,
                                            color: secondaryColor,
                                            width: AppSize.getSize(15),
                                            height: AppSize.getSize(15),
                                          ),
                                          SizedBox(width: AppSize.getWidth(5)),
                                          Text(
                                            EmergencyHelpers.timeAgo(e.created),
                                            style: TextStyle(
                                              fontSize: AppSize.font(13),
                                              color: secondaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (location.isNotEmpty)
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: AppSize.getWidth(170),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              CustomIcon(
                                                icon: AppIcons.location,
                                                color: secondaryColor,
                                                width: AppSize.getSize(15),
                                                height: AppSize.getSize(15),
                                              ),
                                              SizedBox(
                                                width: AppSize.getWidth(5),
                                              ),
                                              Flexible(
                                                child: Text(
                                                  location,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: AppSize.font(13),
                                                    color: secondaryColor,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      _chip(
                                        EmergencyHelpers.categoryLabel(
                                          e.category,
                                        ),
                                        AppColors.primary,
                                      ),
                                    ],
                                  ),

                                  SizedBox(height: AppSize.getHeight(14)),

                                  // Description
                                  Text(
                                    e.description,
                                    style: TextStyle(
                                      fontSize: AppSize.font(15),
                                      height: 1.4,
                                      color: secondaryColor,
                                    ),
                                  ),

                                  // Skills / Blood Type / Certifications
                                  if (e.skills.isNotEmpty ||
                                      e.bloodType != null ||
                                      e.certifications.isNotEmpty) ...[
                                    SizedBox(height: AppSize.getHeight(14)),
                                    Wrap(
                                      spacing: AppSize.getWidth(8),
                                      runSpacing: AppSize.getHeight(8),
                                      children: [
                                        for (final skill in e.skills)
                                          _chip(skill, AppColors.laserBlue),
                                        if (e.bloodType != null)
                                          _chip(
                                            'shared.emergency.card.blood_type'
                                                .tr(args: [e.bloodType!]),
                                            AppColors.red,
                                          ),
                                        for (final certification
                                            in e.certifications)
                                          _chip(
                                            certification,
                                            AppColors.grey800,
                                          ),
                                      ],
                                    ),
                                  ],

                                  SizedBox(height: AppSize.getHeight(18)),

                                  // Volunteers
                                  Row(
                                    children: [
                                      CustomIcon(
                                        icon: AppIcons.community,
                                        color: urgencyColor,
                                        width: AppSize.getSize(18),
                                        height: AppSize.getSize(18),
                                      ),
                                      SizedBox(width: AppSize.getWidth(6)),
                                      Text(
                                        'shared.emergency.card.volunteers'.tr(),
                                        style: TextStyle(
                                          fontSize: AppSize.font(15),
                                          fontWeight: FontWeight.w500,
                                          color: textColor,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${e.joiners} / ${e.volunteers} ($percent%)',
                                        style: TextStyle(
                                          fontSize: AppSize.font(15),
                                          fontWeight: FontWeight.w700,
                                          color: textColor,
                                        ),
                                      ),
                                    ],
                                  ),

                                  SizedBox(height: AppSize.getHeight(10)),

                                  Builder(
                                    builder: (ctx) {
                                      final barHeight = AppSize.getHeight(8);
                                      final trackColor =
                                          Theme.of(ctx).brightness ==
                                              Brightness.dark
                                          ? Colors.white.withValues(alpha: .1)
                                          : Colors.black.withValues(alpha: .08);
                                      return ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          barHeight,
                                        ),
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween<double>(
                                            begin: 0,
                                            end: e.progress.clamp(0.0, 1.0),
                                          ),
                                          duration: const Duration(
                                            milliseconds: 700,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, value, _) {
                                            return LinearProgressIndicator(
                                              value: value,
                                              minHeight: barHeight,
                                              backgroundColor: trackColor,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    urgencyColor,
                                                  ),
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),

                                  // Phone
                                  if (e.contactPhone.isNotEmpty) ...[
                                    SizedBox(height: AppSize.getHeight(18)),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => _callPhone(e.contactPhone),
                                      child: Padding(
                                        padding: AppSize.padding(vertical: 4),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CustomIcon(
                                              icon: AppIcons.phone,
                                              color: secondaryColor,
                                              width: AppSize.getSize(18),
                                              height: AppSize.getSize(18),
                                            ),
                                            SizedBox(
                                              width: AppSize.getWidth(10),
                                            ),
                                            Text(
                                              EmergencyHelpers.formatPhone(
                                                e.contactPhone,
                                              ),
                                              style: TextStyle(
                                                fontSize: AppSize.font(15),
                                                color: textColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],

                                  SizedBox(height: AppSize.getHeight(14)),

                                  Divider(
                                    thickness: .5,
                                    height: 1,
                                    color: theme.dividerColor,
                                  ),

                                  SizedBox(height: AppSize.getHeight(16)),

                                  // Join + Location (Volunteer)
                                  if (showActions)
                                    Row(
                                      children: [
                                        if (canJoin)
                                          Expanded(
                                            child: Opacity(
                                              opacity: joinDisabled ? .5 : 1,
                                              child: CustomButton(
                                                loading: isJoining,
                                                title: joinTitle,
                                                height: AppSize.getHeight(45),
                                                bgColor: urgencyColor,
                                                onTap: joinDisabled || isJoining
                                                    ? null
                                                    : () => emergencyCubit
                                                          .joinEmergency(e.id),
                                              ),
                                            ),
                                          ),
                                        if (canJoin && hasLocation)
                                          SizedBox(width: AppSize.getWidth(10)),
                                        if (hasLocation)
                                          Expanded(
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(30),
                                              onTap: () =>
                                                  _openLocation(locationUrl),
                                              child: Container(
                                                height: AppSize.getHeight(45),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(30),
                                                  border: Border.all(
                                                    color: AppColors.primary,
                                                    width: 1.2,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons.near_me_outlined,
                                                      color: AppColors.primary,
                                                      size: AppSize.getSize(18),
                                                    ),
                                                    SizedBox(
                                                      width: AppSize.getWidth(
                                                        6,
                                                      ),
                                                    ),
                                                    Text(
                                                      'shared.emergency.card.location'
                                                          .tr(),
                                                      style: TextStyle(
                                                        color:
                                                            AppColors.primary,
                                                        fontSize: AppSize.font(
                                                          14,
                                                        ),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),

                                  // ====================================================
                                  // Owner Actions: Share + Edit + Delete + Complete tile
                                  // ====================================================
                                  if (isOwner) ...[
                                    // Complete tile (one-way: active → inactive only)
                                    if (e.active)
                                      _CompleteStatusTile(
                                        urgencyColor: urgencyColor,
                                        textColor: textColor,
                                        secondaryColor: secondaryColor,
                                        onConfirm: () =>
                                            _confirmComplete(context, e),
                                      )
                                    else
                                      _CompletedBanner(
                                        textColor: textColor,
                                        secondaryColor: secondaryColor,
                                      ),

                                    SizedBox(height: AppSize.getHeight(15)),

                                    // Share + Edit + Delete row
                                    Row(
                                      children: [
                                        // Share icon button
                                        InkWell(
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                          onTap: () => _share(e),
                                          child: Container(
                                            width: AppSize.getWidth(42),
                                            height: AppSize.getHeight(42),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: CustomIcon(
                                              icon: AppIcons.share,
                                              color: AppColors.primary,
                                              width: AppSize.getSize(18),
                                              height: AppSize.getSize(18),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: AppSize.getWidth(8)),

                                        // Edit button (expanded)
                                        if (e.active)
                                          Expanded(
                                            child: CustomButton(
                                              title:
                                                  'shared.emergency.card.manage'
                                                      .tr(),
                                              height: AppSize.getHeight(42),
                                              icon: AppIcons.edit,
                                              iconSize: AppSize.getSize(18),
                                              bgColor: AppColors.primary,
                                              textColor: AppColors.white,
                                              onTap: () =>
                                                  _editEmergency(context, e),
                                            ),
                                          ),

                                        if (e.active)
                                          SizedBox(width: AppSize.getWidth(8)),

                                        // Delete icon button
                                        InkWell(
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                          onTap: () =>
                                              _deleteEmergency(context, e),
                                          child: Container(
                                            width: AppSize.getWidth(42),
                                            height: AppSize.getHeight(42),
                                            decoration: BoxDecoration(
                                              color: AppColors.red.withValues(
                                                alpha: 0.1,
                                              ),
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: CustomIcon(
                                              icon: AppIcons.delete,
                                              color: AppColors.red,
                                              width: AppSize.getSize(18),
                                              height: AppSize.getSize(18),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Share button (non-owner)
                                  if (!isOwner) ...[
                                    SizedBox(
                                      height: AppSize.getHeight(
                                        showActions ? 8 : 0,
                                      ),
                                    ),
                                    Center(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () => _share(e),
                                        child: Padding(
                                          padding: AppSize.padding(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              CustomIcon(
                                                icon: AppIcons.share,
                                                color: textColor,
                                                width: AppSize.getSize(16),
                                                height: AppSize.getSize(16),
                                              ),
                                              SizedBox(
                                                width: AppSize.getWidth(8),
                                              ),
                                              Text(
                                                'shared.emergency.card.share'
                                                    .tr(),
                                                style: TextStyle(
                                                  fontSize: AppSize.font(15),
                                                  fontWeight: FontWeight.w500,
                                                  color: textColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// Complete Status Tile (one-way — tap to confirm, then lock)
// ============================================================================

class _CompleteStatusTile extends StatelessWidget {
  const _CompleteStatusTile({
    required this.urgencyColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onConfirm,
  });

  final Color urgencyColor;
  final Color textColor;
  final Color secondaryColor;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onConfirm,
      child: Container(
        padding: AppSize.padding(all: 12),
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.radio_button_unchecked_rounded,
              color: urgencyColor,
              size: AppSize.getSize(22),
            ),
            SizedBox(width: AppSize.getWidth(10)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'shared.emergency.card.complete_title'.tr(),
                    style: TextStyle(
                      color: textColor,
                      fontSize: AppSize.font(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: AppSize.getHeight(2)),
                  Text(
                    'shared.emergency.card.complete_tap_hint'.tr(),
                    style: TextStyle(
                      color: secondaryColor,
                      fontSize: AppSize.font(11),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: secondaryColor,
              size: AppSize.getSize(20),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Completed Banner (read-only — shown after emergency is marked complete)
// ============================================================================

class _CompletedBanner extends StatelessWidget {
  const _CompletedBanner({
    required this.textColor,
    required this.secondaryColor,
  });

  final Color textColor;
  final Color secondaryColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSize.padding(all: 12),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: Colors.green,
            size: AppSize.getSize(22),
          ),
          SizedBox(width: AppSize.getWidth(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'shared.emergency.card.locked'.tr(),
                  style: TextStyle(
                    color: textColor,
                    fontSize: AppSize.font(14),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: AppSize.getHeight(2)),
                Text(
                  'shared.emergency.card.completed_message'.tr(),
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: AppSize.font(11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Image Carousel
// ============================================================================

class _EmergencyDetailsImageCarousel extends StatefulWidget {
  const _EmergencyDetailsImageCarousel({
    required this.imageUrls,
    required this.fallbackUrl,
    required this.fallbackColor,
  });

  final List<String> imageUrls;
  final String fallbackUrl;
  final Color fallbackColor;

  @override
  State<_EmergencyDetailsImageCarousel> createState() =>
      _EmergencyDetailsImageCarouselState();
}

class _EmergencyDetailsImageCarouselState
    extends State<_EmergencyDetailsImageCarousel> {
  late final PageController _pageController;

  Timer? _autoScrollTimer;
  int _currentPage = 0;

  List<String> get _images {
    final images = widget.imageUrls
        .where((url) => url.trim().isNotEmpty)
        .toList();

    if (images.isNotEmpty) return images;

    if (widget.fallbackUrl.trim().isNotEmpty) {
      return [widget.fallbackUrl];
    }

    return [];
  }

  @override
  void initState() {
    super.initState();

    _pageController = PageController();
    _startAutoScroll();
  }

  @override
  void didUpdateWidget(covariant _EmergencyDetailsImageCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.imageUrls != widget.imageUrls ||
        oldWidget.fallbackUrl != widget.fallbackUrl) {
      _currentPage = 0;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;

        _pageController.jumpToPage(0);
        _restartAutoScroll();
      });
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();

    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _images.length <= 1) return;
      if (!_pageController.hasClients) return;

      final position = _pageController.position;

      if (position.isScrollingNotifier.value) return;

      final nextPage = (_currentPage + 1) % _images.length;

      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _restartAutoScroll() {
    _startAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;

    if (images.isEmpty) {
      return Container(
        color: widget.fallbackColor.withValues(alpha: .12),
        alignment: Alignment.center,
        child: Icon(
          Icons.image_not_supported_outlined,
          color: widget.fallbackColor,
          size: AppSize.getSize(42),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pageController,
          physics: const PageScrollPhysics(),
          itemCount: images.length,
          onPageChanged: (index) {
            setState(() {
              _currentPage = index;
            });
          },
          itemBuilder: (context, index) {
            return CachedNetworkImage(
              imageUrl: images[index],
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: (_, _) {
                return Container(
                  color: widget.fallbackColor.withValues(alpha: .12),
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: AppSize.getSize(26),
                    height: AppSize.getSize(26),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: widget.fallbackColor,
                    ),
                  ),
                );
              },
              errorWidget: (_, _, _) {
                return Container(
                  color: widget.fallbackColor.withValues(alpha: .12),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: widget.fallbackColor,
                    size: AppSize.getSize(38),
                  ),
                );
              },
            );
          },
        ),

        // Page indicators
        if (images.length > 1)
          Positioned(
            bottom: AppSize.getHeight(10),
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (index) {
                  final isActive = index == _currentPage;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: EdgeInsets.symmetric(
                      horizontal: AppSize.getWidth(3),
                    ),
                    width: isActive
                        ? AppSize.getWidth(18)
                        : AppSize.getWidth(6),
                    height: AppSize.getHeight(6),
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }),
              ),
            ),
          ),
      ],
    );
  }
}
