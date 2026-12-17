import 'package:sanad_app/core/shared/widgets/custom_icon.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sanad_app/core/constant/app_assets.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/constant/app_size.dart';
import '../../../../../core/style/app_colors.dart';

class StreakTrackerCard extends StatelessWidget {
  const StreakTrackerCard({super.key});

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final secondaryColor = textColor.withValues(alpha: .6);

    return Container(
      width: double.infinity,
      padding: AppSize.padding(all: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: textColor.withValues(alpha: .12),
          width: .7,
        ),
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
        children: [
          Row(
            children: [
              CustomIcon(
                icon: AppIcons.fire,
                color: const Color(0xFFFF6B35),
                width: AppSize.getWidth(20),
                height: AppSize.getHeight(20),
              ),
              SizedBox(width: AppSize.getWidth(6)),
              Text(
                'shared.rewards.streak_tracker'.tr(),
                style: TextStyle(
                  fontSize: AppSize.font(16),
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const Spacer(),
              Text(
                'shared.rewards.longest'.tr(),
                style: TextStyle(
                  fontSize: AppSize.font(12),
                  color: secondaryColor,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSize.getHeight(16)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _days
                .map(
                  (d) => Column(
                children: [
                  Container(
                    width: AppSize.getSize(38),
                    height: AppSize.getSize(38),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFF8C00),
                          Color(0xFFFF4500),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: CustomIcon(
                        icon: AppIcons.fire,
                        color: AppColors.white,
                        width: AppSize.getWidth(20),
                        height: AppSize.getHeight(20),
                      ),
                    ),
                  ),
                  SizedBox(height: AppSize.getHeight(6)),
                  Text(
                    d,
                    style: TextStyle(
                      fontSize: AppSize.font(11),
                      color: secondaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
                .toList(),
          ),
          SizedBox(height: AppSize.getHeight(12)),
          Text(
            'shared.rewards.volunteer_today'.tr(),
            style: TextStyle(
              fontSize: AppSize.font(12),
              color: secondaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
