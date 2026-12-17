import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sanad_app/core/helper/app_number_formatter.dart';

import '../../../../../core/constant/app_assets.dart';
import '../../../../../core/constant/app_size.dart';
import '../../../../../core/helper/app_count_up_text.dart';
import '../../../../../core/shared/widgets/custom_icon.dart';
import '../../../../../core/style/app_colors.dart';
import '../controllers/organization_home_cubit.dart';
import '../sections/organization_quick_actions_section.dart';
import '../sections/organization_recently_completed_section.dart';
import '../sections/organization_your_active_events_section.dart';
import '../widgets/organization_home_dashboard_widget.dart';

class OrganizationHomeScreen extends StatefulWidget {
  const OrganizationHomeScreen({super.key});

  @override
  State<OrganizationHomeScreen> createState() => _OrganizationHomeScreenState();
}

class _OrganizationHomeScreenState extends State<OrganizationHomeScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cubit = OrganizationHomeCubit.get(context);

      cubit.getOrganizationHome();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrganizationHomeCubit, OrganizationHomeState>(
      builder: (context, state) {
        final cubit = OrganizationHomeCubit.get(context);

        final home = cubit.home;

        return RefreshIndicator(
          onRefresh: () async {
            await cubit.getOrganizationHome();
          },

          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),

            child: Padding(
              padding: AppSize.padding(horizontal: 12, vertical: 15),

              child: Column(
                children: [
                  OrganizationHomeDashboardWidget(
                    organizationName: home?.organizationName ?? '',
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,

                    children: [
                      _buildStatCard(
                        context,
                        icon: AppIcons.events,
                        iconColor: AppColors.primary,
                        iconBg: AppColors.primary.withValues(alpha: .2),
                        value: home?.activeEventsCount.compact ?? '0',
                        title: 'organization.home.dashboard.active_events'.tr(),
                      ),

                      _buildStatCard(
                        context,
                        icon: AppIcons.completed,
                        iconColor: AppColors.green,
                        iconBg: AppColors.green.withValues(alpha: .2),
                        value: home?.completedEventsCount.compact ?? '0',
                        title: 'organization.home.dashboard.completed'.tr(),
                      ),

                      _buildStatCard(
                        context,
                        icon: AppIcons.community,
                        iconColor: AppColors.laserBlue,
                        iconBg: AppColors.laserBlue.withValues(alpha: .2),
                        value: home?.attendanceCount.compact ?? '0',
                        title: 'organization.home.dashboard.volunteers'.tr(),
                      ),
                    ],
                  ),

                  SizedBox(height: AppSize.getHeight(15)),

                  const OrganizationQuickActionsSection(),

                  SizedBox(height: AppSize.getHeight(15)),

                  OrganizationYourActiveEventsSection(cubit: cubit),

                  SizedBox(height: AppSize.getHeight(8)),

                  OrganizationRecentlyCompletedSection(cubit: cubit),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String icon,
    required Color iconColor,
    required Color iconBg,
    required String value,
    required String title,
  }) {
    final theme = Theme.of(context);
    final numericValue = int.tryParse(value);

    return Container(
      width: AppSize.getWidth(100),
      padding: AppSize.padding(all: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: .08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: AppSize.padding(all: 8),
            decoration: BoxDecoration(shape: BoxShape.circle, color: iconBg),
            child: CustomIcon(
              icon: icon,
              color: iconColor,
              width: AppSize.getSize(20),
              height: AppSize.getSize(20),
            ),
          ),
          SizedBox(height: AppSize.getHeight(5)),
          if (numericValue != null)
            AppCountUpText(
              value: numericValue,
              duration: const Duration(milliseconds: 350),
              style: TextStyle(
                fontSize: AppSize.font(20),
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            )
          else
            Text(
              value,
              style: TextStyle(
                fontSize: AppSize.font(20),
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppSize.font(10),
              fontWeight: FontWeight.w300,
              color: theme.colorScheme.onSurface.withValues(alpha: .6),
            ),
          ),
        ],
      ),
    );
  }
}
