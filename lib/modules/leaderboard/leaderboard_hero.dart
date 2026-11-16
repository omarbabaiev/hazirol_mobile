import 'package:hazirol_mobile/data/models/leaderboard_models.dart';

/// Shared Hero tag between board tiles and the public profile route.
String leaderboardAvatarHeroTag(LeaderboardEntry entry) {
  final id = entry.photoFileId?.trim();
  if (id != null && id.isNotEmpty) return 'lb-avatar-$id';
  return 'lb-avatar-${entry.rank}-${entry.label}';
}
