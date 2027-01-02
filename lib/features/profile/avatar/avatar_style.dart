import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

enum Feature {
  look('Görünüş', labels: ['Oğlan', 'Qız']),
  fabric('Parçanın rəngi',
      colors: [0xffab214a, 0xff087a79, 0xff294a93, 0xff582e78, 0xff27334c]),
  skin('Dəri rəngi',
      colors: [
        0xff613a35,
        0xff76453b,
        0xff88472a,
        0xff95503a,
        0xff9a5a32,
        0xffab6649,
        0xffbb764b,
        0xffcc8064,
        0xffdf9371,
        0xffeba264,
        0xfff4a281,
        0xffffb794,
        0xffffc3ad,
        0xffffcea5,
        0xffffe1cd
      ],
      initial: 11),
  shirt('Geyimin rəngi', colors: [
    0xffff8a24,
    0xffffbf32,
    0xffed5362,
    0xffec75a4,
    0xff9968eb,
    0xff4779df,
    0xff29abe1,
    0xff139f99,
    0xff60ba52,
    0xff293854
  ]),
  top('Geyim', labels: [
    'Kapüşonlu',
    'Futbolka',
    'Universitet',
    'Zolaqlı',
    'Köynək',
    'Şərf',
    'Smokinq',
    'Cins gödəkçə',
    'Jilet',
    'Damalı köynək',
    'Boğazlı sviter',
    'Kardiqan',
    'Kombinezon',
    'Polo',
    'İdman dəsti',
    'Basketbol',
    'Dəri gödəkçə',
    'Şişmə gödəkçə',
    'İnci yaxalı',
    'Çiçəkli don',
    'Bantlı don',
    'Naxışlı sviter',
    'Ulduzlu',
    'Göy qurşağı',
  ]),
  eyes('Baxış', labels: [
    'Gümrah',
    'Göz vurur',
    'Sevincli',
    'Sakit',
    'Maraqlı',
    'Ulduzlu',
    'Ürəkli',
    'Parıltılı',
    'Mavi',
    'Yaşıl',
    'Fındıq rəngi',
    'Yuxulu',
    'Qətiyyətli',
    'Heyrət içində',
    'Gülüşdən qıyılan',
    'Dinc',
    'Yana baxan',
    'Dumanlı',
  ]),
  mouth('Ağız', labels: [
    'Gülümsəyən',
    'Şən',
    'Təəccüblü',
    'Sakit',
    'Zarafatcıl',
    'Gülən',
    'Dişli gülüş',
    'Dili çöldə',
    'Öpüş',
    'Kədərli',
    'Həyəcanlı',
    'Gizli təbəssüm',
    'Dodaq boyası',
    'Fit çalan',
    'Sıxılmış dişlər',
    'Pişik gülüşü',
    'Geniş gülüş',
    'Diş telləri',
  ]),
  hairColor('Saç rəngi', colors: [
    0xff302233,
    0xff513333,
    0xff834533,
    0xffa95835,
    0xffdf7c39,
    0xfff7c360,
    0xffe0d5c9,
    0xff524c94,
    0xffae4c83,
    0xff21626a
  ]),
  hair('Saç düzümü',
      labels: [
        'Saçsız',
        'Dalğalı',
        'Qıvrım',
        'Uzun',
        'Topuz',
        'Qısa',
        'İki topuz',
        'Kəkil',
        'Yan ayrım',
        'Hörüklər',
        'Kirpi',
        'Mohikan',
        'Yanları qısa',
        'Dalğalı kəkil',
        'Afro',
        'Ortadan ayrım',
        'Kare',
        'Uzun dalğalar',
        'İki quyruq',
        'At quyruğu',
        'Yan hörük',
        'Burma tellər',
        'Piksi',
        'Asimmetrik',
        'Qıvrım topuzlar',
        'Pilləli',
        'Rəngli uclar',
        'Hörüklü tac',
      ],
      initial: 1),
  glasses('Eynək', labels: [
    'Eynəksiz',
    'Dairəvi',
    'Kvadrat',
    'Gün eynəyi',
    'Rəngli',
    'Retro',
    'Aviator',
    'Ürək',
    'Altıbucaqlı',
    'Qızılı',
    'Kəpənək',
    'Okean',
    'Piksel',
    'Monokl',
    'Neon',
    'İdman',
    'Bənövşəyi',
    'Ulduz',
    'Şəffaf',
    'Günbatımı',
  ]),
  accessory('Aksesuarlar', labels: [
    'Aksesuarsız',
    'Beysbol kepkası',
    'Yun papaq',
    'Qulaqlıq',
    'Zərif tac',
    'Çiçək çələngi',
    'Bandana',
    'Saç çənbəri',
    'Bant',
    'Saç sancaqları',
    'Pişik qulaqları',
    'Kəpənək sancağı',
    'Ulduz sancağı',
    'Halqa sırğa',
    'İnci sırğa',
    'Şimşək sırğa',
    'Ürək sırğa',
    'Ulduz sırğa',
    'Zümrüd sırğa',
  ]),
  detail('Üz detalları',
      labels: ['Sadə', 'Çillər', 'Ənlik', 'Bığ', 'Saqqal', 'Ulduz']),
  beard('Saqqal', labels: [
    'Saqqalsız',
    'Klassik',
    'Kirli saqqal',
    'Çənə saqqalı',
    'Keçi saqqalı',
    'Çənə xətti',
    'Qısa saqqal',
    'Kvadrat',
    'Sivri',
    'Bakenbard',
    'Uzun saqqal',
    'İki hörük',
    'Yumru',
    'Lövbər',
  ]),
  mustache('Bığ', labels: [
    'Bığsız',
    'Klassik',
    'Qələm',
    'Şevron',
    'Burma',
    'At nalı',
    'Nazik uclu',
    'Qalın',
    'İngilis',
    'Süvari',
    'Dalğalı',
    'Qısa',
    'İki hissəli',
    'Uzun burma',
  ]),
  backdrop('Fon rəngi', colors: [
    0xffffe6b5,
    0xffccefe7,
    0xffc6e6ff,
    0xffe2d7ff,
    0xffffd4e3,
    0xffdaeebb,
    0xfffed2b6,
    0xffe3e8ef,
    0xff314d62,
    0xff292c49
  ]),
  outfit('Kostyumlar', labels: [
    'Kostyumsuz',
    'İzi',
    'Məzun',
    'DJ',
    'Kosmonavt',
    'Çempion',
    'Kəlağayı',
    'Çuxa',
    'Araqçın',
    'Ləzgi',
    'Talış',
    'Arxalıq',
    'Qaqa',
    'Bakı retro',
    'Aşıq',
    'Xan',
    'Şahmatçı',
    'Pilot',
    'Futbolçu',
    'Nar',
    'Aşpaz',
    'Həkim',
    'Yanğınsöndürən',
    'İnşaatçı',
    'Rəssam',
    'Dənizçi',
    'Sehrbaz',
    'Dəniz qulduru',
    'Cəngavər',
    'Səyyah',
    'Robot',
    'Yarışçı',
    'Pişik',
    'Panda',
    'Dovşan',
    'Ayı',
    'Qurbağa',
    'Arı',
    'Günəbaxan',
    'Çiyələk',
  ]);

  const Feature(this.title,
      {this.colors = const [], this.labels = const [], this.initial = 0});
  final String title;
  final List<int> colors;
  final List<String> labels;
  final int initial;
  int get count => colors.isEmpty ? labels.length : colors.length;
}

// Outfit indices are persisted. Append new styles without reordering.
const firstNationalOutfit = 6;
const lezgi = 9, talish = 10, arkhaliq = 11, qaqa = 12, bakuRetro = 13;
const ashig = 14, khan = 15, chess = 16, pilot = 17, football = 18, pomegranate = 19;
const chef = 20, doctor = 21, firefighter = 22, builder = 23, artist = 24, sailor = 25;
const wizard = 26, pirate = 27, knight = 28, explorer = 29, robot = 30, racer = 31;
const cat = 32, panda = 33, rabbit = 34, bear = 35, frog = 36, bee = 37, sunflower = 38, strawberry = 39;
bool isNationalOutfit(int id) =>
    (id >= firstNationalOutfit && id <= arkhaliq) || id == ashig || id == khan;
bool isHeadAccessory(int id) => id >= 1 && id <= 12;
bool hidesEyes(int glasses) => const {3, 11, 12, 15, 19}.contains(glasses);
bool wearsScarf(int id) => id == firstNationalOutfit || id == talish;
// XP gating is currently disabled so all costumes are free.
int requiredXp(int outfit) => 0;

@immutable
class AvatarStyle {
  const AvatarStyle() : _values = const {};
  const AvatarStyle._(this._values);

  static const int schemaVersion = 1;

  final Map<Feature, int> _values;
  int operator [](Feature f) => _values[f] ?? f.initial;
  Color color(Feature f) => Color(f.colors[this[f]]);
  int get outfit => this[Feature.outfit];
  static String key(String id) => 'profile.avatar.$id';

  /// Parses an [AvatarStyle] from a JSON map, returning `null` if [value] is
  /// not a map so remote `avatar: null` stays distinct from an explicit choice.
  static AvatarStyle? tryParse(Object? value) {
    if (value is! Map) return null;
    var style = const AvatarStyle();
    for (final f in Feature.values) {
      final index = value[f.name];
      if (index is int && index != f.initial && index >= 0 && index < f.count) {
        style = style.withChoice(f, index);
      }
    }
    return style;
  }

  factory AvatarStyle.read(Object? value) =>
      tryParse(value) ?? const AvatarStyle();

  Map<String, int> toJson() =>
      {for (final f in Feature.values) f.name: this[f]};

  Map<String, dynamic> toBackendJson() => {
        'version': schemaVersion,
        ...toJson(),
      };

  AvatarStyle withChoice(Feature f, int index) {
    // Legacy detail indices now select the classic independent layers.
    if (f == Feature.detail && (index == 3 || index == 4)) {
      return withChoice(Feature.detail, 0)
          .withChoice(index == 3 ? Feature.mustache : Feature.beard, 1);
    }
    final values = {..._values};
    if (index == f.initial) {
      values.remove(f);
    } else {
      values[f] = index;
    }
    return AvatarStyle._(values);
  }

  // These are styling presets only. They never change account information.
  AvatarStyle withLook(int look) {
    if (this[Feature.look] == look) return this;
    return withChoice(Feature.look, look)
        .withChoice(Feature.hair, look == 1 ? 9 : 1)
        .withChoice(Feature.detail, look == 1 ? 2 : 0);
  }

  static const _girlHair = [
    3, 4, 6, 7, 8, 9, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27
  ];
  static const _boyHair = [
    0, 1, 2, 5, 8, 10, 11, 12, 13, 14, 15, 21, 22, 25
  ];
  static const _girlTops = [
    0, 1, 2, 3, 5, 7, 9, 10, 11, 12, 16, 17, 18, 19, 20, 21, 22, 23
  ];
  static const _boyTops = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 21, 22
  ];
  static const _girlEyes = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 15, 16
  ];
  static const _boyEyes = [
    0, 1, 2, 3, 4, 5, 8, 10, 11, 12, 13, 14, 15, 16, 17
  ];
  static const _girlMouths = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 15, 16, 17
  ];
  static const _boyMouths = [
    0, 1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 13, 14, 16, 17
  ];
  static const _girlGlasses = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 14, 16, 17, 18, 19
  ];
  static const _boyGlasses = [
    0, 1, 2, 3, 5, 6, 8, 9, 11, 12, 13, 14, 15, 17, 18
  ];
  static const _girlAccessories = [
    0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18
  ];
  static const _boyAccessories = [0, 1, 3];
  static const _girlDetails = [0, 1, 2, 5];
  static const _boyDetails = [0, 1, 5];

  AvatarStyle shuffle(Random random) {
    final isGirl = this[Feature.look] == 1;
    int pick(List<int> options) => options[random.nextInt(options.length)];
    var style = withChoice(Feature.outfit, 0);
    for (final f in [Feature.shirt, Feature.hairColor, Feature.backdrop]) {
      style = style.withChoice(f, random.nextInt(f.count));
    }
    for (final f in [Feature.beard, Feature.mustache]) {
      style = style.withChoice(
          f, !isGirl && random.nextBool() ? random.nextInt(f.count) : 0);
    }
    return style
        .withChoice(Feature.top, pick(isGirl ? _girlTops : _boyTops))
        .withChoice(Feature.eyes, pick(isGirl ? _girlEyes : _boyEyes))
        .withChoice(Feature.mouth, pick(isGirl ? _girlMouths : _boyMouths))
        .withChoice(Feature.glasses, pick(isGirl ? _girlGlasses : _boyGlasses))
        .withChoice(
            Feature.accessory, pick(isGirl ? _girlAccessories : _boyAccessories))
        .withChoice(Feature.hair, pick(isGirl ? _girlHair : _boyHair))
        .withChoice(Feature.detail, pick(isGirl ? _girlDetails : _boyDetails));
  }

  @override
  bool operator ==(Object other) =>
      other is AvatarStyle && mapEquals(_values, other._values);
  @override
  int get hashCode => Object.hashAll(Feature.values.map((f) => this[f]));
}

class AvatarStore extends ChangeNotifier {
  AvatarStore(this._store, {AuthRepository? auth}) : _auth = auth {
    _auth?.changes.addListener(_onAuthChanged);
    _syncFromAuth(notify: false);
  }

  final KeyValueStore _store;
  final AuthRepository? _auth;
  bool _saving = false;

  @override
  void dispose() {
    _auth?.changes.removeListener(_onAuthChanged);
    super.dispose();
  }

  bool hasSaved(String userId) {
    final user = _auth?.currentUser;
    if (user != null && user.id == userId && user.avatar != null) {
      return true;
    }
    return _store.read<Object>(AvatarStyle.key(userId)) != null;
  }

  AvatarStyle read(String userId) {
    final user = _auth?.currentUser;
    if (user != null && user.id == userId && user.avatar != null) {
      return user.avatar!;
    }
    return AvatarStyle.read(_store.read<Object>(AvatarStyle.key(userId)));
  }

  Future<void> save(String userId, AvatarStyle style) async {
    final auth = _auth;
    if (auth != null && auth.currentUser?.id == userId) {
      _saving = true;
      try {
        await auth.updateAvatar(style);
      } finally {
        _saving = false;
      }
    }
    final committed = (auth?.currentUser?.id == userId ? auth?.currentUser?.avatar : null) ?? style;
    await _store.write(AvatarStyle.key(userId), committed.toJson());
    notifyListeners();
  }

  void _onAuthChanged() => _syncFromAuth();

  void _syncFromAuth({bool notify = true}) {
    if (_saving) return;
    final user = _auth?.currentUser;
    final serverAvatar = user?.avatar;
    if (user == null || serverAvatar == null) return;
    final stored = _store.read<Object>(AvatarStyle.key(user.id));
    final current = AvatarStyle.tryParse(stored);
    if (current == serverAvatar) return;
    unawaited(_store.write(AvatarStyle.key(user.id), serverAvatar.toJson()));
    if (notify) notifyListeners();
  }
}
