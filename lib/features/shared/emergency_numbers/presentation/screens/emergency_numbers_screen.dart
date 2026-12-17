import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/constant/app_size.dart';
import '../../../../../core/style/app_colors.dart';
import '../../../../../core/helper/app_toast.dart';

class EmergencyNumbersScreen extends StatelessWidget {
  const EmergencyNumbersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final backgroundColor = theme.scaffoldBackgroundColor;

    final numbers = [
      _EmergencyEntry(
        labelKey: 'shared.emergency_numbers.ambulance',
        number: '123',
        color: AppColors.red,
      ),
      _EmergencyEntry(
        labelKey: 'shared.emergency_numbers.police',
        number: '122',
        color: AppColors.laserBlue,
      ),
      _EmergencyEntry(
        labelKey: 'shared.emergency_numbers.fire',
        number: '180',
        color: AppColors.bronze,
      ),
      _EmergencyEntry(
        labelKey: 'shared.emergency_numbers.tourist_police',
        number: '126',
        color: AppColors.green,
      ),
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: Padding(
        padding: AppSize.padding(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'shared.emergency_numbers.title'.tr(),
              style: TextStyle(
                fontSize: AppSize.font(22),
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            SizedBox(height: AppSize.getHeight(4)),
            Text(
              'shared.emergency_numbers.desc'.tr(),
              style: TextStyle(
                fontSize: AppSize.font(14),
                fontWeight: FontWeight.w400,
                color: textColor.withValues(alpha: .55),
              ),
            ),
            SizedBox(height: AppSize.getHeight(24)),
            Expanded(
              child: ListView.separated(
                itemCount: numbers.length,
                separatorBuilder: (context, index) =>
                    SizedBox(height: AppSize.getHeight(12)),
                itemBuilder: (context, index) {
                  final entry = numbers[index];
                  return _EmergencyNumberCard(entry: entry);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencyEntry {
  const _EmergencyEntry({
    required this.labelKey,
    required this.number,
    required this.color,
  });

  final String labelKey;
  final String number;
  final Color color;
}

class _EmergencyNumberCard extends StatelessWidget {
  const _EmergencyNumberCard({required this.entry});

  final _EmergencyEntry entry;

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: entry.number);
    if (!await launchUrl(uri)) {
      AppToast.error('shared.emergency_numbers.cant_call'.tr());
    }
  }

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: entry.number));
    AppToast.success('shared.emergency_numbers.copied'.tr());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final cardColor = theme.cardColor;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppSize.getSize(16)),
        border: Border.all(color: entry.color.withValues(alpha: .25), width: 1),
      ),
      padding: AppSize.padding(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: AppSize.getSize(48),
            height: AppSize.getSize(48),
            decoration: BoxDecoration(
              color: entry.color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(AppSize.getSize(12)),
            ),
            child: Center(
              child: Text(
                entry.number,
                style: TextStyle(
                  fontSize: AppSize.font(16),
                  fontWeight: FontWeight.w800,
                  color: entry.color,
                ),
              ),
            ),
          ),
          SizedBox(width: AppSize.getWidth(14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.labelKey.tr(),
                  style: TextStyle(
                    fontSize: AppSize.font(15),
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                SizedBox(height: AppSize.getHeight(2)),
                Text(
                  entry.number,
                  style: TextStyle(
                    fontSize: AppSize.font(13),
                    fontWeight: FontWeight.w400,
                    color: textColor.withValues(alpha: .5),
                  ),
                ),
              ],
            ),
          ),
          _ActionButton(
            label: 'shared.emergency_numbers.call'.tr(),
            color: entry.color,
            onTap: _call,
          ),
          SizedBox(width: AppSize.getWidth(8)),
          _ActionButton(
            label: 'shared.emergency_numbers.copy'.tr(),
            color: textColor.withValues(alpha: .6),
            outlined: true,
            onTap: () => _copy(context),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSize.getWidth(12),
          vertical: AppSize.getHeight(7),
        ),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : color,
          borderRadius: BorderRadius.circular(AppSize.getSize(8)),
          border: Border.all(
            color: outlined ? color : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppSize.font(12),
            fontWeight: FontWeight.w600,
            color: outlined ? color : Colors.white,
          ),
        ),
      ),
    );
  }
}
