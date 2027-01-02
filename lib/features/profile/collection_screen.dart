import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Shared layout for medal and achievement collections.
class CollectionScreen extends StatelessWidget {
  const CollectionScreen({
    super.key,
    required this.title,
    required this.earned,
    required this.total,
    required this.itemCount,
    required this.itemBuilder,
    this.controls,
    this.empty,
  });

  final String title;
  final int earned;
  final int total;
  final int itemCount;
  final Widget Function(BuildContext context, int index, double size)
      itemBuilder;
  final Widget? controls;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Divider(height: 2, thickness: 2, color: p.border),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                Row(children: [
                  const AppSvgIcon(AppIconAssets.crown, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(children: [
                    Row(children: [
                      Expanded(
                          child: Text('Kolleksiyam',
                              style: text.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800))),
                      Text('$earned / $total',
                          style: text.labelLarge?.copyWith(
                              color: p.muted, fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 7),
                    ChunkyProgressBar(value: total == 0 ? 0 : earned / total),
                  ])),
                ]),
                if (controls != null) controls!,
                const SizedBox(height: 28),
                if (itemCount == 0 && empty != null)
                  empty!
                else
                  LayoutBuilder(builder: _grid),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, BoxConstraints constraints) {
    final scale = MediaQuery.textScalerOf(context).scale(14);
    final columns = scale > 24
        ? 1
        : scale > 17 || constraints.maxWidth < 280
            ? 2
            : 3;
    final width = constraints.maxWidth / columns;
    final size = math.min(width - 14, 110.0);
    return Wrap(runSpacing: 22, children: [
      for (var i = 0; i < itemCount; i++)
        SizedBox(width: width, child: itemBuilder(context, i, size)),
    ]);
  }
}

class CollectionTile extends StatefulWidget {
  const CollectionTile({
    super.key,
    required this.title,
    required this.status,
    required this.earned,
    required this.art,
    required this.onTap,
  });
  final String title;
  final String status;
  final bool earned;
  final Widget art;
  final VoidCallback onTap;

  @override
  State<CollectionTile> createState() => _CollectionTileState();
}

class _CollectionTileState extends State<CollectionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '${widget.title}, ${widget.status}',
      onTap: widget.onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        highlightColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        onHighlightChanged:
            reduced ? null : (pressed) => setState(() => _pressed = pressed),
        onTap: widget.onTap,
        child: Column(children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 100),
            scale: _pressed && !reduced ? .92 : 1,
            child: widget.art,
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(widget.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: AppFontSize.sm,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: widget.earned ? p.ink : p.muted)),
          ),
        ]),
      ),
    );
  }
}
