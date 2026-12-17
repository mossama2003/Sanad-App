import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sanad_app/core/constant/app_assets.dart';
import 'package:sanad_app/core/shared/widgets/custom_icon.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/constant/app_size.dart';
import '../../../../../core/style/app_colors.dart';
import '../../../../../core/helper/app_toast.dart';

class AppInfoScreen extends StatelessWidget {
  const AppInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final backgroundColor = theme.scaffoldBackgroundColor;

    final channels = [
      _ChannelEntry(
        labelKey: 'shared.app_info.whatsapp',
        icon: AppIcons.whatsApp,
        color: const Color(0xFF25D366),
        url: 'https://wa.me/201000000000',
      ),
      _ChannelEntry(
        labelKey: 'shared.app_info.email',
        icon: AppIcons.gmail,
        color: AppColors.laserBlue,
        url: 'mailto:support@sanad.app',
        copyValue: 'support@sanad.app',
      ),
      _ChannelEntry(
        labelKey: 'shared.app_info.facebook',
        icon: AppIcons.facebook,
        color: const Color(0xFF1877F2),
        url: 'https://facebook.com/sanadapp',
      ),
      _ChannelEntry(
        labelKey: 'shared.app_info.instagram',
        icon: AppIcons.instagram,
        color: const Color(0xFFE1306C),
        url: 'https://instagram.com/sanadapp',
      ),
      _ChannelEntry(
        labelKey: 'shared.app_info.tiktok',
        icon: AppIcons.tiktok,
        color: textColor,
        url: 'https://tiktok.com/@sanadapp',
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
              'shared.app_info.title'.tr(),
              style: TextStyle(
                fontSize: AppSize.font(22),
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            SizedBox(height: AppSize.getHeight(4)),
            Text(
              'shared.app_info.desc'.tr(),
              style: TextStyle(
                fontSize: AppSize.font(14),
                fontWeight: FontWeight.w400,
                color: textColor.withValues(alpha: .55),
              ),
            ),
            SizedBox(height: AppSize.getHeight(24)),
            Expanded(
              child: ListView.separated(
                itemCount: channels.length,
                separatorBuilder: (context, index) =>
                    SizedBox(height: AppSize.getHeight(12)),
                itemBuilder: (context, index) {
                  final entry = channels[index];
                  return _ChannelCard(entry: entry);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelEntry {
  const _ChannelEntry({
    required this.labelKey,
    required this.icon,
    required this.color,
    required this.url,
    this.copyValue,
  });

  final String labelKey;
  final String icon;
  final Color color;
  final String url;
  final String? copyValue;
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.entry});

  final _ChannelEntry entry;

  Future<void> _open() async {
    final uri = Uri.parse(entry.url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      AppToast.error('shared.app_info.open_failed'.tr());
    }
  }

  void _copy() {
    final value = entry.copyValue ?? entry.url;
    Clipboard.setData(ClipboardData(text: value));
    AppToast.success('shared.app_info.copied'.tr());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final cardColor = theme.cardColor;

    return GestureDetector(
      onTap: _open,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(AppSize.getSize(16)),
          border: Border.all(
            color: entry.color.withValues(alpha: .2),
            width: 1,
          ),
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
                child: CustomIcon(
                  icon: entry.icon,
                  width: AppSize.getSize(22),
                  height: AppSize.getSize(22),
                  withColor: true,
                ),
              ),
            ),
            SizedBox(width: AppSize.getWidth(14)),
            Expanded(
              child: Text(
                entry.labelKey.tr(),
                style: TextStyle(
                  fontSize: AppSize.font(15),
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            if (entry.copyValue != null)
              GestureDetector(
                onTap: _copy,
                child: Container(
                  padding: EdgeInsets.all(AppSize.getSize(8)),
                  decoration: BoxDecoration(
                    color: textColor.withValues(alpha: .06),
                    borderRadius: BorderRadius.circular(AppSize.getSize(8)),
                  ),
                  child: Icon(
                    Icons.copy_rounded,
                    size: AppSize.getSize(16),
                    color: textColor.withValues(alpha: .5),
                  ),
                ),
              ),
            if (entry.copyValue != null) SizedBox(width: AppSize.getWidth(8)),
            Container(
              padding: EdgeInsets.all(AppSize.getSize(8)),
              decoration: BoxDecoration(
                color: entry.color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(AppSize.getSize(8)),
              ),
              child: Icon(
                Icons.arrow_outward_rounded,
                size: AppSize.getSize(16),
                color: entry.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
