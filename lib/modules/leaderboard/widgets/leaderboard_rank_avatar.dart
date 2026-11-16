import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/rank_frame_asset.dart';
import 'package:hazirol_mobile/core/widgets/rank_metal_frame.dart';
import 'package:hazirol_mobile/core/widgets/remote_avatar.dart';

/// Avatar with a painted metal rank frame (I/II/III or diamond).
class LeaderboardRankAvatar extends StatelessWidget {
  const LeaderboardRankAvatar({
    super.key,
    required this.fileId,
    required this.initial,
    required this.xp,
    required this.rankLabel,
    this.rankTier,
    this.rankDivision,
    this.surfaceColor,
    this.size = 48,
  });

  final String? fileId;
  final String initial;
  final int xp;
  final String? rankLabel;

  /// BRONZE | SILVER | GOLD | PLATINUM | DIAMOND — used when [rankLabel] is empty.
  final String? rankTier;

  /// 1–3 when the label has no roman numeral.
  final int? rankDivision;

  /// Kept for call-site compatibility.
  final Color? surfaceColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = rankFrameStyle(
      rankLabel: rankLabel,
      rankTier: rankTier,
      rankDivision: rankDivision,
    );

    if (style == null) {
      return RemoteAvatar(
        fileId: fileId,
        initial: initial,
        xp: xp,
        size: size,
        showProgressRing: false,
        showLevelBadge: false,
        solidPlaceholder: true,
      );
    }

    final avatarSize = size * rankFrameAvatarFrac;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: SizedBox(
              width: avatarSize,
              height: avatarSize,
              child: RemoteAvatar(
                fileId: fileId,
                initial: initial,
                xp: xp,
                size: avatarSize,
                showProgressRing: false,
                showLevelBadge: false,
                solidPlaceholder: true,
              ),
            ),
          ),
          IgnorePointer(
            child: RankMetalFrame(style: style, size: size),
          ),
        ],
      ),
    );
  }
}
