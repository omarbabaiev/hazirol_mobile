import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Only the exam cards change while the subject sheet is open.
class IziExamListSkeleton extends StatelessWidget {
  const IziExamListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => IziSkeleton(
        child: Column(children: [
          for (var i = 0; i < 3; i++)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.palette.border, width: 1.5),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(width: 164, height: 18, uniRadius: 9),
                  SizedBox(height: 8),
                  Bone(width: 112, height: 13, uniRadius: 7),
                  SizedBox(height: 12),
                  Bone(width: double.infinity, height: 52, uniRadius: 16),
                ],
              ),
            ),
        ]),
      );
}

class IziInviteSkeleton extends StatelessWidget {
  const IziInviteSkeleton({super.key, required this.direction});

  final Axis direction;

  @override
  Widget build(BuildContext context) {
    const button = Column(children: [
      Bone.square(size: 60, uniRadius: 16),
      SizedBox(height: 10),
      Bone(width: 60, height: 14, uniRadius: 7),
    ]);
    return IziSkeleton(
      label: 'Dəvət kodu yüklənir',
      child: Column(children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: const AspectRatio(aspectRatio: 1, child: Bone(uniRadius: 18)),
        ),
        const SizedBox(height: 10),
        const Bone(width: 84, height: 24, uniRadius: 12),
        const SizedBox(height: 10),
        const Bone(width: 160, height: 14, uniRadius: 7),
        const SizedBox(height: 10),
        const Bone(width: 120, height: 14, uniRadius: 7),
        const SizedBox(height: 20),
        if (direction == Axis.vertical)
          const Column(children: [button, SizedBox(height: 10), button])
        else
          const Row(children: [
            Expanded(child: button),
            SizedBox(width: 8),
            Expanded(child: button),
          ]),
      ]),
    );
  }
}

class IziFaqSkeleton extends StatelessWidget {
  const IziFaqSkeleton({super.key});

  @override
  Widget build(BuildContext context) => IziSkeleton(
        child: Column(children: [
          for (final width in [184.0, 232.0, 156.0])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 19),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                        child: Bone(width: width, height: 16, uniRadius: 8)),
                    const SizedBox(width: 16),
                    const Bone.square(size: 18, uniRadius: 6),
                  ]),
            ),
        ]),
      );
}

class IziDiamondPacksSkeleton extends StatelessWidget {
  const IziDiamondPacksSkeleton({super.key});

  @override
  Widget build(BuildContext context) => IziSkeleton(
        label: 'Paketlər yüklənir',
        child: Column(children: [
          for (var i = 0; i < 5; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(21),
                border: Border.all(color: context.palette.border, width: 2),
              ),
              child: const Row(children: [
                Bone.square(size: 52, uniRadius: 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: 96, height: 16, uniRadius: 8),
                      SizedBox(height: 7),
                      Bone(width: 68, height: 12, uniRadius: 6),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Bone(width: 64, height: 16, uniRadius: 8),
              ]),
            ),
        ]),
      );
}

class IziTransactionsSkeleton extends StatelessWidget {
  const IziTransactionsSkeleton({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) => IziSkeleton(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Bone(width: 84, height: 20, uniRadius: 10),
          const SizedBox(height: 12),
          for (var i = 0; i < rows; i++) ...[
            if (i > 0)
              Divider(height: 2, indent: 64, color: context.palette.border),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 17),
              child: Row(children: [
                Bone.square(size: 38, uniRadius: 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: 146, height: 16, uniRadius: 8),
                      SizedBox(height: 8),
                      Bone(width: 44, height: 12, uniRadius: 6),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Bone(width: 78, height: 16, uniRadius: 8),
                  SizedBox(height: 8),
                  Bone(width: 60, height: 12, uniRadius: 6),
                ]),
              ]),
            ),
          ],
        ]),
      );
}

class IziFriendSuggestionsSkeleton extends StatelessWidget {
  const IziFriendSuggestionsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => IziSkeleton(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 30),
          const Bone(width: 204, height: 16, uniRadius: 8),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(children: [
              for (var i = 0; i < 4; i++)
                Container(
                  width: 156,
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
                  decoration: BoxDecoration(
                    color: context.palette.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(children: [
                    Bone.circle(size: 76),
                    SizedBox(height: 14),
                    Bone(width: 92, height: 16, uniRadius: 8),
                    SizedBox(height: 6),
                    Bone(width: 52, height: 12, uniRadius: 6),
                    SizedBox(height: 14),
                    Bone(width: double.infinity, height: 42, uniRadius: 14),
                  ]),
                ),
            ]),
          ),
        ]),
      );
}
