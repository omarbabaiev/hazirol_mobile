import '../models/question.dart';
import 'mock_seed_data.dart';

/// Local practice and assessment content.
/// Keep the order of published items stable: saved attempts refer to their IDs.
class ExamItem {
  const ExamItem(this.topic, this.question);
  final String topic;
  final Question question;

  String get subject => ExamBank.subjects[topic.split('_').first]!;
  String get title => ExamBank.topics[topic]!;
  bool get open => question.options.isEmpty;
  String get answer => open
      ? question.correctOptionId
      : question.options
          .firstWhere((o) => o.id == question.correctOptionId)
          .text;
  bool correct(String? value) => open
      ? value?.trim().toLowerCase() == answer.toLowerCase()
      : value == question.correctOptionId;
}

abstract final class ExamBank {
  static const subjects = {
    'log': 'Məntiq',
    'inf': 'İnformatika',
    'eng': 'İngilis dili'
  };
  static const topics = {
    'log_t1': 'Ədədi ardıcıllıqlar',
    'log_t2': 'Məntiqi nəticə və şifrələr',
    'log_t3': 'Analogiya və münasibətlər',
    'inf_t1': 'Say sistemləri',
    'inf_t2': 'Alqoritmlər və proqramlaşdırma',
    'inf_t3': 'Verilənlər bazası və şəbəkələr',
    'eng_t1': 'Tenses & Grammar',
    'eng_t2': 'Vocabulary in Context',
    'eng_t3': 'Sentence Structure & Logic',
  };
  static const units = {
    'sub_inf': 'İnformatikanın əsasları',
    'sub_log': 'Məntiqin əsasları',
    'sub_eng': 'İngilis dilinin əsasları'
  };
  static const lessons = {
    'log_t1': ['Fərqlər və artımlar', 'Qarışıq ardıcıllıqlar'],
    'inf_t1': ['Sistemlər arasında çevirmələr'],
    'eng_t1': ['Keçmiş və indiki zaman', 'Zamanların müqayisəsi'],
    'log_t2': ['Hərf şifrələri', 'Şifrələmə məşqi'],
    'log_t3': ['Yaş münasibətləri', 'Sıra və nisbət'],
    'inf_t2': ['Dövr operatorları', 'Dəyişənlərin qiyməti'],
    'inf_t3': ['İkilik ünvanlama', 'Şəbəkə və cədvəl tutumu'],
    'eng_t2': ['Sinonimlər', 'Sözlərin mənaları'],
    'eng_t3': ['Şərt və nisbi cümlələr', 'Cümlə quruluşu'],
  };
  static List<String> sections(String subject) => topics.keys
      .where((id) => id.startsWith('${subject.substring(4)}_'))
      .toList();
  static ExamItem _item(String topic, int n, String prompt, String correct,
      String why, List<String> other,
      {bool open = false}) {
    final options = <AnswerOption>[];
    if (!open) {
      final values = other.toList();
      // Keep the answer key stable across devices and resumed sessions.
      final seed =
          '$topic/$n'.codeUnits.fold(17, (a, b) => (a * 31 + b) & 0xffffff);
      final slot = ((seed * 110351 + 12345) ~/ 65536) % (values.length + 1);
      values.insert(slot, correct);
      for (final (i, text) in values.indexed) {
        options.add(AnswerOption(id: 'ABCDE'[i], text: text));
      }
    }
    return ExamItem(
        topic,
        Question(
            id: 'v1/$topic/$n',
            prompt: prompt,
            hint: switch (topic) {
              'inf_t1' => 'Əvvəlcə ədədi mərtəbə qiymətlərinə ayır.',
              'inf_t2' =>
                'Hər addımdan sonra dəyişənlərin yeni qiymətlərini yaz.',
              'inf_t3' => n % 3 == 2
                  ? 'Ədədi ikilik sistemə çevir.'
                  : 'Bir vahidə düşən miqdarı vahidlərin sayına vur.',
              'log_t1' =>
                'Qonşu hədlərin fərqlərini və nisbətlərini müqayisə et.',
              'log_t2' => 'İngilis əlifbasında Z-dən sonra yenidən A gəlir.',
              'log_t3' => n.isEven
                  ? 'Yaşları İlkinin yaşına görə ifadə et.'
                  : 'Nicatın özünü də say.',
              'eng_t1' => 'Cümlədəki zaman göstəricisini tap.',
              'eng_t2' =>
                'Sözün sinonimini axtar. Nitq hissəsini də nəzərə al.',
              _ =>
                'Boşluğun şərt cümləsində, yoxsa təyin budaq cümləsində olduğunu müəyyən et.'
            },
            correctOptionId: open
                ? correct
                : options.firstWhere((o) => o.text == correct).id,
            options: options,
            explanation: why));
  }

  static ExamItem _number(
          String topic, int n, String prompt, int value, String why,
          {bool open = false}) =>
      _item(
          topic,
          n,
          prompt,
          '$value',
          why,
          [
            for (final d in [value < 3 ? 2 : -2, 1, -1, 3]) '${value + d}'
          ],
          open: open);

  static ExamItem _logic(int n, {bool open = false}) {
    final a = 2 + n ~/ 6;
    final b = 2 + n % 5;
    final (terms, rule) = switch (n % 6) {
      0 => (
          [for (int i = 0; i <= 5; i++) a + i * b],
          'Hər dəfə $b əlavə edilir.'
        ),
      1 => (
          [for (int i = 0; i <= 5; i++) a * (1 << i)],
          'Hər ədəd özündən əvvəlkinin iki qatıdır.'
        ),
      2 => (
          [for (int i = 0; i <= 5; i++) a + i * i],
          'Fərqlər 1, 3, 5, 7 və 9-dur.'
        ),
      3 => (
          [a, a + b, a + 1, a + b + 1, a + 2, a + b + 2],
          'Tək və cüt yerlərdəki ədədlər ayrı-ayrılıqda 1 artır.'
        ),
      4 => (
          [a, a + b, 2 * a + b, 3 * a + 2 * b, 5 * a + 3 * b, 8 * a + 5 * b],
          'Hər yeni hədd əvvəlki iki həddin cəmidir.'
        ),
      _ => (
          [for (int i = 0; i <= 5; i++) a + i * (i + 1)],
          'Ardıcıl olaraq 2, 4, 6, 8 və 10 əlavə edilir.'
        ),
    };
    return _number(
        'log_t1',
        n,
        'Ardıcıllığı tamamla.\n${terms.take(5).join(', ')}, ?',
        terms.last,
        '$rule Növbəti hədd ${terms.last}-dir.',
        open: open);
  }

  static ExamItem _bases(int n, {bool open = false}) {
    final value = 37 + (n * 17) % 211;
    final from = [2, 10, 8, 16, 2, 10][n % 6];
    final to = [10, 2, 10, 10, 8, 16][n % 6];
    String encode(int v, int base) => v.toRadixString(base).toUpperCase();
    final input = encode(value, from);
    final output = encode(value, to);
    final digits = input.split('').reversed.toList();
    final sum = [
      for (int i = digits.length - 1; i >= 0; i--)
        if (digits[i] != '0') '${int.parse(digits[i], radix: from)}×$from^$i'
    ].join(' + ');
    return _item(
        'inf_t1',
        n,
        '$from əsaslı sistemdəki $input ədədini $to əsaslı sistemə çevir.',
        output,
        from == 10
            ? '$value ədədini $to əsasına ardıcıl böl. Qalıqları sondan əvvələ oxuduqda $output alınır.'
            : '$sum = $value (onluq). ${to == 10 ? "" : "Bunu $to əsasına çevirdikdə $output alınır."}',
        [
          for (final d in [-2, 1, -1, 3]) encode(value + d, to)
        ],
        open: open);
  }

  static const _verbs = [
    ('write', 'writes', 'wrote', 'written', 'writing', 'a report'),
    ('read', 'reads', 'read', 'read', 'reading', 'a history book'),
    ('send', 'sends', 'sent', 'sent', 'sending', 'a letter'),
    ('give', 'gives', 'gave', 'given', 'giving', 'a lecture'),
    ('make', 'makes', 'made', 'made', 'making', 'a model'),
    ('take', 'takes', 'took', 'taken', 'taking', 'a photograph'),
    ('draw', 'draws', 'drew', 'drawn', 'drawing', 'a map'),
    ('build', 'builds', 'built', 'built', 'building', 'a bridge'),
    ('buy', 'buys', 'bought', 'bought', 'buying', 'a ticket'),
    ('teach', 'teaches', 'taught', 'taught', 'teaching', 'a class'),
    ('sing', 'sings', 'sang', 'sung', 'singing', 'a song'),
    ('choose', 'chooses', 'chose', 'chosen', 'choosing', 'a topic'),
    ('prepare', 'prepares', 'prepared', 'prepared', 'preparing', 'a lesson'),
    ('paint', 'paints', 'painted', 'painted', 'painting', 'a portrait'),
    ('solve', 'solves', 'solved', 'solved', 'solving', 'a puzzle'),
    ('design', 'designs', 'designed', 'designed', 'designing', 'a poster'),
    ('play', 'plays', 'played', 'played', 'playing', 'a game'),
    ('start', 'starts', 'started', 'started', 'starting', 'a project'),
    ('cook', 'cooks', 'cooked', 'cooked', 'cooking', 'a meal'),
    ('deliver', 'delivers', 'delivered', 'delivered', 'delivering', 'a parcel'),
    ('record', 'records', 'recorded', 'recorded', 'recording', 'a podcast'),
    ('edit', 'edits', 'edited', 'edited', 'editing', 'an article'),
    ('watch', 'watches', 'watched', 'watched', 'watching', 'a film'),
    ('check', 'checks', 'checked', 'checked', 'checking', 'a list'),
    ('repair', 'repairs', 'repaired', 'repaired', 'repairing', 'a bike'),
    ('clean', 'cleans', 'cleaned', 'cleaned', 'cleaning', 'a room'),
    ('print', 'prints', 'printed', 'printed', 'printing', 'a page'),
    ('visit', 'visits', 'visited', 'visited', 'visiting', 'a museum'),
  ];

  static ExamItem _english(int n, {bool open = false}) {
    final (base, present, past, part, continuous, obj) =
        _verbs[n % _verbs.length];
    final name = ['Anna', 'David', 'Emma', 'Tom', 'Sara'][n % 5];
    final forms = [present, past, 'is $continuous', 'has $part', 'had $part'];
    final i = (n + n ~/ _verbs.length) % 5;
    final (prompt, why) = [
      (
        '$name ___ $obj every week.',
        'Daimi hərəkət üçün Present Simple işlənir.'
      ),
      (
        '$name ___ $obj yesterday.',
        '“Yesterday” bitmiş zamana işarə edir. Past Simple seçilir.'
      ),
      (
        'Look! $name ___ $obj right now.',
        'Hazırda davam edən hərəkət Present Continuous tələb edir.'
      ),
      (
        '$name ___ $obj so far this week.',
        '“So far” indiyə qədərki nəticəni bildirir. Present Perfect işlənir.'
      ),
      (
        'By the time we arrived yesterday, $name ___ $obj already.',
        'Keçmişdə başqa hadisədən əvvəl tamamlanmış iş üçün Past Perfect işlənir.'
      ),
    ][i];
    return _item('eng_t1', n, '$prompt\n($base)', forms[i],
        '$why Düzgün forma “${forms[i]}”dir.', [...forms]..removeAt(i),
        open: open);
  }

  static ExamItem _focus(String topic, int n, {bool open = false}) =>
      switch (topic) {
        'log_t1' => _logic(n, open: open),
        'inf_t1' => _bases(n, open: open),
        'eng_t1' => _english(n, open: open),
        _ => throw ArgumentError.value(topic)
      };

  static final drills = {
    for (final entry in lessons.entries)
      for (final (i, name) in entry.value.indexed)
        '${entry.key}/lesson/$i': SeedQuiz(
            id: '${entry.key}/lesson/$i',
            topicId: entry.key,
            title: name,
            estimatedMinutes: 3,
            questions: [
              for (int j = 0; j < 5; j++) item(entry.key, i * 5 + j).question
            ]),
  };

  static ExamItem item(String t, int n) {
    if (t.endsWith('_t1')) return _focus(t, n);
    final a = n + 5, b = 2 + n % 5;
    switch (t) {
      case 'inf_t2':
        final times = 2 + n % 4;
        if (n.isEven) {
          return _number(
              t,
              n,
              'x ← $a\n$times dəfə təkrarla\n    x ← x + $b\nSonda x neçədir?',
              a + times * b,
              'Hər addımda $b əlavə olunur. $a + $times × $b = ${a + times * b}.');
        }
        return _number(
            t,
            n,
            'x ← $a, y ← $b\nx ← x + y\ny ← 2 × x − y\nSonda y neçədir?',
            2 * a + b,
            'Yeni x = ${a + b}. Deməli y = 2 × ${a + b} − $b.');
      case 'inf_t3':
        if (n % 3 == 0) {
          return _number(
              t,
              n,
              'Cədvəldə $a sətir var. Hər sətir $b bayt tutursa, əlavə məlumatlar nəzərə alınmadan neçə bayt yaddaş lazımdır?',
              a * b,
              'Sətirlərin sayı bir sətrin ölçüsünə vurulur. $a × $b = ${a * b}.');
        }
        if (n % 3 == 1) {
          return _number(
              t,
              n,
              '1 saniyədə $a Mbit ötürən kanal $b saniyədə neçə Mbit ötürər?',
              a * b,
              'Ötürülən həcm sürətlə vaxtın hasilidir. $a × $b = ${a * b}.');
        }
        return _number(
            t,
            n,
            'IPv4 ünvanındakı $a onluq oktetinin ikilik yazılışında neçə vahid var?',
            a.toRadixString(2).split('1').length - 1,
            'Oktetin ikilik yazılışı ${a.toRadixString(2).padLeft(8, "0")}.');
      case 'log_t2':
        final w = [
          'CAT',
          'MAP',
          'RAY',
          'FOX',
          'TOP',
          'RUN',
          'BUS',
          'KEY',
          'DAY',
          'ICE',
          'CAR',
          'SUN'
        ][n % 12];
        String shift(int d) => String.fromCharCodes(
            w.codeUnits.map((c) => 65 + (c - 65 + d) % 26));
        final d = n ~/ 12 + 1;
        return _item(
            t,
            n,
            'İngilis əlifbasında hər hərfi $d addım irəli çək. Z-dən sonra A gəlir. $w → ?',
            shift(d),
            'Hər hərfin sıra nömrəsinə $d əlavə edirik. $w → ${shift(d)}.', [
          for (final k in [-2, -1, 1, 2]) shift(d + k)
        ]);
      case 'log_t3':
        if (n.isEven) {
          return _number(
              t,
              n,
              'Aysel İlkindən $a yaş böyükdür. İlkin Lalədən $b yaş kiçikdir. Aysel Lalədən neçə yaş böyükdür?',
              a - b,
              'İlkinlə yaş fərqlərini çıxırıq. $a − $b = ${a - b}.');
        }
        return _number(
            t,
            n,
            '$a nəfərlik sırada Nicatın qarşısında $b nəfər var. O, sondan neçəncidir?',
            a - b,
            'Nicatı da sayırıq. $a − $b = ${a - b}.');
      case 'eng_t2':
        final row = _words[n % _words.length];
        final inverted = n >= _words.length;
        final word = inverted ? row.$2 : row.$1;
        final answer = inverted ? row.$1 : row.$2;
        return _item(t, n, 'Choose the closest meaning of “$word”.', answer,
            '“$word” və “$answer” yaxınmənalı sözlərdir.', [
          for (int j = 1; j <= 4; j++)
            inverted
                ? _words[(n + j) % _words.length].$1
                : _words[(n + j) % _words.length].$2
        ]);
      case 'eng_t3':
        final (_, _, _, part, verb, obj) = _verbs[n % _verbs.length];
        if (n < 28 && n.isEven || n >= 28 && n.isOdd) {
          return _item(
              t,
              n,
              'If I had more time, I ___ be $verb $obj now.',
              'would',
              'İkinci növ şərt cümləsində would + be + felin -ing forması işlənir.',
              ['will', 'am', 'did', 'have']);
        }
        return _item(
            t,
            n,
            'The student ___ had $part $obj was absent.',
            'who',
            'İnsanı bildirən mübtəda üçün who seçilir.',
            ['which', 'whom', 'whose', 'where']);
      default:
        throw ArgumentError.value(t);
    }
  }

  static const _words = [
    ('rapid', 'fast'),
    ('large', 'big'),
    ('tiny', 'small'),
    ('difficult', 'hard'),
    ('silent', 'quiet'),
    ('wealthy', 'rich'),
    ('ill', 'sick'),
    ('clever', 'smart'),
    ('ancient', 'very old'),
    ('brave', 'courageous'),
    ('calm', 'peaceful'),
    ('correct', 'right'),
    ('begin', 'start'),
    ('finish', 'end'),
    ('buy', 'purchase'),
    ('choose', 'select'),
    ('help', 'assist'),
    ('reply', 'answer'),
    ('fix', 'repair'),
    ('allow', 'permit'),
    ('obtain', 'get'),
    ('require', 'need'),
    ('postpone', 'delay'),
    ('leave', 'depart'),
    ('create', 'make'),
    ('build', 'construct'),
    ('look for', 'seek'),
    ('keep', 'retain')
  ];
}
