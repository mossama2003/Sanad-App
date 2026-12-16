class LeaderboardModel {
  final int rank;
  final String name;
  final int xp;
  final bool isCurrentUser;
  final int? profileId;
  final String? avatar;

  const LeaderboardModel({
    required this.rank,
    required this.name,
    required this.xp,
    this.isCurrentUser = false,
    this.profileId,
    this.avatar,
  });

  String get initials {
    final letters = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.substring(0, 1))
        .join()
        .toUpperCase();

    return letters.isEmpty ? '?' : letters;
  }
}
