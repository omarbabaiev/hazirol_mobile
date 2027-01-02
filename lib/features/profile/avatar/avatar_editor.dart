import 'dart:math';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'avatar_style.dart';
import 'avatar_view.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

enum _Section {
  avatar('AVATAR'),
  outfits('KOSTYUMLAR');

  const _Section(this.label);
  final String label;
}

enum _Part {
  skin('Dəri', Icons.face_rounded, [Feature.skin]),
  clothes('Geyim', PhosphorIconsBold.tShirt, [Feature.shirt, Feature.top]),
  expression('Mimika', Icons.sentiment_satisfied_alt_rounded,
      [Feature.eyes, Feature.mouth]),
  hair('Saç', Icons.content_cut_rounded, [Feature.hairColor, Feature.hair]),
  glasses('Eynək', PhosphorIconsBold.eyeglasses, [Feature.glasses]),
  accessories('Aksesuarlar', Icons.headphones_rounded, [Feature.accessory]),
  facialHair('Saqqal və bığ', Icons.face_6_rounded,
      [Feature.beard, Feature.mustache]),
  details('Detallar', Icons.auto_awesome_rounded, [Feature.detail]),
  background('Fon', Icons.palette_outlined, [Feature.backdrop]);

  const _Part(this.label, this.icon, this.features);
  final String label;
  final IconData icon;
  final List<Feature> features;
}

class AvatarEditor extends StatefulWidget {
  const AvatarEditor(
      {super.key, required this.initial, required this.xp, required this.save});
  final AvatarStyle initial;
  final int xp;
  final Future<void> Function(AvatarStyle) save;
  @override
  State<AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<AvatarEditor> {
  late AvatarStyle draft = widget.initial;
  late _Section section =
      draft.outfit == 0 ? _Section.avatar : _Section.outfits;
  _Part part = _Part.skin;
  int faceTab = 0;
  final history = <AvatarStyle>[];
  bool saving = false;
  bool get dirty => widget.initial != draft;
  int get lockedAt =>
      requiredXp(draft.outfit) > widget.xp ? requiredXp(draft.outfit) : 0;

  void change(AvatarStyle next) {
    if (next == draft || saving) return;
    AppHaptics.select();
    setState(() {
      history.add(draft);
      draft = next;
    });
  }

  AvatarStyle candidate(Feature feature, int i) {
    var next = draft.withChoice(feature, i);
    // Remove the costume when it hides the selected layer.
    final editsHair = feature == Feature.hair || feature == Feature.hairColor;
    if (feature == Feature.top ||
        feature == Feature.shirt ||
        (feature == Feature.accessory && isHeadAccessory(i)) ||
        (editsHair && (draft.outfit == 1 || wearsScarf(draft.outfit)))) {
      next = next.withChoice(Feature.outfit, 0);
    }
    if (feature == Feature.outfit &&
        i != 0 &&
        isHeadAccessory(draft[Feature.accessory])) {
      next = next.withChoice(Feature.accessory, 0);
    }
    if (feature == Feature.eyes && hidesEyes(draft[Feature.glasses])) {
      next = next.withChoice(Feature.glasses, 0);
    }
    if (feature == Feature.hairColor && draft[Feature.hair] == 0) {
      next = next.withChoice(Feature.hair, 1);
    }
    return next;
  }

  Future<void> save() async {
    if (saving || !dirty || lockedAt != 0) return;
    setState(() => saving = true);
    try {
      await widget.save(draft);
      if (!mounted) return;
      AppHaptics.success();
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showIziNotice(
        context,
        e is ApiException ? e.message : 'Avatar saxlanmadı. Yenidən cəhd et.',
      );
    }
  }

  Future<void> close() async {
    if (saving) return;
    if (dirty) {
      final discard = await showIziExitDialog(context,
          title: 'Dəyişiklikləri silək?',
          message: 'Çıxsan, əvvəlki avatarın qalacaq.',
          stayLabel: 'Davam et');
      if (!mounted || discard != true) return;
    }
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = draft.color(Feature.backdrop);
    final foreground =
        ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
            ? Colors.white
            : AppColors.lightText;
    final duration = Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 180);
    return PopScope<bool>(
      canPop: !dirty && !saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) close();
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        appBar: AppBar(
            backgroundColor: bg,
            iconTheme: IconThemeData(color: foreground),
            foregroundColor: foreground,
            scrolledUnderElevation: 0,
            leading: IziCloseButton(onPressed: close),
            titleSpacing: 0,
            centerTitle: true,
            title: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Avatarını yarat',
                    style: TextStyle(color: foreground))),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: TactileButton(
                  key: const Key('avatar_save_button'),
                  label: 'Saxla',
                  isExpanded: false,
                  height: 36,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  variant: TactileButtonVariant.success,
                  onPressed: dirty && lockedAt == 0 && !saving ? save : null,
                ),
              ),
            ]),
        body: SafeArea(
            top: false,
            child: AbsorbPointer(
                absorbing: saving,
                child: LayoutBuilder(builder: (context, c) {
                  final wide = c.maxWidth > c.maxHeight * 1.25;
                  final preview = _preview(bg, duration, c.maxWidth < 360);
                  final panel = _panel(p, duration);
                  if (wide) {
                    return Row(children: [
                      Expanded(flex: 4, child: preview),
                      Expanded(flex: 6, child: panel)
                    ]);
                  }
                  return Column(children: [
                    SizedBox(
                        height: min(340, c.maxHeight * .42), child: preview),
                    Expanded(child: panel)
                  ]);
                }))),
      ),
    );
  }

  Widget _preview(Color bg, Duration duration, bool narrow) {
    return AnimatedContainer(
        duration: duration,
        color: bg,
        child: Stack(fit: StackFit.expand, children: [
          Padding(
              padding: EdgeInsets.symmetric(horizontal: narrow ? 30 : 40),
              child: AvatarView(draft)),
          Positioned(
              left: 8,
              bottom: 10,
              child: IconButton.filledTonal(
                  tooltip: 'Geri al',
                  onPressed: history.isEmpty
                      ? null
                      : () => setState(() => draft = history.removeLast()),
                  icon: const Icon(Icons.undo_rounded),
                  style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: .8),
                      foregroundColor: AppColors.lightText,
                      disabledBackgroundColor: Colors.white38,
                      disabledForegroundColor: Colors.black26))),
          Positioned(
              right: 8,
              bottom: 10,
              child: IconButton.filledTonal(
                  tooltip: 'Təsadüfi görünüş',
                  onPressed: () => change(draft.shuffle(Random())),
                  icon: const Icon(Icons.casino_rounded),
                  style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: .85),
                      foregroundColor: AppColors.lightText))),
          if (lockedAt != 0)
            Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                    margin: const EdgeInsets.fromLTRB(56, 0, 56, 14),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                        color: AppColors.darkBackground,
                        borderRadius: BorderRadius.circular(14)),
                    child: Text('$lockedAt XP-də açılır',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500)))),
        ]));
  }

  Color _activeInk(AppPalette p) =>
      p.brightness == Brightness.dark ? p.primary : const Color(0xff914600);

  Widget _looks(AppPalette p) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(children: [
          for (final i in [1, 0]) ...[
            if (i == 0) const SizedBox(width: 12),
            Expanded(child: Builder(builder: (context) {
              final selected = draft[Feature.look] == i;
              final sample = draft.withLook(i).withChoice(Feature.outfit, 0);
              return Semantics(
                  selected: selected,
                  button: true,
                  child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => change(draft.withLook(i)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: selected ? p.primaryTint : p.surface,
                            border: Border.all(
                                width: 2,
                                color: selected ? p.primary : p.border)),
                        child: Row(children: [
                          SizedBox.square(
                              dimension: 48, child: AvatarView(sample)),
                          const SizedBox(width: 6),
                          Expanded(
                              child: FittedBox(
                                  alignment: Alignment.centerLeft,
                                  fit: BoxFit.scaleDown,
                                  child: Text(Feature.look.labels[i],
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium))),
                          if (selected)
                            Icon(Icons.check_circle_rounded,
                                size: 18, color: _activeInk(p)),
                        ]),
                      )));
            })),
          ]
        ]));
  }

  Widget _panel(AppPalette p, Duration duration) {
    final paired = section == _Section.avatar &&
        (part == _Part.expression || part == _Part.facialHair);
    final features = switch (section) {
      _Section.avatar when paired => [part.features[faceTab]],
      _Section.avatar => part.features,
      _Section.outfits => [Feature.outfit],
    };
    return Column(children: [
      Row(children: [
        for (final tab in _Section.values)
          Expanded(
              child: InkWell(
                  onTap: () => setState(() => section = tab),
                  child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  width: section == tab ? 4 : 2,
                                  color:
                                      section == tab ? p.primary : p.border))),
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(tab.label,
                              style: TextStyle(
                                  color:
                                      section == tab ? _activeInk(p) : p.muted,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: .6)))))),
      ]),
      if (section == _Section.avatar)
        SizedBox(
            height: 54,
            child: LayoutBuilder(
                builder: (context, width) =>
                    ListView(scrollDirection: Axis.horizontal, children: [
                      for (final tab in _Part.values)
                        Builder(
                            builder: (ctx) => SizedBox(
                                width: max(
                                    48, width.maxWidth / _Part.values.length),
                                child: DecoratedBox(
                                    decoration: BoxDecoration(
                                        border: Border(
                                            bottom: BorderSide(
                                                color: tab == part
                                                    ? p.primary
                                                    : p.border,
                                                width: tab == part ? 3 : 1))),
                                    child: IconButton(
                                        tooltip: tab.label,
                                        isSelected: part == tab,
                                        onPressed: () {
                                          Scrollable.ensureVisible(ctx,
                                              alignment: .5,
                                              duration: duration);
                                          setState(() {
                                            part = tab;
                                            faceTab = 0;
                                          });
                                        },
                                        icon: Icon(tab.icon,
                                            size: 26,
                                            color: part == tab
                                                ? _activeInk(p)
                                                : p.muted))))),
                    ]))),
      if (paired)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final (i, f) in part.features.indexed)
                ButtonSegment(value: i, label: Text(f.title)),
            ],
            selected: {faceTab},
            onSelectionChanged: (value) => setState(() => faceTab = value.single),
          ),
        ),
      Expanded(
          child: ListView(
              key: ValueKey(
                  paired ? features.single.name : section == _Section.avatar ? part.name : section.name),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
            if (section == _Section.avatar && part == _Part.skin) _looks(p),
            for (final f in features) ...[
              if (!paired && f != Feature.outfit)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(f.title,
                        style: Theme.of(context).textTheme.titleLarge)),
              _options(f, duration),
              const SizedBox(height: 22),
            ],
          ])),
    ]);
  }

  Widget _options(Feature f, Duration duration) {
    final p = context.palette;
    final colors = f.colors.isNotEmpty;
    final outfits = f == Feature.outfit;
    final strip = colors &&
        f != Feature.skin &&
        f != Feature.backdrop &&
        f != Feature.fabric;
    return LayoutBuilder(builder: (context, c) {
      final columns = colors
          ? (c.maxWidth / 72).ceil().clamp(5, 10)
          : (c.maxWidth / 126).ceil().clamp(3, 6);
      final width = strip ? 58.0 : (c.maxWidth - 10 * (columns - 1)) / columns;
      Widget tile(int i) {
        final choice = candidate(f, i);
        final selected = choice == draft;
        final locked = outfits && requiredXp(i) > widget.xp;
        const names = {
          Feature.skin: [
            'Tünd qəhvəyi',
            'Şabalıdı',
            'Bürünc',
            'Mis',
            'Darçın',
            'İsti qəhvəyi',
            'Karamel',
            'Terrakota',
            'Bal',
            'Qızılı',
            'Somon',
            'Şaftalı',
            'Açıq çəhrayı',
            'Açıq şaftalı',
            'Fil sümüyü'
          ],
          Feature.fabric: [
            'Moruğu',
            'Firuzəyi',
            'Göy',
            'Bənövşəyi',
            'Tünd göy'
          ],
          Feature.shirt: [
            'Narıncı',
            'Sarı',
            'Qırmızı',
            'Çəhrayı',
            'Yasəmən',
            'Göy',
            'Mavi',
            'Firuzəyi',
            'Yaşıl',
            'Tünd göy'
          ],
          Feature.hairColor: [
            'Qara',
            'Tünd qəhvəyi',
            'Şabalıdı',
            'Mis',
            'Kürən',
            'Sarı',
            'Gümüşü',
            'Bənövşəyi',
            'Çəhrayı',
            'Tünd firuzəyi'
          ],
          Feature.backdrop: [
            'Krem',
            'Nanə',
            'Açıq mavi',
            'Yasəmən',
            'Çəhrayı',
            'Açıq yaşıl',
            'Şaftalı',
            'Boz',
            'Boz mavi',
            'Tünd göy'
          ],
        };
        final label = colors ? '${f.title}, ${names[f]![i]}' : f.labels[i];
        final preview = AnimatedContainer(
            duration: duration,
            width: width,
            height: outfits ? width * 1.16 : width,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
                color: selected ? p.primaryTint : p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: selected ? p.primary : p.border,
                    width: selected ? 3 : 2)),
            child: Stack(fit: StackFit.expand, children: [
              if (colors)
                Padding(
                    padding: const EdgeInsets.all(9),
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: choice.color(f),
                            borderRadius: BorderRadius.circular(10))))
              else
                Padding(
                    padding: const EdgeInsets.fromLTRB(3, 4, 3, 0),
                    child: f == Feature.top
                        ? Transform.scale(
                            scale: 1.55,
                            alignment: Alignment.bottomCenter,
                            child: AvatarView(choice))
                        : AvatarView(choice,
                            portrait: !outfits &&
                                f != Feature.hair &&
                                f != Feature.beard &&
                                f != Feature.accessory)),
              if (selected)
                Positioned(
                    top: 2,
                    right: 2,
                    child: CircleAvatar(
                        radius: 9,
                        backgroundColor: p.primary,
                        child: const Icon(Icons.check_rounded,
                            size: 14, color: AppColors.lightText))),
              if (locked)
                Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ColoredBox(
                        color: Colors.black87,
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.lock_rounded,
                                  size: 13, color: Colors.white),
                              Flexible(
                                  child: Text(' ${requiredXp(i)} XP',
                                      style: const TextStyle(
                                          fontSize: AppFontSize.xs,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white)))
                            ]))),
            ]));
        return Semantics(
            label: locked ? '$label, ${requiredXp(i)} XP-də açılır' : label,
            selected: selected,
            button: true,
            child: InkWell(
                key: ValueKey('${f.name}-$i'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => change(choice),
                child: SizedBox(
                    width: width,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      preview,
                      if (outfits ||
                          f == Feature.eyes ||
                          f == Feature.mouth ||
                          f == Feature.beard ||
                          f == Feature.mustache ||
                          f == Feature.top ||
                          f == Feature.accessory ||
                          f == Feature.glasses ||
                          f == Feature.hair)
                        Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                        color: selected
                                            ? _activeInk(p)
                                            : p.muted))),
                    ]))));
      }

      final tiles = [
        for (var i = 0; i < f.count; i++)
          if (f != Feature.detail || (i != 3 && i != 4)) tile(i)
      ];
      if (strip) {
        return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final t in tiles)
                Padding(padding: const EdgeInsets.only(right: 10), child: t)
            ]));
      }
      Widget grid(List<Widget> items) =>
          Wrap(spacing: 10, runSpacing: 14, children: items);
      if (!outfits) return grid(tiles);

      Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 12),
          child: Text(text, style: Theme.of(context).textTheme.titleLarge));

      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        grid(tiles.sublist(0, chef)),
        if (isNationalOutfit(draft.outfit)) ...[
          heading(Feature.fabric.title),
          _options(Feature.fabric, duration),
        ],
        heading('Peşələr'),
        grid(tiles.sublist(chef, wizard)),
        heading('Macəra'),
        grid(tiles.sublist(wizard, cat)),
        heading('Təbiət'),
        grid(tiles.sublist(cat)),
      ]);
    });
  }
}
