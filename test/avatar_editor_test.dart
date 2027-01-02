import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_editor.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_view.dart';

void main() {
  test('Avatar preferences persist separately for each account', () async {
    final store = MemoryKeyValueStore();
    final avatars = AvatarStore(store);
    expect(Feature.outfit.count, 40);
    expect(Feature.top.count, 24);
    expect(Feature.outfit.labels[19], 'Nar');
    expect(Feature.top.labels[5], 'Şərf');
    final style = const AvatarStyle()
        .withChoice(Feature.hair, 4)
        .withChoice(Feature.eyes, 1)
        .withChoice(Feature.outfit, 1);
    await avatars.save('two', style);
    expect(AvatarStore(store).read('two'), style);
    expect(avatars.read('one'), const AvatarStyle());
    expect(AvatarStyle.read({'hair': -1, 'eyes': 99, 'outfit': 'bad'}),
        const AvatarStyle());
    expect(AvatarStyle.tryParse(null), isNull);
    expect(AvatarStyle.tryParse('bad'), isNull);
    final parsed = AvatarStyle.tryParse({
      'version': 1,
      ...style.toJson(),
    });
    expect(parsed, style);
    expect(style.toBackendJson()['version'], AvatarStyle.schemaVersion);
  });

  test('AvatarStore syncs through AuthRepository without wiping local fallback',
      () async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final userId = auth.currentUser!.id;
    final legacyStyle =
        const AvatarStyle().withChoice(Feature.hair, 5).withChoice(Feature.outfit, 2);
    await store.write(AvatarStyle.key(userId), legacyStyle.toJson());

    final avatars = AvatarStore(store, auth: auth);
    addTearDown(avatars.dispose);
    expect(avatars.hasSaved(userId), isTrue);
    expect(avatars.read(userId), legacyStyle);

    final nextStyle = legacyStyle.withChoice(Feature.glasses, 3);
    await avatars.save(userId, nextStyle);
    expect(auth.currentUser?.avatar, nextStyle);
    expect(avatars.read(userId), nextStyle);
  });

  testWidgets('renderAvatarPng outputs valid PNG bytes', (tester) async {
    final bytes = await tester.runAsync(() async {
      final style = const AvatarStyle()
          .withChoice(Feature.skin, 4)
          .withChoice(Feature.outfit, 6);
      return renderAvatarPng(style, size: 128);
    });
    expect(bytes, isNotNull);
    expect(bytes!.length, greaterThan(100));
    expect(bytes.sublist(0, 8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  });

  test('Old facial hair migrates to independently editable layers', () {
    final beard = AvatarStyle.read({'detail': 4});
    final mustache = AvatarStyle.read({'detail': 3});
    expect(beard[Feature.beard], 1);
    expect(mustache[Feature.mustache], 1);
    expect(beard.withChoice(Feature.beard, 0), const AvatarStyle());
    expect(mustache.withChoice(Feature.mustache, 0), const AvatarStyle());
    expect(AvatarStyle.read({'eyes': 18, 'mouth': 18, 'beard': 14, 'mustache': 14}),
        const AvatarStyle());
  });

  test('Avatar styles render distinctly and round-trip', () async {
    const base = AvatarStyle();
    expect(AvatarStyle.read({'hair': 9, 'glasses': 5})[Feature.accessory], 0);
    expect(AvatarStyle.read({'hair': 28, 'glasses': 20, 'accessory': 19}), base);
    for (final feature in [
      Feature.hair, Feature.glasses, Feature.accessory,
      Feature.eyes, Feature.mouth, Feature.beard, Feature.mustache,
    ]) {
      final images = <String>{};
      for (var i = 0; i < feature.count; i++) {
        final style = base.withChoice(feature, i);
        expect(AvatarStyle.read(style.toBackendJson()), style);
        final png = await renderAvatarPng(style, size: 128);
        expect(images.add(String.fromCharCodes(png)), isTrue,
            reason: feature.labels[i]);
      }
    }
  });

  test('Look presets keep skin, glasses and national outfit', () {
    final base = const AvatarStyle()
        .withChoice(Feature.outfit, 8)
        .withChoice(Feature.glasses, 2)
        .withChoice(Feature.skin, 3);
    final girl = base.withLook(1);
    expect(girl[Feature.hair], 9);
    expect(girl[Feature.skin], 3);
    expect(girl[Feature.glasses], 2);
    expect(girl.outfit, 8);
    expect(girl.withLook(0), base);
    expect(girl.shuffle(Random(4))[Feature.look], 1);
    expect(girl.shuffle(Random(4))[Feature.skin], 3);
    expect(AvatarStyle.read(girl.toJson()), girl);
  });

  test('All outfits are free without XP gating', () {
    for (var i = 0; i < Feature.outfit.count; i++) {
      expect(requiredXp(i), 0, reason: Feature.outfit.labels[i]);
    }
  });

  test('Shuffle filters features to match selected look', () {
    final girl = const AvatarStyle().withLook(1).withChoice(Feature.outfit, 6);
    final boy = const AvatarStyle().withLook(0).withChoice(Feature.outfit, 6);
    final rng = Random(42);

    const girlExcludedHair = {0, 1, 2, 5, 10, 11, 12, 13, 14};
    const girlExcludedTops = {4, 6, 8, 13, 14, 15};
    const girlExcludedEyes = {11, 12, 14, 17};
    const girlExcludedMouths = {9, 10, 13, 14};
    const girlExcludedGlasses = {12, 13, 15};
    const girlExcludedAccessories = {1};

    const boyExcludedTops = {18, 19, 20};
    const boyExcludedEyes = {6, 7, 9};
    const boyExcludedMouths = {8, 12, 15};
    const boyExcludedGlasses = {4, 7, 10, 16, 19};
    const boyAllowedAccessories = {0, 1, 3};

    final seenGirlMouths = <int>{};
    final seenGirlAccessories = <int>{};
    for (var i = 0; i < 400; i++) {
      final g = girl.shuffle(rng);
      expect(g[Feature.look], 1);
      expect(g.outfit, 0);
      expect(g[Feature.beard], 0);
      expect(g[Feature.mustache], 0);
      expect(girlExcludedHair, isNot(contains(g[Feature.hair])));
      expect(girlExcludedTops, isNot(contains(g[Feature.top])));
      expect(girlExcludedEyes, isNot(contains(g[Feature.eyes])));
      expect(girlExcludedMouths, isNot(contains(g[Feature.mouth])));
      expect(girlExcludedGlasses, isNot(contains(g[Feature.glasses])));
      expect(girlExcludedAccessories, isNot(contains(g[Feature.accessory])));
      seenGirlMouths.add(g[Feature.mouth]);
      seenGirlAccessories.add(g[Feature.accessory]);

      final b = boy.shuffle(rng);
      expect(b[Feature.look], 0);
      expect(b.outfit, 0);
      expect(b[Feature.detail], isNot(2));
      expect(boyExcludedTops, isNot(contains(b[Feature.top])));
      expect(boyExcludedEyes, isNot(contains(b[Feature.eyes])));
      expect(boyExcludedMouths, isNot(contains(b[Feature.mouth])));
      expect(boyExcludedGlasses, isNot(contains(b[Feature.glasses])));
      expect(boyAllowedAccessories, contains(b[Feature.accessory]));
    }
    expect(seenGirlMouths, contains(12));
    expect(seenGirlAccessories, containsAll([4, 5, 8, 13]));
  });

  for (final size in [const Size(320, 568), const Size(640, 320)]) {
    testWidgets('Edit, preview unlocked outfits, undo, save and discard at $size',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      var style = const AvatarStyle();
      await tester.pumpWidget(MaterialApp(
        theme: size.width > size.height
            ? AppTheme.dark()
            : AppTheme.dark(),
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<bool>(
                            builder: (_) => AvatarEditor(
                                initial: style,
                                xp: 30,
                                save: (v) async {
                                  style = v;
                                }))),
                    child: const Text('Aç')))),
      ));
      Future<void> tap(Finder f) async {
        if (f.hitTestable().evaluate().isEmpty) {
          await tester.ensureVisible(f.first);
        }
        await tester.pumpAndSettle();
        await tester.tap(f.first);
        await tester.pumpAndSettle();
      }

      Finder option(String k) => find.byKey(ValueKey(k));
      AvatarStyle preview() =>
          tester.widget<AvatarView>(find.byType(AvatarView).first).style;
      await tap(find.text('Aç'));
      await tap(find.text('Qız'));
      await tap(option('skin-2'));
      expect(find.text('MİLLİ'), findsNothing);
      await tap(find.text('KOSTYUMLAR'));
      expect(option('outfit-12'), findsOneWidget);
      for (final id in [lezgi, talish, arkhaliq]) {
        await tap(option('outfit-$id'));
        expect(preview().outfit, id);
      }
      await tap(option('outfit-6'));
      await tester.dragUntilVisible(
          option('fabric-1'), find.byType(ListView), const Offset(0, -100));
      await tester.pumpAndSettle();
      await tap(option('fabric-1'));
      expect(preview().outfit, 6);
      expect(preview()[Feature.fabric], 1);
      await tap(find.text('AVATAR'));
      await tap(find.text('Oğlan'));
      expect(preview()[Feature.look], 0);
      expect(preview().outfit, 6);
      await tap(find.byTooltip('Saç'));
      await tester.drag(find.text('Saç düzümü'), const Offset(0, -145));
      await tester.pumpAndSettle();
      await tap(option('hair-27'));
      expect(preview()[Feature.hair], 27);
      await tap(find.byTooltip('Mimika'));
      await tap(option('eyes-17'));
      await tap(find.text('Ağız'));
      await tap(option('mouth-17'));
      await tap(find.byTooltip('Saqqal və bığ'));
      await tap(option('beard-13'));
      await tap(find.text('Bığ'));
      await tap(option('mustache-13'));
      await tap(find.byTooltip('Eynək'));
      await tap(option('glasses-19'));
      await tap(find.byTooltip('Aksesuarlar'));
      await tap(option('accessory-18'));
      expect(preview()[Feature.accessory], 18);
      expect(preview()[Feature.glasses], 19);
      await tap(find.text('KOSTYUMLAR'));
      for (var id = 6; id < Feature.outfit.count; id++) {
        expect(option('outfit-$id'), findsOneWidget);
        final saved = const AvatarStyle().withChoice(Feature.outfit, id);
        expect(AvatarStyle.read(saved.toBackendJson()), saved);
      }
      await tap(option('outfit-$strawberry'));
      expect(preview().outfit, strawberry);
      await tap(find.text('AVATAR'));
      await tap(find.byTooltip('Geyim'));
      await tap(option('shirt-2'));
      await tester.dragUntilVisible(option('top-23'),
          option('clothes'), const Offset(0, -120));
      await tester.pumpAndSettle();
      await tap(option('top-23'));
      expect(preview().outfit, 0);
      expect(preview()[Feature.top], 23);
      expect(preview()[Feature.shirt], 2);
      await tap(find.text('KOSTYUMLAR'));
      await tap(option('outfit-12'));
      expect(preview().outfit, qaqa);
      await tap(option('outfit-4'));
      expect(find.text('250 XP-də açılır'), findsNothing);
      expect(find.text(' 250 XP'), findsNothing);
      expect(
          tester
              .widget<TactileButton>(
                  find.widgetWithText(TactileButton, 'Saxla'))
              .onPressed,
          isNotNull);
      await tap(option('outfit-5'));
      expect(find.text('1000 XP-də açılır'), findsNothing);
      expect(find.text(' 1000 XP'), findsNothing);
      expect(
          tester
              .widget<TactileButton>(
                  find.widgetWithText(TactileButton, 'Saxla'))
              .onPressed,
          isNotNull);
      await tap(find.byTooltip('Geri al'));
      expect(preview().outfit, 4);
      await tap(find.byTooltip('Geri al'));
      expect(preview().outfit, qaqa);
      expect(preview()[Feature.hair], 27);
      await tap(option('outfit-1'));
      await tap(find.text('Saxla'));
      expect(style[Feature.skin], 2);
      expect(style.outfit, 1);
      expect(style[Feature.eyes], 17);
      expect(style[Feature.mouth], 17);
      expect(style[Feature.beard], 13);
      expect(style[Feature.mustache], 13);
      expect(style[Feature.top], 23);
      expect(style[Feature.accessory], 18);
      expect(style[Feature.glasses], 19);
      expect(AvatarStyle.read(style.toBackendJson()), style);
      await tap(find.text('Aç'));
      expect(preview(), style);
      await tap(find.byTooltip('Təsadüfi görünüş'));
      expect(preview().outfit, 0);
      await tap(find.byTooltip('Bağla'));
      await tap(find.text('Çıx'));
      expect(style.outfit, 1);
      expect(find.text('Aç'), findsOneWidget);
    });
  }
}
