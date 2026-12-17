import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/constant/app_assets.dart';
import '../../../../../core/constant/app_size.dart';
import '../../../../../core/shared/widgets/custom_icon.dart';
import '../../../../../core/style/app_colors.dart';
import '../../data/models/xp_activity_model.dart' show XpActivityModel;

class RecentXpActivityCard extends StatelessWidget {
  final List<XpActivityModel> activities;

  const RecentXpActivityCard({super.key, required this.activities});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;

    return Container(
      width: double.infinity,
      padding: AppSize.padding(all: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: textColor.withValues(alpha: .12), width: .7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? .2 : .05,
            ),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CustomIcon(
                icon: AppIcons.voltage,
                color: AppColors.sportyViolet,
                width: AppSize.getSize(20),
                height: AppSize.getSize(20),
              ),
              SizedBox(width: AppSize.getWidth(6)),
              Expanded(
                child: Text(
                  'shared.rewards.recent_xp_activity'.tr(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppSize.font(16),
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppSize.getHeight(10)),
          ...activities.map((a) => _XpActivityRow(activity: a)),
        ],
      ),
    );
  }
}

class _XpActivityRow extends StatelessWidget {
  final XpActivityModel activity;

  const _XpActivityRow({required this.activity});

  /// Title -> description -> generic label, so the row is never blank.
  String _title(BuildContext context) {
    if (activity.title.trim().isNotEmpty) return activity.title.trim();

    if (activity.description.trim().isNotEmpty) {
      return activity.description.trim();
    }

    return context.locale.languageCode == 'ar' ? 'نقاط XP مكتسبة' : 'XP earned';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final secondaryColor = textColor.withValues(alpha: .6);

    // No icon from the server -> show the purple lightning bolt.
    final hasIcon = activity.icon.trim().isNotEmpty;

    final iconName = hasIcon ? activity.icon : AppIcons.voltage;
    final iconColor = hasIcon ? activity.iconColor : AppColors.sportyViolet;
    final iconBgColor = hasIcon
        ? activity.iconBgColor
        : AppColors.sportyViolet.withValues(alpha: .12);

    return Padding(
      padding: AppSize.padding(vertical: 8),
      child: Row(
        children: [
          Container(
            width: AppSize.getSize(42),
            height: AppSize.getSize(42),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: CustomIcon(
              icon: iconName,
              color: iconColor,
              width: AppSize.getSize(20),
              height: AppSize.getSize(20),
            ),
          ),
          SizedBox(width: AppSize.getWidth(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppSize.font(14),
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                SizedBox(height: AppSize.getHeight(2)),
                Text(
                  activity.createdAt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppSize.font(12),
                    color: secondaryColor,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: AppSize.padding(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '+${activity.xp} XP',
              style: TextStyle(
                fontSize: AppSize.font(12),
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
