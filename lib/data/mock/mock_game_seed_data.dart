import 'package:hazirol_mobile/data/models/game_models.dart';
import 'package:hazirol_mobile/data/models/question.dart';

class SeedPair {
  const SeedPair({
    required this.id,
    required this.subjectId,
    required this.left,
    required this.right,
    this.type = ItemContentType.text,
    this.subCategory,
  });
  final String id;
  final String subjectId;
  final String left;
  final String right;
  final ItemContentType type;
  final String? subCategory;
}

class SeedStatement {
  const SeedStatement({
    required this.id,
    required this.subjectId,
    required this.text,
    required this.isTrue,
    this.shortNote,
  });
  final String id;
  final String subjectId;
  final String text;
  final bool isTrue;
  final String? shortNote;
}

/// Curated Azerbaijani seed content for `track_mag` meeting every readiness gate:
/// sub_inf -> sub_eng -> sub_log (+ MATH_FAST) -> sub_az.
abstract final class MockGameSeedData {
  static const List<int> pairLevelTargets = [15, 20, 25, 30, 35, 40, 48, 56, 65];
  static const List<int> pairLevelXp = [15, 20, 25, 30, 35, 40, 45, 50, 60];
  static const List<int> blitzCheckpointXp = [10, 20, 40];
  static const List<int> trueFalseCheckpointXp = [10, 15, 30];
  static const List<int> pathSideLevelXp = [15, 20, 30];

  static const int fabPairEnergy = 10;
  static const int fabBlitzEnergy = 10;
  static const int fabTrueFalseEnergy = 8;
  static const int pathSideEnergy = 5;
  static const int timeBoostDiamonds = 10;
  static const int timeBoostSec = 30;
  static const int dailyXpAttemptCap = 5;
  static const int dailyPracticeXpCap = 3;
  static const int practiceSessionXp = 10;

  static const List<SeedPair> pairs = [
    // ── sub_inf (20 cüt) ────────────────────────────────────────────────────
    SeedPair(id: 'pinf_1', subjectId: 'sub_inf', left: 'RAM', right: 'Operativ yaddaş'),
    SeedPair(id: 'pinf_2', subjectId: 'sub_inf', left: 'ROM', right: 'Daimi yaddaş'),
    SeedPair(id: 'pinf_3', subjectId: 'sub_inf', left: 'CPU', right: 'Mərkəzi prosessor'),
    SeedPair(id: 'pinf_4', subjectId: 'sub_inf', left: 'LAN', right: 'Lokal şəbəkə'),
    SeedPair(id: 'pinf_5', subjectId: 'sub_inf', left: 'WAN', right: 'Qlobal şəbəkə'),
    SeedPair(id: 'pinf_6', subjectId: 'sub_inf', left: 'HTTP', right: 'Veb protokolu'),
    SeedPair(id: 'pinf_7', subjectId: 'sub_inf', left: 'HTTPS', right: 'Şifrəli veb'),
    SeedPair(id: 'pinf_8', subjectId: 'sub_inf', left: 'DNS', right: 'Domen → IP'),
    SeedPair(id: 'pinf_9', subjectId: 'sub_inf', left: 'DHCP', right: 'Avto IP paylama'),
    SeedPair(id: 'pinf_10', subjectId: 'sub_inf', left: 'SELECT', right: 'Məlumat oxuma'),
    SeedPair(id: 'pinf_11', subjectId: 'sub_inf', left: 'INSERT', right: 'Sətir əlavə et'),
    SeedPair(id: 'pinf_12', subjectId: 'sub_inf', left: 'DELETE', right: 'Sətir silmə'),
    SeedPair(id: 'pinf_13', subjectId: 'sub_inf', left: 'Primary Key', right: 'Unikal açar'),
    SeedPair(id: 'pinf_14', subjectId: 'sub_inf', left: '1 bayt', right: '8 bit', type: ItemContentType.formula),
    SeedPair(id: 'pinf_15', subjectId: 'sub_inf', left: '1 KB', right: '1024 bayt', type: ItemContentType.formula),
    SeedPair(id: 'pinf_16', subjectId: 'sub_inf', left: '1010₂', right: '10₁₀', type: ItemContentType.formula),
    SeedPair(id: 'pinf_17', subjectId: 'sub_inf', left: 'F₁₆', right: '15₁₀', type: ItemContentType.formula),
    SeedPair(id: 'pinf_18', subjectId: 'sub_inf', left: 'FTP', right: 'Fayl ötürmə'),
    SeedPair(id: 'pinf_19', subjectId: 'sub_inf', left: 'SMTP', right: 'Poçt göndərmə'),
    SeedPair(id: 'pinf_20', subjectId: 'sub_inf', left: 'SSD', right: 'Sürətli disk'),
    // ── sub_eng (20 cüt) ────────────────────────────────────────────────────
    SeedPair(id: 'peng_1', subjectId: 'sub_eng', left: 'Acquire', right: 'Əldə etmək'),
    SeedPair(id: 'peng_2', subjectId: 'sub_eng', left: 'Accurate', right: 'Dəqiq'),
    SeedPair(id: 'peng_3', subjectId: 'sub_eng', left: 'Brief', right: 'Qısa'),
    SeedPair(id: 'peng_4', subjectId: 'sub_eng', left: 'Enhance', right: 'Yaxşılaşdırmaq'),
    SeedPair(id: 'peng_5', subjectId: 'sub_eng', left: 'Frequent', right: 'Tez-tez'),
    SeedPair(id: 'peng_6', subjectId: 'sub_eng', left: 'Maintain', right: 'Qorumaq'),
    SeedPair(id: 'peng_7', subjectId: 'sub_eng', left: 'Outcome', right: 'Nəticə'),
    SeedPair(id: 'peng_8', subjectId: 'sub_eng', left: 'Predict', right: 'Təxmin etmək'),
    SeedPair(id: 'peng_9', subjectId: 'sub_eng', left: 'Require', right: 'Tələb etmək'),
    SeedPair(id: 'peng_10', subjectId: 'sub_eng', left: 'Reliable', right: 'Etibarlı'),
    SeedPair(id: 'peng_11', subjectId: 'sub_eng', left: 'Rapid', right: 'Sürətli'),
    SeedPair(id: 'peng_12', subjectId: 'sub_eng', left: 'Reduce', right: 'Azaltmaq'),
    SeedPair(id: 'peng_13', subjectId: 'sub_eng', left: 'Select', right: 'Seçmək'),
    SeedPair(id: 'peng_14', subjectId: 'sub_eng', left: 'Significant', right: 'Əhəmiyyətli'),
    SeedPair(id: 'peng_15', subjectId: 'sub_eng', left: 'Source', right: 'Mənbə'),
    SeedPair(id: 'peng_16', subjectId: 'sub_eng', left: 'Succeed', right: 'Uğur qazanmaq'),
    SeedPair(id: 'peng_17', subjectId: 'sub_eng', left: 'Verify', right: 'Yoxlamaq'),
    SeedPair(id: 'peng_18', subjectId: 'sub_eng', left: 'Widespread', right: 'Geniş yayılmış'),
    SeedPair(id: 'peng_19', subjectId: 'sub_eng', left: 'Avoid', right: 'Qaçmaq'),
    SeedPair(id: 'peng_20', subjectId: 'sub_eng', left: 'Benefit', right: 'Fayda'),
    // ── sub_log (20 cüt, MATH_FAST optional) ────────────────────────────────
    SeedPair(id: 'plog_1', subjectId: 'sub_log', left: 'Kitab → Müəllif', right: 'Rəsm → Rəssam'),
    SeedPair(id: 'plog_2', subjectId: 'sub_log', left: 'Gecə', right: 'Gündüz'),
    SeedPair(id: 'plog_3', subjectId: 'sub_log', left: 'İsti', right: 'Soyuq'),
    SeedPair(id: 'plog_4', subjectId: 'sub_log', left: 'Məktəb → Şagird', right: 'Universitet → Tələbə'),
    SeedPair(id: 'plog_5', subjectId: 'sub_log', left: '2, 4, 8, ?', right: '16', type: ItemContentType.formula),
    SeedPair(id: 'plog_6', subjectId: 'sub_log', left: '3, 6, 9, ?', right: '12', type: ItemContentType.formula),
    SeedPair(id: 'plog_7', subjectId: 'sub_log', left: '1, 4, 9, ?', right: '16', type: ItemContentType.formula),
    SeedPair(id: 'plog_8', subjectId: 'sub_log', left: '5, 10, 20, ?', right: '40', type: ItemContentType.formula),
    SeedPair(id: 'plog_9', subjectId: 'sub_log', left: 'Saat → Vaxt', right: 'Tərəzi → Çəki'),
    SeedPair(id: 'plog_10', subjectId: 'sub_log', left: 'Termometr', right: 'Temperatur'),
    SeedPair(id: 'plog_11', subjectId: 'sub_log', left: 'Üçbucaq', right: '3 tərəf'),
    SeedPair(id: 'plog_12', subjectId: 'sub_log', left: 'Altıbucaqlı', right: '6 tərəf'),
    SeedPair(id: 'plog_13', subjectId: 'sub_log', left: 'Bütün A-lar B', right: 'Heç biri əks deyil'),
    SeedPair(id: 'plog_14', subjectId: 'sub_log', left: 'Kompas', right: 'İstiqamət'),
    SeedPair(id: 'plog_15', subjectId: 'sub_log', left: 'Qələm → Yazı', right: 'Fırça → Boya'),
    SeedPair(id: 'plog_16', subjectId: 'sub_log', left: '7 × 8', right: '56', type: ItemContentType.formula, subCategory: 'MATH_FAST'),
    SeedPair(id: 'plog_17', subjectId: 'sub_log', left: '9 × 6', right: '54', type: ItemContentType.formula, subCategory: 'MATH_FAST'),
    SeedPair(id: 'plog_18', subjectId: 'sub_log', left: '12 × 5', right: '60', type: ItemContentType.formula, subCategory: 'MATH_FAST'),
    SeedPair(id: 'plog_19', subjectId: 'sub_log', left: '8 × 9', right: '72', type: ItemContentType.formula, subCategory: 'MATH_FAST'),
    SeedPair(id: 'plog_20', subjectId: 'sub_log', left: '15 × 4', right: '60', type: ItemContentType.formula, subCategory: 'MATH_FAST'),
    // ── sub_az (20 cüt) ─────────────────────────────────────────────────────
    SeedPair(id: 'paz_1', subjectId: 'sub_az', left: 'İsim', right: 'Əşya adı'),
    SeedPair(id: 'paz_2', subjectId: 'sub_az', left: 'Sifət', right: 'Əlamət bildirir'),
    SeedPair(id: 'paz_3', subjectId: 'sub_az', left: 'Feil', right: 'Hərəkət bildirir'),
    SeedPair(id: 'paz_4', subjectId: 'sub_az', left: 'Say', right: 'Miqdar və sıra'),
    SeedPair(id: 'paz_5', subjectId: 'sub_az', left: 'Zərf', right: 'Tərz və zaman'),
    SeedPair(id: 'paz_6', subjectId: 'sub_az', left: 'Əvəzlik', right: 'İsmi əvəz edir'),
    SeedPair(id: 'paz_7', subjectId: 'sub_az', left: 'Mübtəda', right: 'Kim? Nə?'),
    SeedPair(id: 'paz_8', subjectId: 'sub_az', left: 'Xəbər', right: 'Nə edir?'),
    SeedPair(id: 'paz_9', subjectId: 'sub_az', left: 'Təyin', right: 'Necə? Hansı?'),
    SeedPair(id: 'paz_10', subjectId: 'sub_az', left: 'Tamamlıq', right: 'Kimi? Nəyi?'),
    SeedPair(id: 'paz_11', subjectId: 'sub_az', left: 'Qalın saitlər', right: 'a, ı, o, u'),
    SeedPair(id: 'paz_12', subjectId: 'sub_az', left: 'İncə saitlər', right: 'e, ə, i, ö, ü'),
    SeedPair(id: 'paz_13', subjectId: 'sub_az', left: 'Dodaqlanan', right: 'o, ö, u, ü'),
    SeedPair(id: 'paz_14', subjectId: 'sub_az', left: 'Antonim', right: 'Əks mənalı'),
    SeedPair(id: 'paz_15', subjectId: 'sub_az', left: 'Sinonim', right: 'Yaxın mənalı'),
    SeedPair(id: 'paz_16', subjectId: 'sub_az', left: 'Omonim', right: 'Eyni yazılış, fərqli məna'),
    SeedPair(id: 'paz_17', subjectId: 'sub_az', left: 'Ahəng qanunu', right: 'Sait uyğunluğu'),
    SeedPair(id: 'paz_18', subjectId: 'sub_az', left: 'Qoşma', right: 'Köməkçi nitq hissəsi'),
    SeedPair(id: 'paz_19', subjectId: 'sub_az', left: 'Bağlayıcı', right: 'Söz/cümlə bağlayır'),
    SeedPair(id: 'paz_20', subjectId: 'sub_az', left: 'Nida', right: 'Hiss-həyəcan'),
  ];

  static const List<SeedStatement> statements = [
    SeedStatement(id: 'tf_1', subjectId: 'sub_inf', text: 'RAM elektrik kəsildikdə məlumatı yaddaşda saxlayır.', isTrue: false, shortNote: 'RAM uçucu yaddaşdır.'),
    SeedStatement(id: 'tf_2', subjectId: 'sub_inf', text: '1 bayt 8 bitə bərabərdir.', isTrue: true),
    SeedStatement(id: 'tf_3', subjectId: 'sub_inf', text: 'HTTPS bağlantısı məlumatları şifrələyir.', isTrue: true),
    SeedStatement(id: 'tf_4', subjectId: 'sub_inf', text: 'SQL-də SELECT əmri cədvəldən sətirləri silir.', isTrue: false, shortNote: 'DELETE silir, SELECT oxuyur.'),
    SeedStatement(id: 'tf_5', subjectId: 'sub_inf', text: 'DNS domen adlarını IP ünvanına çevirir.', isTrue: true),
    SeedStatement(id: 'tf_6', subjectId: 'sub_inf', text: 'LAN qlobal qitələrarası şəbəkə deməkdir.', isTrue: false, shortNote: 'LAN lokal şəbəkədir.'),
    SeedStatement(id: 'tf_7', subjectId: 'sub_inf', text: 'Onaltılıq say sistemində F rəqəmi 15-ə bərabərdir.', isTrue: true),
    SeedStatement(id: 'tf_8', subjectId: 'sub_inf', text: 'Primary Key eyni dəyəri iki dəfə saxlaya bilər.', isTrue: false, shortNote: 'Primary Key unikal olmalıdır.'),
    SeedStatement(id: 'tf_9', subjectId: 'sub_eng', text: '“Accurate” sözünün mənası “dəqiq” deməkdir.', isTrue: true),
    SeedStatement(id: 'tf_10', subjectId: 'sub_eng', text: '“Reduce” sözünün mənası “artırmaq”dır.', isTrue: false, shortNote: 'Reduce — azaltmaq.'),
    SeedStatement(id: 'tf_11', subjectId: 'sub_eng', text: '“She go to school every day” qrammatik düzgündür.', isTrue: false, shortNote: 'She goes olmalıdır.'),
    SeedStatement(id: 'tf_12', subjectId: 'sub_eng', text: '“Verify” sözü “yoxlamaq, təsdiqləmək” mənasını verir.', isTrue: true),
    SeedStatement(id: 'tf_13', subjectId: 'sub_log', text: '2, 4, 8, 16 ardıcıllığında növbəti ədəd 32-dir.', isTrue: true),
    SeedStatement(id: 'tf_14', subjectId: 'sub_log', text: 'Kub ikiölçülü fiqurdur.', isTrue: false, shortNote: 'Kub üçölçülü fəza fiqurudur.'),
    SeedStatement(id: 'tf_15', subjectId: 'sub_log', text: 'Saat 3:00-da əqrəblər arasındakı bucaq 90°-dir.', isTrue: true),
    SeedStatement(id: 'tf_16', subjectId: 'sub_az', text: '“a, ı, o, u” qalın saitlərdir.', isTrue: true),
    SeedStatement(id: 'tf_17', subjectId: 'sub_az', text: 'İsim hərəkət bildirən nitq hissəsidir.', isTrue: false, shortNote: 'Hərəkəti feil bildirir.'),
    SeedStatement(id: 'tf_18', subjectId: 'sub_az', text: 'Antonimlər əks mənalı sözlərdir.', isTrue: true),
    SeedStatement(id: 'tf_19', subjectId: 'sub_az', text: '“o, ö, u, ü” dodaqlanmayan saitlərdir.', isTrue: false, shortNote: 'Bu saitlər dodaqlanandır.'),
    SeedStatement(id: 'tf_20', subjectId: 'sub_az', text: 'Ahəng qanunu qalın və incə saitlərin uyğunluğudur.', isTrue: true),
  ];

  static const List<Question> blitzQuestions = [
    Question(id: 'bz_1', prompt: '1 bayt neçə bitdir?', options: [AnswerOption(id: 'A', text: '4'), AnswerOption(id: 'B', text: '8'), AnswerOption(id: 'C', text: '16'), AnswerOption(id: 'D', text: '32')], correctOptionId: 'B', explanation: '1 bayt = 8 bit.'),
    Question(id: 'bz_2', prompt: 'Hansı protokol veb səhifəni şifrələyir?', options: [AnswerOption(id: 'A', text: 'FTP'), AnswerOption(id: 'B', text: 'HTTP'), AnswerOption(id: 'C', text: 'HTTPS'), AnswerOption(id: 'D', text: 'SMTP')], correctOptionId: 'C', explanation: 'HTTPS TLS şifrələməsi ilə işləyir.'),
    Question(id: 'bz_3', prompt: 'Onaltılıqda C rəqəmi neçədir?', options: [AnswerOption(id: 'A', text: '10'), AnswerOption(id: 'B', text: '11'), AnswerOption(id: 'C', text: '12'), AnswerOption(id: 'D', text: '13')], correctOptionId: 'C', explanation: 'A=10, B=11, C=12.'),
    Question(id: 'bz_4', prompt: 'SQL-də məlumat oxuyan əmr?', options: [AnswerOption(id: 'A', text: 'SELECT'), AnswerOption(id: 'B', text: 'DROP'), AnswerOption(id: 'C', text: 'DELETE'), AnswerOption(id: 'D', text: 'ALTER')], correctOptionId: 'A', explanation: 'SELECT oxuma əmridir.'),
    Question(id: 'bz_5', prompt: '“Rapid” sözünün qarşılığı?', options: [AnswerOption(id: 'A', text: 'Yavaş'), AnswerOption(id: 'B', text: 'Sürətli'), AnswerOption(id: 'C', text: 'Qədim'), AnswerOption(id: 'D', text: 'Sadə')], correctOptionId: 'B', explanation: 'Rapid = sürətli.'),
    Question(id: 'bz_6', prompt: '“Outcome” nə deməkdir?', options: [AnswerOption(id: 'A', text: 'Səbəb'), AnswerOption(id: 'B', text: 'Nəticə'), AnswerOption(id: 'C', text: 'Sual'), AnswerOption(id: 'D', text: 'Məqsəd')], correctOptionId: 'B', explanation: 'Outcome = nəticə.'),
    Question(id: 'bz_7', prompt: '2, 6, 18, ? — növbəti ədəd?', options: [AnswerOption(id: 'A', text: '36'), AnswerOption(id: 'B', text: '48'), AnswerOption(id: 'C', text: '54'), AnswerOption(id: 'D', text: '72')], correctOptionId: 'C', explanation: 'Hər dəfə ×3.'),
    Question(id: 'bz_8', prompt: '1, 4, 9, 16, ?', options: [AnswerOption(id: 'A', text: '20'), AnswerOption(id: 'B', text: '24'), AnswerOption(id: 'C', text: '25'), AnswerOption(id: 'D', text: '30')], correctOptionId: 'C', explanation: 'Kvadrat ədədlər: 5² = 25.'),
    Question(id: 'bz_9', prompt: 'Hansı fiqur üçölçülüdür?', options: [AnswerOption(id: 'A', text: 'Kvadrat'), AnswerOption(id: 'B', text: 'Dairə'), AnswerOption(id: 'C', text: 'Romb'), AnswerOption(id: 'D', text: 'Kub')], correctOptionId: 'D', explanation: 'Kub fəza fiqurudur.'),
    Question(id: 'bz_10', prompt: 'Hansı sait qalındır?', options: [AnswerOption(id: 'A', text: 'e'), AnswerOption(id: 'B', text: 'ə'), AnswerOption(id: 'C', text: 'o'), AnswerOption(id: 'D', text: 'ü')], correctOptionId: 'C', explanation: 'Qalın saitlər: a, ı, o, u.'),
    Question(id: 'bz_11', prompt: 'Əlamət bildirən nitq hissəsi?', options: [AnswerOption(id: 'A', text: 'Sifət'), AnswerOption(id: 'B', text: 'Feil'), AnswerOption(id: 'C', text: 'Say'), AnswerOption(id: 'D', text: 'Nida')], correctOptionId: 'A', explanation: 'Sifət əlamət bildirir.'),
    Question(id: 'bz_12', prompt: 'Əks mənalı sözlər necə adlanır?', options: [AnswerOption(id: 'A', text: 'Sinonim'), AnswerOption(id: 'B', text: 'Antonim'), AnswerOption(id: 'C', text: 'Omonim'), AnswerOption(id: 'D', text: 'Qoşma')], correctOptionId: 'B', explanation: 'Antonim əks mənalıdır.'),
    Question(id: 'bz_13', prompt: 'Domeni IP-yə çevirən xidmət?', options: [AnswerOption(id: 'A', text: 'DHCP'), AnswerOption(id: 'B', text: 'DNS'), AnswerOption(id: 'C', text: 'SSH'), AnswerOption(id: 'D', text: 'NAT')], correctOptionId: 'B', explanation: 'DNS domen → IP.'),
    Question(id: 'bz_14', prompt: '“Maintain” nə deməkdir?', options: [AnswerOption(id: 'A', text: 'İtirmək'), AnswerOption(id: 'B', text: 'Qorumaq'), AnswerOption(id: 'C', text: 'Dəyişmək'), AnswerOption(id: 'D', text: 'Dağıtmaq')], correctOptionId: 'B', explanation: 'Maintain = qoruyub saxlamaq.'),
    Question(id: 'bz_15', prompt: '7 × 8 − 6 = ?', options: [AnswerOption(id: 'A', text: '48'), AnswerOption(id: 'B', text: '50'), AnswerOption(id: 'C', text: '52'), AnswerOption(id: 'D', text: '56')], correctOptionId: 'B', explanation: '56 − 6 = 50.'),
  ];
}
