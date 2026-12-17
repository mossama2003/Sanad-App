import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanad_app/core/constant/app_assets.dart';
import 'package:sanad_app/core/shared/widgets/custom_icon.dart';

import '../../../../../core/constant/app_size.dart';
import '../../../../../core/helper/app_navigator.dart';
import '../../../../../core/style/app_colors.dart';
import '../../../../shared/cases/data/repos/cases_repo.dart';
import '../../../../shared/cases/presentation/controllers/case_cubit.dart';
import '../../../../shared/cases/presentation/screens/submit_case_screen.dart';
import '../../../../shared/emergency/presentation/screens/emergency_screen.dart';
import '../controllers/organization_home_cubit.dart';

class OrganizationQuickActionsSection extends StatelessWidget {
  const OrganizationQuickActionsSection({super.key});

  Future<void> _openCreateCase(BuildContext context) async {
    await AppNavigator.push(
      SubmitCaseScreen(casesCubit: CasesCubit(CasesRepoImpel())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'organization.home.quick_actions.title'.tr(),
          style: TextStyle(
            fontSize: AppSize.font(18),
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),

        SizedBox(height: AppSize.getHeight(12)),

        // NOTE: this Row lives inside a vertical scroll view (unbounded height).
        // `CrossAxisAlignment.stretch` there forces an INFINITE height on its
        // children and breaks the whole page layout. Each card already has a
        // fixed height, so no stretching is needed.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildActionCard(
                context,
                onTap: () {
                  OrganizationHomeCubit.get(context).openEventForm(null);
                },
                icon: AppIcons.events,
                iconColor: AppColors.white,
                bgColor: AppColors.primary,
                label: 'organization.home.quick_actions.create_event'.tr(),
              ),
            ),

            SizedBox(width: AppSize.getWidth(10)),

            Expanded(
              child: _buildActionCard(
                context,
                onTap: () => AppNavigator.push(EmergencyScreen(isOrg: true)),
                icon: AppIcons.cases,
                iconColor: AppColors.white,
                bgColor: AppColors.red,
                label: 'organization.home.quick_actions.emergencies'.tr(),
              ),
            ),

            SizedBox(width: AppSize.getWidth(10)),

            Expanded(
              child: _buildActionCard(
                context,
                onTap: () => _openCreateCase(context),
                icon: AppIcons.file,
                iconColor: AppColors.white,
                bgColor: AppColors.gold,
                label: 'organization.home.quick_actions.create_case'.tr(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String icon,
    required Color iconColor,
    required Color bgColor,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,

      child: Container(
        height: AppSize.getHeight(124),

        padding: AppSize.padding(horizontal: 6, vertical: 16),

        decoration: BoxDecoration(
          color: theme.cardColor,

          borderRadius: BorderRadius.circular(30),

          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(
              alpha: isDark ? .12 : .10,
            ),
          ),

          boxShadow: [
            BoxShadow(
              offset: const Offset(0, 2),

              color: Colors.black.withValues(alpha: isDark ? .35 : .15),

              blurRadius: 8,
            ),
          ],
        ),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Container(
              width: AppSize.getWidth(44),

              height: AppSize.getHeight(44),

              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),

              child: Center(
                child: CustomIcon(
                  icon: icon,

                  color: iconColor,

                  width: AppSize.getSize(22),

                  height: AppSize.getSize(22),
                ),
              ),
            ),

            SizedBox(height: AppSize.getHeight(10)),

            Text(
              label,

              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,

              style: TextStyle(
                fontSize: AppSize.font(12),

                fontWeight: FontWeight.w500,

                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
