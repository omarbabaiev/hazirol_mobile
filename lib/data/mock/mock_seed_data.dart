import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/question.dart';

class SeedSubject {
  const SeedSubject({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.accentKey,
    required this.iconKey,
    required this.ordinal,
  });

  final String id;
  final String code;
  final String name;
  final String description;
  final String accentKey;
  final String iconKey;
  final int ordinal;
}

class SeedTopic {
  const SeedTopic({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.subtitle,
    required this.ordinal,
    required this.quizzes,
  });

  final String id;
  final String subjectId;
  final String title;
  final String subtitle;
  final int ordinal;
  final List<SeedQuiz> quizzes;
}

class SeedQuiz {
  const SeedQuiz({
    required this.id,
    required this.topicId,
    required this.title,
    required this.estimatedMinutes,
    required this.questions,
  });

  final String id;
  final String topicId;
  final String title;
  final int estimatedMinutes;
  final List<Question> questions;
}

abstract final class MockSeedData {
  static const List<ExamTrack> tracks = [magistratura];
  static const magistratura =
    ExamTrack(
      id: 'track_mag',
      code: 'MAGISTRATURA',
      name: 'Magistratura',
      subtitle: 'Məntiq, İnformatika və Xarici dil üzrə sürətli hazırlıq',
      accentKey: 'general',
      iconKey: 'graduation',
      ordinal: 1,
    );

  static const inactiveTracks = [
    ExamTrack(
      id: 'track_dq',
      code: 'DOVLET_QULLUGU',
      name: 'Dövlət qulluğu',
      subtitle: 'Qanunvericilik, məntiq, informatika və Azərbaycan dili',
      accentKey: 'logic',
      iconKey: 'shapes',
      ordinal: 2,
    ),
    ExamTrack(
      id: 'track_abit',
      code: 'ABITURIYENT',
      name: 'Abituriyent',
      subtitle: 'Buraxılış və blok imtahanlarına addım-addım hazırlıq',
      accentKey: 'azerbaijani',
      iconKey: 'book',
      ordinal: 3,
    ),
    ExamTrack(
      id: 'track_miq',
      code: 'MIQ',
      name: 'MİQ',
      subtitle: 'Kurikulum, metodika və məntiqi təfəkkür məşqləri',
      accentKey: 'english',
      iconKey: 'language',
      ordinal: 4,
    ),
  ];

  static ExamTrack trackById(String id) {
    return tracks.firstWhere(
      (t) => t.id == id,
      orElse: () => tracks.first,
    );
  }

  /// 3 quick placement questions (A–E) shown right after choosing an exam track.
  static const Map<String, List<Question>> diagnosticQuestionsByTrack = {
    'track_mag': [
      Question(
        id: 'diag_mag_1',
        hint: 'Yanaşı ədədləri bir-birindən çıx. Fərqlər necə dəyişir?',
        prompt: 'Ardıcıllığı tamamla: 3, 8, 15, 24, 35, ?',
        options: [
          AnswerOption(id: 'A', text: '36'),
          AnswerOption(id: 'B', text: '40'),
          AnswerOption(id: 'C', text: '48'),
          AnswerOption(id: 'D', text: '50'),
          AnswerOption(id: 'E', text: '52'),
        ],
        correctOptionId: 'C',
        explanation:
            'Fərqlər +5, +7, +9, +11 şəklində artır. Növbəti addım +13-dür, ona görə 35 + 13 = 48.',
      ),
      Question(
        id: 'diag_mag_2',
        hint: '8, 4, 2 və 1 ədədlərindən hansıları toplasan, 12 alınar?',
        prompt: '12 onluq ədədinin ikilik say sistemində yazılışı hansıdır?',
        options: [
          AnswerOption(id: 'A', text: '1011'),
          AnswerOption(id: 'B', text: '1100'),
          AnswerOption(id: 'C', text: '1110'),
          AnswerOption(id: 'D', text: '1001'),
          AnswerOption(id: 'E', text: '1111'),
        ],
        correctOptionId: 'B',
        explanation: '12 = 8 + 4 + 0 + 0 olduğu üçün ikilik sistemdə 1100 yazılır.',
      ),
      Question(
        id: 'diag_mag_3',
        hint: '“An abundant supply of water” ifadəsində suyun miqdarını düşün.',
        prompt: '"Abundant" sözünün ingilis dilində sinonimi hansıdır?',
        options: [
          AnswerOption(id: 'A', text: 'Scarce'),
          AnswerOption(id: 'B', text: 'Tiny'),
          AnswerOption(id: 'C', text: 'Fragile'),
          AnswerOption(id: 'D', text: 'Empty'),
          AnswerOption(id: 'E', text: 'Plentiful'),
        ],
        correctOptionId: 'E',
        explanation:
            '"Abundant" bol, çoxlu deməkdir — ən yaxın sinonimi isə "plentiful"dur.',
      ),
    ],
    'track_dq': [
      Question(
        id: 'diag_dq_1',
        hint: 'Hər üç adı boy sırasına düz. Əli ortada olacaq.',
        prompt:
            'Əli Vəlidən hündürdür, Səməd isə Əlidən hündürdür. Boyca ən qısası kimdir?',
        options: [
          AnswerOption(id: 'A', text: 'Əli'),
          AnswerOption(id: 'B', text: 'Səməd'),
          AnswerOption(id: 'C', text: 'Vəli'),
          AnswerOption(id: 'D', text: 'Əli və Vəli eynidir'),
          AnswerOption(id: 'E', text: 'Müəyyən etmək olmur'),
        ],
        correctOptionId: 'C',
        explanation: 'Sıralama belədir: Səməd > Əli > Vəli. Deməli ən qısası Vəlidir.',
      ),
      Question(
        id: 'diag_dq_2',
        hint: 'Variantlarda veb səhifələr üçün işlənən protokolun qorunan formasını axtar.',
        prompt:
            'Veb səhifələrin şifrələnmiş və təhlükəsiz ötürülməsi üçün hansı protokol işlənir?',
        options: [
          AnswerOption(id: 'A', text: 'FTP'),
          AnswerOption(id: 'B', text: 'HTTP'),
          AnswerOption(id: 'C', text: 'HTTPS'),
          AnswerOption(id: 'D', text: 'SMTP'),
          AnswerOption(id: 'E', text: 'POP3'),
        ],
        correctOptionId: 'C',
        explanation:
            'HTTPS protokolu məlumatları TLS/SSL şifrələməsi ilə təhlükəsiz ötürür.',
      ),
      Question(
        id: 'diag_dq_3',
        hint: 'Hakimiyyətin kimdən qaynaqlandığını düşün. Onu həyata keçirən qurumları ayır.',
        prompt:
            'Azərbaycan Respublikasının Konstitusiyasına görə dövlət hakimiyyətinin yeganə mənbəyi kimdir?',
        options: [
          AnswerOption(id: 'A', text: 'Milli Məclis'),
          AnswerOption(id: 'B', text: 'Nazirlər Kabineti'),
          AnswerOption(id: 'C', text: 'Məhkəmələr'),
          AnswerOption(id: 'D', text: 'Bələdiyyələr'),
          AnswerOption(id: 'E', text: 'Azərbaycan xalqı'),
        ],
        correctOptionId: 'E',
        explanation:
            'Konstitusiyanın 1-ci maddəsinə görə Azərbaycan Respublikasında dövlət hakimiyyətinin yeganə mənbəyi Azərbaycan xalqıdır.',
      ),
    ],
    'track_abit': [
      Question(
        id: 'diag_abit_1',
        hint: 'Qalın və incə saitləri ayrı-ayrı sadala. Sonra saylarını topla.',
        prompt: 'Azərbaycan dilində neçə sait səs var?',
        options: [
          AnswerOption(id: 'A', text: '7'),
          AnswerOption(id: 'B', text: '8'),
          AnswerOption(id: 'C', text: '9'),
          AnswerOption(id: 'D', text: '10'),
          AnswerOption(id: 'E', text: '11'),
        ],
        correctOptionId: 'C',
        explanation:
            'Dilimizdə 9 sait səs var: a, ı, o, u, e, ə, i, ö, ü.',
      ),
      Question(
        id: 'diag_abit_2',
        hint: '2018 bir başlanğıc nöqtəsidir. Hansı söz belə bir tarixlə işlənir?',
        prompt: 'Düzgün variantı seç: "They have lived in Baku ___ 2018."',
        options: [
          AnswerOption(id: 'A', text: 'for'),
          AnswerOption(id: 'B', text: 'since'),
          AnswerOption(id: 'C', text: 'from'),
          AnswerOption(id: 'D', text: 'during'),
          AnswerOption(id: 'E', text: 'until'),
        ],
        correctOptionId: 'B',
        explanation:
            'Dəqiq başlanğıc ili verildikdə Present Perfect zamanı ilə "since" işlədilir.',
      ),
      Question(
        id: 'diag_abit_3',
        hint: 'Sözü yavaşca hecala. Ortadakı iki samitin sırasına diqqət et.',
        prompt: 'Hansı sözün yazılışı orfoqrafik baxımdan düzgündür?',
        options: [
          AnswerOption(id: 'A', text: 'Kiprik'),
          AnswerOption(id: 'B', text: 'Tövsiyyə'),
          AnswerOption(id: 'C', text: 'Hədiyə'),
          AnswerOption(id: 'D', text: 'Kirpiy'),
          AnswerOption(id: 'E', text: 'Kirpik'),
        ],
        correctOptionId: 'E',
        explanation:
            'Doğru yazılış "kirpik"dir; danışıqda bəzən "r" və "p" səslərinin yeri dəyişik deyilir.',
      ),
    ],
    'track_miq': [
      Question(
        id: 'diag_miq_1',
        hint: 'Belə cümlədə “kim?” sualına cavab verən şəxsi müəyyən etmək olurmu?',
        prompt: 'Mübtədası olmayan və bərpası mümkün olmayan sadə cümlə növü hansıdır?',
        options: [
          AnswerOption(id: 'A', text: 'Müəyyən şəxsli'),
          AnswerOption(id: 'B', text: 'Şəxssiz'),
          AnswerOption(id: 'C', text: 'Adlıq'),
          AnswerOption(id: 'D', text: 'Ümumi şəxsli'),
          AnswerOption(id: 'E', text: 'Qeyri-müəyyən şəxsli'),
        ],
        correctOptionId: 'B',
        explanation:
            'Şəxssiz cümlələrdə mübtəda iştirak etmir və onu təsəvvür etmək də mümkün deyil.',
      ),
      Question(
        id: 'diag_miq_2',
        hint: '5 və 8-dən 13 necə alınır? Eyni qaydanı son iki ədədə tətbiq et.',
        prompt: 'Fibonaççi ardıcıllığında növbəti hədd hansıdır? 1, 1, 2, 3, 5, 8, 13, ?',
        options: [
          AnswerOption(id: 'A', text: '18'),
          AnswerOption(id: 'B', text: '20'),
          AnswerOption(id: 'C', text: '21'),
          AnswerOption(id: 'D', text: '24'),
          AnswerOption(id: 'E', text: '26'),
        ],
        correctOptionId: 'C',
        explanation: 'Hər hədd əvvəlki iki həddin cəmidir: 8 + 13 = 21.',
      ),
      Question(
        id: 'diag_miq_3',
        hint: 'Müəllim şagirdin dərsin sonunda nə bacaracağını nə vaxt düşünür?',
        prompt:
            'Dərsin təlim nəticələrinin əvvəlcədən müəyyən edilməsi hansı mərhələyə aiddir?',
        options: [
          AnswerOption(id: 'A', text: 'Qiymətləndirmə'),
          AnswerOption(id: 'B', text: 'Motivasiya'),
          AnswerOption(id: 'C', text: 'Refleksiya'),
          AnswerOption(id: 'D', text: 'Tədqiqatın aparılması'),
          AnswerOption(id: 'E', text: 'Planlaşdırma'),
        ],
        correctOptionId: 'E',
        explanation:
            'Təlim nəticələrini müəyyənləşdirmək müəllimin dərsdən əvvəlki planlaşdırma mərhələsidir.',
      ),
    ],
  };

  static const List<SeedSubject> subjects = [
    SeedSubject(
      id: 'sub_inf',
      code: 'INF',
      name: 'İnformatika',
      description: 'Say sistemləri, alqoritmlər və verilənlər bazası',
      accentKey: 'informatics',
      iconKey: 'cpu',
      ordinal: 1,
    ),
    SeedSubject(
      id: 'sub_log',
      code: 'LOG',
      name: 'Məntiq',
      description: 'Ardıcıllıqlar, məntiqi nəticə və analogiyalar',
      accentKey: 'logic',
      iconKey: 'shapes',
      ordinal: 2,
    ),
    SeedSubject(
      id: 'sub_az',
      code: 'AZE',
      name: 'Azərbaycan dili',
      description: 'Fonetika, morfologiya və sintaksis qaydaları',
      accentKey: 'azerbaijani',
      iconKey: 'book',
      ordinal: 3,
    ),
    SeedSubject(
      id: 'sub_eng',
      code: 'ENG',
      name: 'İngilis dili',
      description: 'Zaman formaları, lüğət və cümlə quruluşu',
      accentKey: 'english',
      iconKey: 'language',
      ordinal: 4,
    ),
  ];

  static const List<SeedTopic> topics = [
    // ── İnformatika ──────────────────────────────────────────────────────────
    SeedTopic(
      id: 'inf_t1',
      subjectId: 'sub_inf',
      title: 'Say sistemləri',
      subtitle: 'İkilik, səkkizlik və onaltılıq çevirmələr',
      ordinal: 1,
      quizzes: [
        SeedQuiz(
          id: 'inf_t1_q1',
          topicId: 'inf_t1',
          title: 'İkilik və onluq sistem',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'inf_t1_q1_1',
              hint:
                  '13-ü 8, 4, 2 və 1-dən hansılarının cəmi kimi yaza bilərsən?',
              prompt:
                  '13 onluq ədədinin ikilik say sistemində yazılışı hansıdır?',
              options: [
                AnswerOption(id: 'A', text: '1011'),
                AnswerOption(id: 'B', text: '1101'),
                AnswerOption(id: 'C', text: '1110'),
                AnswerOption(id: 'D', text: '1001'),
                AnswerOption(id: 'E', text: '1111'),
              ],
              correctOptionId: 'B',
              explanation:
                  '13 = 8 + 4 + 0 + 1 = 1×2³ + 1×2² + 0×2¹ + 1×2⁰, yəni ikilikdə 1101 olur.',
            ),
            Question(
              id: 'inf_t1_q1_2',
              hint:
                  'Sağdan sola mərtəbə qiymətləri 1, 2, 4, 8, 16-dır. Yalnız 1 yazılanları topla.',
              prompt:
                  'İkilik say sistemindəki 10110 ədədi onluq sistemdə neçəyə bərabərdir?',
              options: [
                AnswerOption(id: 'A', text: '18'),
                AnswerOption(id: 'B', text: '20'),
                AnswerOption(id: 'C', text: '22'),
                AnswerOption(id: 'D', text: '24'),
                AnswerOption(id: 'E', text: '26'),
              ],
              correctOptionId: 'C',
              explanation:
                  '10110₂ = 1×16 + 0×8 + 1×4 + 1×2 + 0×1 = 16 + 4 + 2 = 22.',
            ),
            Question(
              id: 'inf_t1_q1_3',
              hint:
                  'İkili ölçü sistemində kilobayta keçmək üçün bayt sayını 2¹⁰-a böl.',
              prompt: '1024 bayt neçə kilobayta (KB) bərabərdir?',
              options: [
                AnswerOption(id: 'A', text: '1 KB'),
                AnswerOption(id: 'B', text: '8 KB'),
                AnswerOption(id: 'C', text: '10 KB'),
                AnswerOption(id: 'D', text: '100 KB'),
                AnswerOption(id: 'E', text: '1024 KB'),
              ],
              correctOptionId: 'A',
              explanation:
                  'İkili ölçü vahidlərində 1 kilobayt (KB) 2¹⁰ = 1024 bayta bərabərdir.',
            ),
            Question(
              id: 'inf_t1_q1_4',
              hint:
                  'Bir baytda 256 fərqli qiymət saxlamaq olur. 2-nin hansı qüvvəti 256 edir?',
              prompt: '1 bayt neçə bitdən ibarətdir?',
              options: [
                AnswerOption(id: 'A', text: '2 bit'),
                AnswerOption(id: 'B', text: '4 bit'),
                AnswerOption(id: 'C', text: '8 bit'),
                AnswerOption(id: 'D', text: '16 bit'),
                AnswerOption(id: 'E', text: '32 bit'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Müasir hesablama sistemlərində 1 bayt 8 bitə bərabər qəbul edilir.',
            ),
            Question(
              id: 'inf_t1_q1_5',
              hint:
                  'Rəqəmlər sıfırdan başlayır və hər biri sistemin əsasından kiçikdir.',
              prompt: 'İkilik say sistemində hansı rəqəmlərdən istifadə olunur?',
              options: [
                AnswerOption(id: 'A', text: '1 və 2'),
                AnswerOption(id: 'B', text: '0 və 1'),
                AnswerOption(id: 'C', text: '0, 1 və 2'),
                AnswerOption(id: 'D', text: '0-dan 7-yə kimi'),
                AnswerOption(id: 'E', text: '0-dan 9-a kimi'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Əsası 2 olan say sisteminin əlifbası yalnız 0 və 1 rəqəmlərindən ibarətdir.',
            ),
          ],
        ),
        SeedQuiz(
          id: 'inf_t1_q2',
          topicId: 'inf_t1',
          title: 'Səkkizlik və onaltılıq sistem',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'inf_t1_q2_1',
              hint:
                  'Onaltılıq sistemdə 9-dan sonra gələn ilk simvolu düşün.',
              prompt:
                  'Onaltılıq say sistemində "A" simvolu onluq sistemdə hansı ədədi bildirir?',
              options: [
                AnswerOption(id: 'A', text: '10'),
                AnswerOption(id: 'B', text: '11'),
                AnswerOption(id: 'C', text: '12'),
                AnswerOption(id: 'D', text: '15'),
                AnswerOption(id: 'E', text: '16'),
              ],
              correctOptionId: 'A',
              explanation:
                  'Onaltılıq sistemdə 0–9 rəqəmlərindən sonra A=10, B=11, C=12, D=13, E=14, F=15 istifadə olunur.',
            ),
            Question(
              id: 'inf_t1_q2_2',
              hint:
                  'F onluq sistemdə 15-dir. Soldakı rəqəmin mərtəbə qiymətini nəzərə al.',
              prompt:
                  'Onaltılıq say sistemindəki FF ədədi onluq sistemdə neçədir?',
              options: [
                AnswerOption(id: 'A', text: '155'),
                AnswerOption(id: 'B', text: '255'),
                AnswerOption(id: 'C', text: '256'),
                AnswerOption(id: 'D', text: '240'),
                AnswerOption(id: 'E', text: '512'),
              ],
              correctOptionId: 'B',
              explanation: 'FF₁₆ = 15×16¹ + 15×16⁰ = 240 + 15 = 255.',
            ),
            Question(
              id: 'inf_t1_q2_3',
              hint:
                  '0-dan 7-yə qədər neçə müxtəlif rəqəm var?',
              prompt: 'Səkkizlik say sisteminin əsası neçədir?',
              options: [
                AnswerOption(id: 'A', text: '2'),
                AnswerOption(id: 'B', text: '7'),
                AnswerOption(id: 'C', text: '8'),
                AnswerOption(id: 'D', text: '10'),
                AnswerOption(id: 'E', text: '16'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Səkkizlik sistemin əsası 8-dir və 0-dan 7-yə qədər 8 rəqəmdən istifadə edir.',
            ),
            Question(
              id: 'inf_t1_q2_4',
              hint:
                  'İkili ölçü sistemində hər növbəti vahid əvvəlkindən 2¹⁰ dəfə böyükdür.',
              prompt: '1 meqabayt (MB) neçə kilobayta (KB) bərabərdir?',
              options: [
                AnswerOption(id: 'A', text: '512 KB'),
                AnswerOption(id: 'B', text: '1000 KB'),
                AnswerOption(id: 'C', text: '1024 KB'),
                AnswerOption(id: 'D', text: '2048 KB'),
                AnswerOption(id: 'E', text: '4096 KB'),
              ],
              correctOptionId: 'C',
              explanation: '1 MB = 2¹⁰ KB = 1024 KB.',
            ),
            Question(
              id: 'inf_t1_q2_5',
              hint:
                  'Dörd bitin hamısı 1-dir. Onaltılıq sistemin ən böyük rəqəmini düşün.',
              prompt:
                  'İkilik 1111 ədədi onaltılıq say sistemində hansı simvolla ifadə olunur?',
              options: [
                AnswerOption(id: 'A', text: 'A'),
                AnswerOption(id: 'B', text: 'C'),
                AnswerOption(id: 'C', text: 'D'),
                AnswerOption(id: 'D', text: 'E'),
                AnswerOption(id: 'E', text: 'F'),
              ],
              correctOptionId: 'E',
              explanation: '1111₂ = 8 + 4 + 2 + 1 = 15, onaltılıqda isə 15 = F.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'inf_t2',
      subjectId: 'sub_inf',
      title: 'Alqoritmlər və Proqramlaşdırma',
      subtitle: 'Blok-sxemlər, xassələr və əsas məntiq',
      ordinal: 2,
      quizzes: [
        SeedQuiz(
          id: 'inf_t2_q1',
          topicId: 'inf_t2',
          title: 'Alqoritm əsasları',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'inf_t2_q1_1',
              hint:
                  '“Bəli” və “xeyr” oxlarının çıxdığı, təpəsi yuxarı baxan dördbucaqlını xatırla.',
              prompt: 'Blok-sxemdə şərt bloku hansı həndəsi fiqurla göstərilir?',
              options: [
                AnswerOption(id: 'A', text: 'Düzbucaqlı'),
                AnswerOption(id: 'B', text: 'Romb'),
                AnswerOption(id: 'C', text: 'Paraleloqram'),
                AnswerOption(id: 'D', text: 'Oval'),
                AnswerOption(id: 'E', text: 'Altıbucaqlı'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Blok-sxemdə şərt yoxlanışı (budaqlanma) romb fiquru ilə təsvir olunur.',
            ),
            Question(
              id: 'inf_t2_q1_2',
              hint:
                  'Eyni əmrin iki fərqli cür başa düşülməsinə hansı xassə mane olur?',
              prompt:
                  'Alqoritmin hər bir addımının dəqiq və birmənalı olması onun hansı xassəsidir?',
              options: [
                AnswerOption(id: 'A', text: 'Kütləvilik'),
                AnswerOption(id: 'B', text: 'Müəyyənlik'),
                AnswerOption(id: 'C', text: 'Nəticəlilik'),
                AnswerOption(id: 'D', text: 'Diskretlik'),
                AnswerOption(id: 'E', text: 'Məhdudluq'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Müəyyənlik (determinizm) xassəsi hər bir komandanın icraçı üçün birmənalı olmasını təmin edir.',
            ),
            Question(
              id: 'inf_t2_q1_3',
              hint:
                  'Eyni əmri yüz dəfə yazmamaq üçün hansı quruluşdan istifadə edərdin?',
              prompt:
                  'Proqramlaşdırmada dövr operatoru (for / while) nə üçün işlədilir?',
              options: [
                AnswerOption(id: 'A', text: 'Dəyişəni silmək üçün'),
                AnswerOption(
                    id: 'B', text: 'Eyni əməliyyatı təkrar icra etmək üçün'),
                AnswerOption(id: 'C', text: 'Yalnız səhv tutmaq üçün'),
                AnswerOption(id: 'D', text: 'Proqramı dayandırmaq üçün'),
                AnswerOption(id: 'E', text: 'Faylı sıxışdırmaq üçün'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Dövr strukturu müəyyən şərt ödəndiyi müddətcə təkrarlanan əməliyyatları icra edir.',
            ),
            Question(
              id: 'inf_t2_q1_4',
              hint:
                  'İkinci əmrdə əvvəl sağ tərəfi x-in əvvəlki qiyməti ilə hesabla.',
              prompt:
                  '"x = 5; x = x + 3; print(x)" əmrləri icra olunduqda ekrana nə çıxar?',
              options: [
                AnswerOption(id: 'A', text: '3'),
                AnswerOption(id: 'B', text: '5'),
                AnswerOption(id: 'C', text: '8'),
                AnswerOption(id: 'D', text: '15'),
                AnswerOption(id: 'E', text: '53'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Əvvəlcə x=5 olur, sonra x-in üzərinə 3 gəlinərək yeni qiymət 8 mənimsədilir.',
            ),
            Question(
              id: 'inf_t2_q1_5',
              hint:
                  'Ortadakı elementə baxıb hansı yarını kənarlaşdıracağını necə bilirsən?',
              prompt:
                  'İkili axtarış (Binary Search) alqoritminin işləməsi üçün siyahı necə olmalıdır?',
              options: [
                AnswerOption(id: 'A', text: 'Boş olmalıdır'),
                AnswerOption(id: 'B', text: 'Tək sayda elementli olmalıdır'),
                AnswerOption(id: 'C', text: 'Yalnız mətndən ibarət olmalıdır'),
                AnswerOption(id: 'D', text: 'Təsadüfi düzülmüş olmalıdır'),
                AnswerOption(id: 'E', text: 'Sıralanmış olmalıdır'),
              ],
              correctOptionId: 'E',
              explanation:
                  'İkili axtarış hər addımda axtarış sahəsini yarıya böldüyü üçün siyahının əvvəlcədən sıralanması vacibdir.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'inf_t3',
      subjectId: 'sub_inf',
      title: 'Verilənlər Bazası və Şəbəkələr',
      subtitle: 'SQL əsasları və internet protokolları',
      ordinal: 3,
      quizzes: [
        SeedQuiz(
          id: 'inf_t3_q1',
          topicId: 'inf_t3',
          title: 'SQL və Şəbəkə əsasları',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'inf_t3_q1_1',
              hint:
                  'Sətri tanıdan açarın qiyməti təkrarlana və ya boş qala bilməz.',
              prompt:
                  'Relasiya verilənlər bazasında cədvəldəki hər sətri unikal tanıdan açar necə adlanır?',
              options: [
                AnswerOption(id: 'A', text: 'Foreign Key'),
                AnswerOption(id: 'B', text: 'Primary Key'),
                AnswerOption(id: 'C', text: 'Index Key'),
                AnswerOption(id: 'D', text: 'Sort Key'),
                AnswerOption(id: 'E', text: 'Cache Key'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Primary Key (Əsas açar) cədvəldəki hər bir yazını təkrarsız şəkildə müəyyən edir.',
            ),
            Question(
              id: 'inf_t3_q1_2',
              hint:
                  'Məlumatı dəyişmədən lazım olan sütunları seçən əmri düşün.',
              prompt:
                  'SQL-də cədvəldən məlumat oxumaq üçün hansı əsas əmr işlədilir?',
              options: [
                AnswerOption(id: 'A', text: 'INSERT'),
                AnswerOption(id: 'B', text: 'UPDATE'),
                AnswerOption(id: 'C', text: 'SELECT'),
                AnswerOption(id: 'D', text: 'DELETE'),
                AnswerOption(id: 'E', text: 'DROP'),
              ],
              correctOptionId: 'C',
              explanation:
                  'SELECT sorğusu verilənlər bazasından məlumatları seçib gətirmək üçün istifadə olunur.',
            ),
            Question(
              id: 'inf_t3_q1_3',
              hint:
                  'HTTP-nin qorunan formasında “secure” sözünü hansı hərf bildirir?',
              prompt:
                  'Veb səhifələrin şifrələnmiş və təhlükəsiz ötürülməsi üçün hansı protokol istifadə edilir?',
              options: [
                AnswerOption(id: 'A', text: 'FTP'),
                AnswerOption(id: 'B', text: 'HTTP'),
                AnswerOption(id: 'C', text: 'HTTPS'),
                AnswerOption(id: 'D', text: 'SMTP'),
                AnswerOption(id: 'E', text: 'ICMP'),
              ],
              correctOptionId: 'C',
              explanation:
                  'HTTPS protokolu HTTP-nin TLS/SSL şifrələməsi ilə qorunan təhlükəsiz versiyasıdır.',
            ),
            Question(
              id: 'inf_t3_q1_4',
              hint:
                  'Xidmətin ingiliscə adında “domain” və “name” sözləri var.',
              prompt:
                  'Domen adlarını (məsələn, hazirol.az) IP ünvanlara çevirən xidmət hansıdır?',
              options: [
                AnswerOption(id: 'A', text: 'DHCP'),
                AnswerOption(id: 'B', text: 'SSH'),
                AnswerOption(id: 'C', text: 'POP3'),
                AnswerOption(id: 'D', text: 'NAT'),
                AnswerOption(id: 'E', text: 'DNS'),
              ],
              correctOptionId: 'E',
              explanation:
                  'DNS (Domain Name System) insan oxuya bilən domen adlarını rəqəmsal IP ünvanlara uyğunlaşdırır.',
            ),
            Question(
              id: 'inf_t3_q1_5',
              hint:
                  '“Local” sözünün hansı ölçüdə ərazini ifadə etdiyini düşün.',
              prompt: 'LAN (Local Area Network) hansı tip şəbəkədir?',
              options: [
                AnswerOption(id: 'A', text: 'Qlobal şəbəkə'),
                AnswerOption(
                    id: 'B', text: 'Bir bina və ya ofis daxili lokal şəbəkə'),
                AnswerOption(id: 'C', text: 'Yalnız peyk şəbəkəsi'),
                AnswerOption(id: 'D', text: 'Ölkələrarası magistral xətt'),
                AnswerOption(id: 'E', text: 'Yalnız mobil operator şəbəkəsi'),
              ],
              correctOptionId: 'B',
              explanation:
                  'LAN məhdud ərazidə (ev, məktəb, ofis binası) cihazları birləşdirən lokal şəbəkədir.',
            ),
          ],
        ),
      ],
    ),

    // ── Məntiq ───────────────────────────────────────────────────────────────
    SeedTopic(
      id: 'log_t1',
      subjectId: 'sub_log',
      title: 'Ədədi ardıcıllıqlar',
      subtitle: 'Artım qanunauyğunluqları və gizli əlaqələr',
      ordinal: 1,
      quizzes: [
        SeedQuiz(
          id: 'log_t1_q1',
          topicId: 'log_t1',
          title: 'Sıraları tamamla',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'log_t1_q1_1',
              hint:
                  'Qonşu hədlərin fərqlərini yaz. Hər dəfə fərq nə qədər artır?',
              prompt: 'Ardıcıllığı tamamla: 2, 6, 12, 20, 30, ?',
              options: [
                AnswerOption(id: 'A', text: '38'),
                AnswerOption(id: 'B', text: '40'),
                AnswerOption(id: 'C', text: '42'),
                AnswerOption(id: 'D', text: '44'),
                AnswerOption(id: 'E', text: '46'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Fərqlər ardıcıl cüt ədədlərdir: +4, +6, +8, +10. Növbəti fərq +12 olduğundan 30 + 12 = 42.',
            ),
            Question(
              id: 'log_t1_q1_2',
              hint:
                  'Hər həddi əvvəlkinə böl. Alınan nisbəti son həddə tətbiq et.',
              prompt: 'Ardıcıllığı tamamla: 3, 6, 12, 24, 48, ?',
              options: [
                AnswerOption(id: 'A', text: '72'),
                AnswerOption(id: 'B', text: '84'),
                AnswerOption(id: 'C', text: '96'),
                AnswerOption(id: 'D', text: '108'),
                AnswerOption(id: 'E', text: '120'),
              ],
              correctOptionId: 'C',
              explanation: 'Hər hədd əvvəlkinin 2 mislidir: 48 × 2 = 96.',
            ),
            Question(
              id: 'log_t1_q1_3',
              hint:
                  '5 və 8-dən 13 necə alınır? Eyni qaydanı son iki həddə tətbiq et.',
              prompt:
                  'Fibonaççi ardıcıllığında növbəti hədd hansıdır? 1, 1, 2, 3, 5, 8, 13, ?',
              options: [
                AnswerOption(id: 'A', text: '18'),
                AnswerOption(id: 'B', text: '20'),
                AnswerOption(id: 'C', text: '21'),
                AnswerOption(id: 'D', text: '24'),
                AnswerOption(id: 'E', text: '26'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Hər hədd özündən əvvəlki iki həddin cəminə bərabərdir: 8 + 13 = 21.',
            ),
            Question(
              id: 'log_t1_q1_4',
              hint:
                  'Hər addımda çıxılan ədədləri sırala. Növbəti çıxılanı tap.',
              prompt:
                  'Sual işarəsinin yerinə hansı ədəd uyğundur? 100, 95, 85, 70, 50, ?',
              options: [
                AnswerOption(id: 'A', text: '20'),
                AnswerOption(id: 'B', text: '25'),
                AnswerOption(id: 'C', text: '30'),
                AnswerOption(id: 'D', text: '35'),
                AnswerOption(id: 'E', text: '40'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Azalma 5-5 artır: -5, -10, -15, -20. Növbəti addımda -25 çıxılır: 50 - 25 = 25.',
            ),
            Question(
              id: 'log_t1_q1_5',
              hint:
                  'Hər həddin kvadrat kökünü tap və alınan sıranı davam etdir.',
              prompt: 'Ardıcıllığı tap: 4, 9, 16, 25, 36, ?',
              options: [
                AnswerOption(id: 'A', text: '42'),
                AnswerOption(id: 'B', text: '45'),
                AnswerOption(id: 'C', text: '47'),
                AnswerOption(id: 'D', text: '48'),
                AnswerOption(id: 'E', text: '49'),
              ],
              correctOptionId: 'E',
              explanation:
                  'Bunlar ardıcıl tam ədədlərin kvadratlarıdır: 2², 3², 4², 5², 6², növbəti 7² = 49.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'log_t2',
      subjectId: 'sub_log',
      title: 'Məntiqi nəticə və Şifrələr',
      subtitle: 'Deduksiya, sıralama və kodlaşdırma',
      ordinal: 2,
      quizzes: [
        SeedQuiz(
          id: 'log_t2_q1',
          topicId: 'log_t2',
          title: 'Məntiqi analiz',
          estimatedMinutes: 4,
          questions: [
            Question(
              id: 'log_t2_q1_1',
              hint:
                  'Ümumi qaydanı Elvinin daxil olduğu qrupa tətbiq et.',
              prompt:
                  '"Bütün proqramçılar məntiq bilir. Elvin proqramçıdır." Bu ifadələrdən hansı mütləq doğrudur?',
              options: [
                AnswerOption(id: 'A', text: 'Məntiq bilən hər kəs proqramçıdır'),
                AnswerOption(id: 'B', text: 'Elvin məntiq bilir'),
                AnswerOption(id: 'C', text: 'Elvin yalnız riyaziyyat bilir'),
                AnswerOption(id: 'D', text: 'Heç bir proqramçı məntiq bilmir'),
                AnswerOption(id: 'E', text: 'Heç bir nəticə çıxmır'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Bütün proqramçılar məntiq bildiyi və Elvin də proqramçı olduğu üçün Elvinin məntiq bildiyi mütləq doğrudur.',
            ),
            Question(
              id: 'log_t2_q1_2',
              hint:
                  'Üç adı boy sırasına düz. Əli ortada olacaq.',
              prompt:
                  'Əli Vəlidən hündürdür, Səməd isə Əlidən hündürdür. Onlardan boyca ən qısası kimdir?',
              options: [
                AnswerOption(id: 'A', text: 'Əli'),
                AnswerOption(id: 'B', text: 'Səməd'),
                AnswerOption(id: 'C', text: 'Vəli'),
                AnswerOption(id: 'D', text: 'Əli və Səməd eyni boydadır'),
                AnswerOption(id: 'E', text: 'Müəyyən etmək olmur'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Sıralama: Səməd > Əli > Vəli. Deməli ən qısası Vəlidir.',
            ),
            Question(
              id: 'log_t2_q1_3',
              hint:
                  'Hər iki nümunədə eyni hərfin hansı rəqəmə uyğun gəldiyini yoxla.',
              prompt: 'ATA = 121 və TAT = 212 olarsa, AAT nəyə bərabərdir?',
              options: [
                AnswerOption(id: 'A', text: '112'),
                AnswerOption(id: 'B', text: '122'),
                AnswerOption(id: 'C', text: '211'),
                AnswerOption(id: 'D', text: '221'),
                AnswerOption(id: 'E', text: '121'),
              ],
              correctOptionId: 'A',
              explanation:
                  'Hərflərin uyğunluğu: A = 1, T = 2. Buna görə AAT = 112 olur.',
            ),
            Question(
              id: 'log_t2_q1_4',
              hint:
                  'Saatın üzünü 12 bərabər hissəyə böl. 12 ilə 3 arasında neçə hissə var?',
              prompt:
                  'Saat tam 15:00 olduqda saat və dəqiqə əqrəbləri arasındakı kiçik bucaq neçə dərəcədir?',
              options: [
                AnswerOption(id: 'A', text: '45°'),
                AnswerOption(id: 'B', text: '60°'),
                AnswerOption(id: 'C', text: '90°'),
                AnswerOption(id: 'D', text: '120°'),
                AnswerOption(id: 'E', text: '180°'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Saat 3:00-da dəqiqə əqrəbi 12-də, saat əqrəbi 3-də olur. 3 saatlıq fərq 3 × 30° = 90° edir.',
            ),
            Question(
              id: 'log_t2_q1_5',
              hint:
                  'İki sıra nömrəsini toplayanda Aynuru neçə dəfə sayırsan?',
              prompt:
                  'Bir sırada Aynur öndən 5-ci, arxadan isə 7-cidir. Sırada cəmi neçə nəfər var?',
              options: [
                AnswerOption(id: 'A', text: '10'),
                AnswerOption(id: 'B', text: '11'),
                AnswerOption(id: 'C', text: '12'),
                AnswerOption(id: 'D', text: '13'),
                AnswerOption(id: 'E', text: '14'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Aynur həm öndən, həm arxadan sayıldığı üçün 5 + 7 - 1 = 11 nəfər var.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'log_t3',
      subjectId: 'sub_log',
      title: 'Analogiya və Münasibətlər',
      subtitle: 'Söz cütləri və qrupdan fərqlənəni tapmaq',
      ordinal: 3,
      quizzes: [
        SeedQuiz(
          id: 'log_t3_q1',
          topicId: 'log_t3',
          title: 'Analogiya testləri',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'log_t3_q1_1',
              hint:
                  'Birinci cütdə peşə ilə iş yeri arasındakı əlaqəyə bax.',
              prompt: 'Həkim : Xəstəxana :: Müəllim : ?',
              options: [
                AnswerOption(id: 'A', text: 'Dəftər'),
                AnswerOption(id: 'B', text: 'Məktəb'),
                AnswerOption(id: 'C', text: 'Şagird'),
                AnswerOption(id: 'D', text: 'İmtahan'),
                AnswerOption(id: 'E', text: 'Kitabxana'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Əlaqə "peşə — iş yeri" münasibətidir: həkim xəstəxanada, müəllim məktəbdə işləyir.',
            ),
            Question(
              id: 'log_t3_q1_2',
              hint:
                  'Səhifələr kitabı təşkil edir. Binanın təkrarlanan hissələrini düşün.',
              prompt: 'Kitab : Səhifə :: Bina : ?',
              options: [
                AnswerOption(id: 'A', text: 'Mərtəbə'),
                AnswerOption(id: 'B', text: 'Usta'),
                AnswerOption(id: 'C', text: 'Küçə'),
                AnswerOption(id: 'D', text: 'Şəhər'),
                AnswerOption(id: 'E', text: 'Lift'),
              ],
              correctOptionId: 'A',
              explanation:
                  'Kitab səhifələrdən, bina isə mərtəbələrdən təşkil olunur (bütöv — hissə əlaqəsi).',
            ),
            Question(
              id: 'log_t3_q1_3',
              hint:
                  'Fiqurlardan hansının həcmi var?',
              prompt: 'Məntiqi cəhətdən fərqli olanı tap:',
              options: [
                AnswerOption(id: 'A', text: 'Üçbucaq'),
                AnswerOption(id: 'B', text: 'Kvadrat'),
                AnswerOption(id: 'C', text: 'Dairə'),
                AnswerOption(id: 'D', text: 'Kub'),
                AnswerOption(id: 'E', text: 'Romb'),
              ],
              correctOptionId: 'D',
              explanation:
                  'Üçbucaq, kvadrat, dairə və romb 2D müstəvi fiqurlarıdır; kub isə 3D fəza fiqurudur.',
            ),
            Question(
              id: 'log_t3_q1_4',
              hint:
                  'Alətlə onun gördüyü iş arasındakı əlaqəni tap.',
              prompt: 'Qələm : Yazmaq :: Qayçı : ?',
              options: [
                AnswerOption(id: 'A', text: 'Kağız'),
                AnswerOption(id: 'B', text: 'Kəsmək'),
                AnswerOption(id: 'C', text: 'Birləşdirmək'),
                AnswerOption(id: 'D', text: 'Ölçmək'),
                AnswerOption(id: 'E', text: 'Boyamaq'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Əlaqə "alət — funksiya"dır: qələmlə yazırlar, qayçı ilə kəsirlər.',
            ),
            Question(
              id: 'log_t3_q1_5',
              hint:
                  'Spidometr sürəti ölçür. İkinci cüt üçün də ölçü cihazı axtar.',
              prompt: 'Sürət : Spidometr :: Temperatur : ?',
              options: [
                AnswerOption(id: 'A', text: 'Barometr'),
                AnswerOption(id: 'B', text: 'Kompas'),
                AnswerOption(id: 'C', text: 'Tərəzi'),
                AnswerOption(id: 'D', text: 'Hiqrometr'),
                AnswerOption(id: 'E', text: 'Termometr'),
              ],
              correctOptionId: 'E',
              explanation:
                  'Sürəti spidometr ölçdüyü kimi, temperaturu da termometr ölçür.',
            ),
          ],
        ),
      ],
    ),

    // ── Azərbaycan dili ──────────────────────────────────────────────────────
    SeedTopic(
      id: 'az_t1',
      subjectId: 'sub_az',
      title: 'Fonetika və Orfoqrafiya',
      subtitle: 'Saitlər, ahəng qanunu və düzgün yazılış',
      ordinal: 1,
      quizzes: [
        SeedQuiz(
          id: 'az_t1_q1',
          topicId: 'az_t1',
          title: 'Fonetika əsasları',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'az_t1_q1_1',
              prompt: 'Azərbaycan dilində neçə sait səs var?',
              options: [
                AnswerOption(id: 'A', text: '7'),
                AnswerOption(id: 'B', text: '8'),
                AnswerOption(id: 'C', text: '9'),
                AnswerOption(id: 'D', text: '10'),
                AnswerOption(id: 'E', text: '12'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Azərbaycan dilində 9 sait səs vardır: a, ı, o, u, e, ə, i, ö, ü.',
            ),
            Question(
              id: 'az_t1_q1_2',
              prompt: 'Hansı bənddə yalnız incə saitlərdən ibarət söz verilib?',
              options: [
                AnswerOption(id: 'A', text: 'Kitab'),
                AnswerOption(id: 'B', text: 'Dəftər'),
                AnswerOption(id: 'C', text: 'Qələm'),
                AnswerOption(id: 'D', text: 'İmtahan'),
                AnswerOption(id: 'E', text: 'Məktub'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Dəftər" sözündəki hər iki "ə" saiti incədir. Digər sözlərdə qalın saitlər ("a", "u") işlənmişdir.',
            ),
            Question(
              id: 'az_t1_q1_3',
              prompt: 'Hansı sözün yazılışı orfoqrafik baxımdan düzgündür?',
              options: [
                AnswerOption(id: 'A', text: 'Kiprik'),
                AnswerOption(id: 'B', text: 'Kirpik'),
                AnswerOption(id: 'C', text: 'Kipriy'),
                AnswerOption(id: 'D', text: 'Kirpiy'),
                AnswerOption(id: 'E', text: 'Kiprikc'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Sözün düzgün yazılışı "kirpik"dir; danışıqda bəzən "r" və "p" səslərinin yeri dəyişik tələffüz olunur.',
            ),
            Question(
              id: 'az_t1_q1_4',
              prompt: '"İ" saiti hansı xüsusiyyətlərə malikdir?',
              options: [
                AnswerOption(id: 'A', text: 'Qalın, açıq, dodaqlanan'),
                AnswerOption(id: 'B', text: 'İncə, qapalı, dodaqlanmayan'),
                AnswerOption(id: 'C', text: 'İncə, açıq, dodaqlanan'),
                AnswerOption(id: 'D', text: 'Qalın, qapalı, dodaqlanmayan'),
                AnswerOption(id: 'E', text: 'İncə, qapalı, dodaqlanan'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"İ" saiti dilin vəziyyətinə görə incə, çənənin vəziyyətinə görə qapalı, dodaqlara görə dodaqlanmayandır.',
            ),
            Question(
              id: 'az_t1_q1_5',
              prompt: 'Ahəng qanunu nəyi ifadə edir?',
              options: [
                AnswerOption(id: 'A', text: 'Sözdə samitlərin qoşalaşmasını'),
                AnswerOption(id: 'B', text: 'Vurğunun son hecaya düşməsini'),
                AnswerOption(id: 'C', text: 'Sözün kökünün dəyişməməsini'),
                AnswerOption(id: 'D', text: 'Cümlədə söz sırasının sabitliyini'),
                AnswerOption(
                  id: 'E',
                  text: 'Sözdə qalın və ya incə saitlərin bir-birini izləməsini',
                ),
              ],
              correctOptionId: 'E',
              explanation:
                  'Ahəng qanunu sözdə qalın və ya incə saitlərin bir-birini izləməsi qanunudur.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'az_t2',
      subjectId: 'sub_az',
      title: 'Morfologiya (Nitq hissələri)',
      subtitle: 'Əsas və köməkçi nitq hissələri',
      ordinal: 2,
      quizzes: [
        SeedQuiz(
          id: 'az_t2_q1',
          topicId: 'az_t2',
          title: 'Nitq hissələri',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'az_t2_q1_1',
              prompt:
                  'Hansı əsas nitq hissəsi əşyanın əlamətini və keyfiyyətini bildirir?',
              options: [
                AnswerOption(id: 'A', text: 'İsim'),
                AnswerOption(id: 'B', text: 'Sifət'),
                AnswerOption(id: 'C', text: 'Say'),
                AnswerOption(id: 'D', text: 'Zərf'),
                AnswerOption(id: 'E', text: 'Əvəzlik'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Sifət əşyanın əlamətini və keyfiyyətini bildirib "necə? nə cür? hansı?" suallarına cavab verir.',
            ),
            Question(
              id: 'az_t2_q1_2',
              prompt: '"Oxumaq" sözü felin hansı təsriflənməyən formasıdır?',
              options: [
                AnswerOption(id: 'A', text: 'Feli sifət'),
                AnswerOption(id: 'B', text: 'Feli bağlama'),
                AnswerOption(id: 'C', text: 'Məsdər'),
                AnswerOption(id: 'D', text: 'Əmr şəkli'),
                AnswerOption(id: 'E', text: 'Arzu şəkli'),
              ],
              correctOptionId: 'C',
              explanation:
                  '"-maq / -mək" şəkilçisi ilə düzələn forma məsdər adlanır.',
            ),
            Question(
              id: 'az_t2_q1_3',
              prompt: 'Hansı bənddə yalnız saylar verilmişdir?',
              options: [
                AnswerOption(id: 'A', text: 'Beş, onuncu, xeyli'),
                AnswerOption(id: 'B', text: 'Az, çox, yaxşı'),
                AnswerOption(id: 'C', text: 'İki, ikinci, ikilik'),
                AnswerOption(id: 'D', text: 'Birinci, tək, səhər'),
                AnswerOption(id: 'E', text: 'Üç, üçlük, böyük'),
              ],
              correctOptionId: 'A',
              explanation:
                  '"Beş" (miqdar), "onuncu" (sıra) və "xeyli" (qeyri-müəyyən miqdar) saylardır.',
            ),
            Question(
              id: 'az_t2_q1_4',
              prompt: 'Əvəzlik nitq hissəsinin əsas funksiyası nədir?',
              options: [
                AnswerOption(id: 'A', text: 'Hərəkətin zamanını bildirmək'),
                AnswerOption(
                    id: 'B', text: 'Digər əsas nitq hissələrini əvəz etmək'),
                AnswerOption(id: 'C', text: 'Yalnız sual vermək'),
                AnswerOption(id: 'D', text: 'Cümlələri bağlamaq'),
                AnswerOption(id: 'E', text: 'Yalnız hiss-həyəcan bildirmək'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Əvəzlik isim, sifət, say kimi əsas nitq hissələrinin yerində işlənir.',
            ),
            Question(
              id: 'az_t2_q1_5',
              prompt:
                  'Cümlə üzvlərini və ya cümlələri bir-birinə bağlayan köməkçi nitq hissəsi hansıdır?',
              options: [
                AnswerOption(id: 'A', text: 'Qoşma'),
                AnswerOption(id: 'B', text: 'Ədat'),
                AnswerOption(id: 'C', text: 'Bağlayıcı'),
                AnswerOption(id: 'D', text: 'Nida'),
                AnswerOption(id: 'E', text: 'Modal söz'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Bağlayıcı sözlər, cümlə üzvləri və mürəkkəb cümlənin tərəfləri arasında əlaqə yaradır.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'az_t3',
      subjectId: 'sub_az',
      title: 'Sintaksis',
      subtitle: 'Cümlə üzvləri və cümlə növləri',
      ordinal: 3,
      quizzes: [
        SeedQuiz(
          id: 'az_t3_q1',
          topicId: 'az_t3',
          title: 'Cümlə üzvləri',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'az_t3_q1_1',
              prompt: 'Cümlənin baş üzvləri hansılardır?',
              options: [
                AnswerOption(id: 'A', text: 'Təyin və tamamlıq'),
                AnswerOption(id: 'B', text: 'Mübtəda və xəbər'),
                AnswerOption(id: 'C', text: 'Xəbər və zərflik'),
                AnswerOption(id: 'D', text: 'Mübtəda və təyin'),
                AnswerOption(id: 'E', text: 'Tamamlıq və zərflik'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Mübtəda və xəbər cümlənin qrammatik əsasını — baş üzvlərini təşkil edir.',
            ),
            Question(
              id: 'az_t3_q1_2',
              prompt:
                  '"Şagirdlər dərsi diqqətlə dinlədilər" cümləsində "diqqətlə" sözü hansı üzvdür?',
              options: [
                AnswerOption(id: 'A', text: 'Təyin'),
                AnswerOption(id: 'B', text: 'Tamamlıq'),
                AnswerOption(id: 'C', text: 'Tərzi-hərəkət zərfliyi'),
                AnswerOption(id: 'D', text: 'Mübtəda'),
                AnswerOption(id: 'E', text: 'Xəbər'),
              ],
              correctOptionId: 'C',
              explanation:
                  '"Necə? nə tərzdə dinlədilər?" sualına cavab verdiyi üçün tərzi-hərəkət zərfliyidir.',
            ),
            Question(
              id: 'az_t3_q1_3',
              prompt:
                  'Mübtədası olmayan və təsəvvür edilməyən təktərkibli sadə cümlə növü hansıdır?',
              options: [
                AnswerOption(id: 'A', text: 'Müəyyən şəxsli cümlə'),
                AnswerOption(id: 'B', text: 'Şəxssiz cümlə'),
                AnswerOption(id: 'C', text: 'Adlıq cümlə'),
                AnswerOption(id: 'D', text: 'Ümumi şəxsli cümlə'),
                AnswerOption(id: 'E', text: 'Qeyri-müəyyən şəxsli cümlə'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Şəxssiz cümlələrdə mübtəda olmur və onu bərpa etmək də mümkün deyil.',
            ),
            Question(
              id: 'az_t3_q1_4',
              prompt: '"Hansı?" sualı hansı ikinci dərəcəli üzvə verilir?',
              options: [
                AnswerOption(id: 'A', text: 'Tamamlıq'),
                AnswerOption(id: 'B', text: 'Təyin'),
                AnswerOption(id: 'C', text: 'Zərflik'),
                AnswerOption(id: 'D', text: 'Xəbər'),
                AnswerOption(id: 'E', text: 'Mübtəda'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Təyin əşyanın əlamətini bildirir və "necə? nə cür? hansı?" suallarına cavab verir.',
            ),
            Question(
              id: 'az_t3_q1_5',
              prompt:
                  'Tabesiz mürəkkəb cümlənin tərəfləri bir-birinə necə bağlanır?',
              options: [
                AnswerOption(id: 'A', text: 'Biri digərinə tabe olaraq'),
                AnswerOption(
                  id: 'B',
                  text: 'Bərabərhüquqlu şəkildə, asılı olmadan',
                ),
                AnswerOption(id: 'C', text: 'Yalnız "ki" bağlayıcısı ilə'),
                AnswerOption(id: 'D', text: 'Yalnız şərt şəkilçisi ilə'),
                AnswerOption(id: 'E', text: 'Yalnız feli bağlama ilə'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Tabesiz mürəkkəb cümlənin komponentləri məna və qrammatik cəhətdən bərabərhüquqludur.',
            ),
          ],
        ),
      ],
    ),

    // ── İngilis dili ─────────────────────────────────────────────────────────
    SeedTopic(
      id: 'eng_t1',
      subjectId: 'sub_eng',
      title: 'Tenses & Grammar',
      subtitle: 'Zamanlar, məchul növ və şərt cümlələri',
      ordinal: 1,
      quizzes: [
        SeedQuiz(
          id: 'eng_t1_q1',
          topicId: 'eng_t1',
          title: 'Zaman formaları',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'eng_t1_q1_1',
              hint:
                  '“Every Saturday” vərdiş bildirir. Mübtədanın üçüncü şəxs tək olduğunu nəzərə al.',
              prompt:
                  'Düzgün variantı seç: "She ___ to the library every Saturday."',
              options: [
                AnswerOption(id: 'A', text: 'go'),
                AnswerOption(id: 'B', text: 'goes'),
                AnswerOption(id: 'C', text: 'going'),
                AnswerOption(id: 'D', text: 'gone'),
                AnswerOption(id: 'E', text: 'to go'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Every Saturday" Present Simple zaman göstəricisidir; III şəxs təkdə (She) felə -es artırılır: goes.',
            ),
            Question(
              id: 'eng_t1_q1_2',
              hint:
                  'Telefon zəng çalanda yemək hazırlamaq hələ davam edirdi.',
              prompt:
                  'Cümləni tamamla: "While I ___ dinner, the phone rang."',
              options: [
                AnswerOption(id: 'A', text: 'cook'),
                AnswerOption(id: 'B', text: 'cooked'),
                AnswerOption(id: 'C', text: 'was cooking'),
                AnswerOption(id: 'D', text: 'have cooked'),
                AnswerOption(id: 'E', text: 'will cook'),
              ],
              correctOptionId: 'C',
              explanation:
                  'Keçmişdə davam edən hərəkəti (was cooking) başqa bir qısa hərəkət (rang) kəsdiyi üçün Past Continuous işlənir.',
            ),
            Question(
              id: 'eng_t1_q1_3',
              hint:
                  '2018 hərəkətin başlanğıcını göstərir. Hansı sözönü bu mənanı verir?',
              prompt:
                  'Düzgün önlüyü seç: "They have lived in Baku ___ 2018."',
              options: [
                AnswerOption(id: 'A', text: 'for'),
                AnswerOption(id: 'B', text: 'since'),
                AnswerOption(id: 'C', text: 'from'),
                AnswerOption(id: 'D', text: 'during'),
                AnswerOption(id: 'E', text: 'by'),
              ],
              correctOptionId: 'B',
              explanation:
                  'Dəqiq başlanğıc ili (2018) verildikdə Present Perfect ilə "since" işlədilir.',
            ),
            Question(
              id: 'eng_t1_q1_4',
              hint:
                  '“Yesterday” keçmişə aiddir. Məktub hərəkətin təsirinə məruz qalır.',
              prompt: 'Məchul növü seç: "The letter ___ yesterday."',
              options: [
                AnswerOption(id: 'A', text: 'sent'),
                AnswerOption(id: 'B', text: 'was sent'),
                AnswerOption(id: 'C', text: 'is sent'),
                AnswerOption(id: 'D', text: 'has sent'),
                AnswerOption(id: 'E', text: 'will send'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Yesterday" keçmiş zamanı göstərir; məktub göndərildiyi üçün Past Simple Passive ("was sent") lazımdır.',
            ),
            Question(
              id: 'eng_t1_q1_5',
              hint:
                  'Sabaha aid real şərtin nəticəsini hansı gələcək zaman forması bildirir?',
              prompt:
                  'Şərt cümləsini tamamla: "If it rains tomorrow, we ___ at home."',
              options: [
                AnswerOption(id: 'A', text: 'stay'),
                AnswerOption(id: 'B', text: 'stayed'),
                AnswerOption(id: 'C', text: 'would stayed'),
                AnswerOption(id: 'D', text: 'staying'),
                AnswerOption(id: 'E', text: 'will stay'),
              ],
              correctOptionId: 'E',
              explanation:
                  'First Conditional quruluşu: If + Present Simple, ... will + V1 ("will stay").',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'eng_t2',
      subjectId: 'sub_eng',
      title: 'Vocabulary in Context',
      subtitle: 'Sinonimlər, antonimlər və ifadələr',
      ordinal: 2,
      quizzes: [
        SeedQuiz(
          id: 'eng_t2_q1',
          topicId: 'eng_t2',
          title: 'Söz ehtiyatı',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'eng_t2_q1_1',
              hint:
                  '“Water is essential for life” cümləsində suyun rolunu düşün.',
              prompt: '"Essential" sözünün sinonimi hansıdır?',
              options: [
                AnswerOption(id: 'A', text: 'Optional'),
                AnswerOption(id: 'B', text: 'Crucial'),
                AnswerOption(id: 'C', text: 'Minor'),
                AnswerOption(id: 'D', text: 'Temporary'),
                AnswerOption(id: 'E', text: 'Careless'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Essential" (vacib, əsas) sözünün yaxın mənalısı "crucial"dır.',
            ),
            Question(
              id: 'eng_t2_q1_2',
              hint:
                  'Bir şey qıt olmayanda onun miqdarı necə ola bilər?',
              prompt: '"Scarce" (qıt, nadir) sözünün antonimi hansıdır?',
              options: [
                AnswerOption(id: 'A', text: 'Rare'),
                AnswerOption(id: 'B', text: 'Empty'),
                AnswerOption(id: 'C', text: 'Abundant'),
                AnswerOption(id: 'D', text: 'Fragile'),
                AnswerOption(id: 'E', text: 'Limited'),
              ],
              correctOptionId: 'C',
              explanation:
                  '"Abundant" (bol, çoxlu) "scarce" sözünün əks mənalısıdır.',
            ),
            Question(
              id: 'eng_t2_q1_3',
              hint:
                  'Görüş əvvəl bu günə, sonra isə gələn həftəyə təyin olunub. Nə dəyişib?',
              prompt: '"To postpone a meeting" ifadəsinin mənası nədir?',
              options: [
                AnswerOption(id: 'A', text: 'Görüşü daha erkənə çəkmək'),
                AnswerOption(id: 'B', text: 'Görüşü sonrakı vaxta təxirə salmaq'),
                AnswerOption(id: 'C', text: 'Görüşü qısaltmaq'),
                AnswerOption(id: 'D', text: 'Görüşdə iştirak etməmək'),
                AnswerOption(id: 'E', text: 'Görüşü tamamilə unutmaq'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Postpone" təxirə salmaq, daha sonrakı vaxta keçirmək deməkdir.',
            ),
            Question(
              id: 'eng_t2_q1_4',
              hint:
                  '“Take an interest ___ something” ifadəsindəki sözönünü xatırla.',
              prompt:
                  'Düzgün sözönünü seç: "He is interested ___ artificial intelligence."',
              options: [
                AnswerOption(id: 'A', text: 'on'),
                AnswerOption(id: 'B', text: 'at'),
                AnswerOption(id: 'C', text: 'in'),
                AnswerOption(id: 'D', text: 'for'),
                AnswerOption(id: 'E', text: 'with'),
              ],
              correctOptionId: 'C',
              explanation: '"Interested in something" sabit söz birləşməsidir.',
            ),
            Question(
              id: 'eng_t2_q1_5',
              hint:
                  '“Rely on someone” ifadəsi həmin insana münasibətini necə göstərir?',
              prompt: '"Reliable" sözü hansı xüsusiyyəti ifadə edir?',
              options: [
                AnswerOption(id: 'A', text: 'Etibarlı və sözünə güvənilən'),
                AnswerOption(id: 'B', text: 'Tez təslim olan'),
                AnswerOption(id: 'C', text: 'Səbirsiz və tələskən'),
                AnswerOption(id: 'D', text: 'Qərarsız'),
                AnswerOption(id: 'E', text: 'Diqqətsiz'),
              ],
              correctOptionId: 'A',
              explanation:
                  '"Reliable" etibarlı, güvənilə bilən şəxs və ya mənbə mənasını verir.',
            ),
          ],
        ),
      ],
    ),
    SeedTopic(
      id: 'eng_t3',
      subjectId: 'sub_eng',
      title: 'Sentence Structure & Logic',
      subtitle: 'Modal fellər, müqayisə və bağlayıcı əvəzliklər',
      ordinal: 3,
      quizzes: [
        SeedQuiz(
          id: 'eng_t3_q1',
          topicId: 'eng_t3',
          title: 'Qrammatik quruluş',
          estimatedMinutes: 3,
          questions: [
            Question(
              id: 'eng_t3_q1_1',
              hint:
                  '“Students” sayıla bilən cəm isimdir. Həm feli, həm də miqdar sözünü yoxla.',
              prompt: 'Qrammatik cəhətdən düzgün cümləni seç:',
              options: [
                AnswerOption(
                    id: 'A', text: 'There is many students in the hall.'),
                AnswerOption(
                    id: 'B', text: 'There are many students in the hall.'),
                AnswerOption(
                    id: 'C', text: 'There are much students in the hall.'),
                AnswerOption(
                    id: 'D', text: 'There have many students in the hall.'),
                AnswerOption(
                    id: 'E', text: 'There is a few students in the hall.'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Students" cəm isim olduğu üçün "There are" və sayılan isimlə "many" işlədilir.',
            ),
            Question(
              id: 'eng_t3_q1_2',
              hint:
                  'Qaydanın məcburi olduğunu bildirən modal feli axtar.',
              prompt:
                  'Düzgün modal feli seç: "You ___ wear a seatbelt while driving."',
              options: [
                AnswerOption(id: 'A', text: 'must'),
                AnswerOption(id: 'B', text: 'mustn’t'),
                AnswerOption(id: 'C', text: 'may not'),
                AnswerOption(id: 'D', text: 'can’t'),
                AnswerOption(id: 'E', text: 'needn’t'),
              ],
              correctOptionId: 'A',
              explanation:
                  'Təhlükəsizlik kəməri taxmaq məcburi qayda olduğu üçün "must" istifadə olunur.',
            ),
            Question(
              id: 'eng_t3_q1_3',
              hint:
                  '“Than” müqayisə bildirir. “Easy” sözünün sonundakı y necə dəyişir?',
              prompt:
                  'Müqayisə dərəcəsini seç: "This exam is ___ than the previous one."',
              options: [
                AnswerOption(id: 'A', text: 'easy'),
                AnswerOption(id: 'B', text: 'more easy'),
                AnswerOption(id: 'C', text: 'easier'),
                AnswerOption(id: 'D', text: 'easiest'),
                AnswerOption(id: 'E', text: 'most easy'),
              ],
              correctOptionId: 'C',
              explanation:
                  '"-y" ilə bitən ikihecalı sifətlərdə müqayisə dərəcəsi "-ier" ilə düzəlir: easier.',
            ),
            Question(
              id: 'eng_t3_q1_4',
              hint:
                  'Hərəkətin necə icra edildiyini bildirən sözü tap.',
              prompt: 'Hansı söz zərfdir (adverb)?',
              options: [
                AnswerOption(id: 'A', text: 'quick'),
                AnswerOption(id: 'B', text: 'quickly'),
                AnswerOption(id: 'C', text: 'quickness'),
                AnswerOption(id: 'D', text: 'quieter'),
                AnswerOption(id: 'E', text: 'quickest'),
              ],
              correctOptionId: 'B',
              explanation:
                  '"Quickly" (-ly şəkilçili) hərəkətin tərzini bildirən zərfdir.',
            ),
            Question(
              id: 'eng_t3_q1_5',
              hint:
                  'Əvəzlik “book” sözünə aiddir. Cansız əşyalar üçün hansı forma işlənir?',
              prompt:
                  'Düzgün nisbi əvəzliyi seç: "The book ___ you gave me is great."',
              options: [
                AnswerOption(id: 'A', text: 'who'),
                AnswerOption(id: 'B', text: 'whom'),
                AnswerOption(id: 'C', text: 'which'),
                AnswerOption(id: 'D', text: 'whose'),
                AnswerOption(id: 'E', text: 'where'),
              ],
              correctOptionId: 'C',
              explanation:
                  '"Book" cansız əşya olduğu üçün nisbi əvəzlik kimi "which" (və ya "that") işlədilir.',
            ),
          ],
        ),
      ],
    ),
  ];
}
