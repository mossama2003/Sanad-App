import 'dart:ui';

import '../../../../../core/style/app_colors.dart';

class XpActivityModel {
  final int? id;
  final String title;
  final String description;
  final int xp;
  final String createdAt;
  final String icon;
  final Color iconColor;
  final Color iconBgColor;

  const XpActivityModel({
    this.id,
    required this.title,
    required this.description,
    required this.xp,
    required this.createdAt,
    required this.icon,
    this.iconColor = AppColors.primary,
    this.iconBgColor = const Color(0x1F6750A4),
  });

  factory XpActivityModel.fromJson(Map<String, dynamic> json) {
    return XpActivityModel(
      id: _toIntOrNull(json['id']),
      title: _firstText([
        json['title'],
        json['name'],
        json['action_display'],
        json['action'],
        json['reason'],
        json['activity'],
        json['source'],
        json['type'],
      ]),
      description: _firstText([
        json['description'],
        json['details'],
        json['note'],
      ]),
      xp: _toInt(json['xp'] ?? json['points'] ?? json['amount']),
      createdAt:
          (json['created'] ?? json['created_at'] ?? json['timestamp'] ?? '')
              .toString(),
      icon: (json['icon'] ?? '').toString(),
    );
  }
}

class LeaderboardModel {
  final int rank;
  final String name;
  final int xp;

  final int? profileId;
  final String? avatar;
  final bool isCurrentUser;

  const LeaderboardModel({
    required this.rank,
    required this.name,
    required this.xp,
    this.isCurrentUser = false,
    this.profileId,
    this.avatar,
  });

  factory LeaderboardModel.fromJson(
    Map<String, dynamic> json, {
    required int rank,
  }) {
    final volunteer = json['volunteer'];

    String name;

    if (volunteer is Map) {
      name =
          (volunteer['name'] ??
                  '${volunteer['first_name'] ?? ''} '
                      '${volunteer['last_name'] ?? ''}')
              .toString()
              .trim();
    } else {
      name = (volunteer ?? json['name'] ?? '').toString();
    }

    return LeaderboardModel(
      rank: rank,
      name: name,
      xp: _toInt(json['xp']),
      profileId: (json['profile_id'] as num?)?.toInt(),
      avatar: json['avatar']?.toString(),
    );
  }
}

/// Returns the first non-empty value. Machine-style ids such as
/// `qr_scan` / `event-join` are turned into readable text ("Qr Scan").
String _firstText(List<dynamic> candidates) {
  for (final candidate in candidates) {
    final text = candidate?.toString().trim() ?? '';

    if (text.isEmpty || text == 'null') continue;

    if (!RegExp(r'^[a-z0-9_\- ]+$').hasMatch(text)) return text;

    return text
        .split(RegExp(r'[_\-\s]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  return '';
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();

  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  return _toInt(value);
}
