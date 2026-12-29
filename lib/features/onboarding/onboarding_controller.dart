import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/mock/mock_seed_data.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';

enum OnboardingStage {
  chooseTrack,
  chooseLevel,
  chooseDailyGoal,
  diagnosticQuiz,
  hookResult,
  reminderPrompt,
}

typedef OnboardingTracksLoader = Future<List<ExamTrack>> Function();
typedef OnboardingDiagnosticLoader = Future<List<Question>> Function(
  String trackId,
);
typedef OnboardingDiagnosticChecker = Future<PublicDiagnosticResult> Function(
  String trackId,
  List<({String questionId, String selectedLabel})> answers,
);
typedef OnboardingDiagnosticCompleted = Future<void> Function(
  String trackId,
  List<({String questionId, String selectedLabel})> answers,
);

class OnboardingController extends ChangeNotifier {
  OnboardingController({List<ExamTrack>? tracks})
      : _tracks = tracks ?? MockSeedData.tracks {
    if (_tracks.length == 1) {
      _selectedTrack = _tracks.single;
    }
  }

  static const draftKey = 'onboarding_draft_v1';

  OnboardingTracksLoader? _tracksLoader;
  OnboardingDiagnosticLoader? _diagnosticLoader;
  OnboardingDiagnosticChecker? _diagnosticChecker;
  OnboardingDiagnosticCompleted? _onDiagnosticCompleted;
  VoidCallback? _onDiagnosticSkipped;
  bool _usesRemoteApi = false;
  bool _disposed = false;

  void configureRemoteApi({
    required OnboardingTracksLoader tracksLoader,
    required OnboardingDiagnosticLoader diagnosticLoader,
    required OnboardingDiagnosticChecker diagnosticChecker,
    OnboardingDiagnosticCompleted? onDiagnosticCompleted,
    VoidCallback? onDiagnosticSkipped,
  }) {
    _tracksLoader = tracksLoader;
    _diagnosticLoader = diagnosticLoader;
    _diagnosticChecker = diagnosticChecker;
    _onDiagnosticCompleted = onDiagnosticCompleted;
    _onDiagnosticSkipped = onDiagnosticSkipped;
    _usesRemoteApi = true;
    _tracks = const [];
    _selectedTrack = null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void attachDraft(KeyValueStore store) {
    final draft = store.read<Map>(draftKey);
    if (draft != null) _restore(draft);
    addListener(() {
      store.write(draftKey, {
        'stage': _stage.name,
        'track': _selectedTrack?.id,
        'level': _selectedLevel?.name,
        'goal': _selectedDailyGoal,
        'reminders': _remindersEnabled,
        'reminderHour': _reminderHour,
        'reminderMinute': _reminderMinute,
        'index': _questionIndex,
        'selected': _selectedOptionId,
        'answers': [
          for (final a in _answers) [a.question.id, a.selectedOptionId]
        ],
      });
    });
  }

  void _restore(Map draft) {
    final stage = OnboardingStage.values
        .where((v) => v.name == draft['stage'])
        .firstOrNull;
    final track = _tracks.where((v) => v.id == draft['track']).firstOrNull;
    if (stage == null || track == null) return;
    _selectedTrack = track;
    _selectedLevel = ExperienceLevel.values
        .where((v) => v.name == draft['level'])
        .firstOrNull;
    if (_selectedLevel == null &&
        stage.index > OnboardingStage.chooseLevel.index) {
      return;
    }
    if (const [10, 20, 30].contains(draft['goal'])) {
      _selectedDailyGoal = draft['goal'] as int;
    }
    _remindersEnabled = draft['reminders'] == true;
    final savedHour = draft['reminderHour'];
    final savedMinute = draft['reminderMinute'];
    if (savedHour is int &&
        savedHour >= 0 &&
        savedHour < 24 &&
        savedMinute is int &&
        savedMinute >= 0 &&
        savedMinute < 60) {
      _reminderHour = savedHour;
      _reminderMinute = savedMinute;
    }
    if (stage.index >= OnboardingStage.diagnosticQuiz.index) {
      final questions = MockSeedData.diagnosticQuestionsByTrack[track.id] ??
          const <Question>[];
      final index = draft['index'];
      final answers = draft['answers'];
      if (answers is! List ||
          index is! int ||
          index < 0 ||
          index >= questions.length ||
          answers.length < index ||
          answers.length > index + 1 ||
          (stage != OnboardingStage.diagnosticQuiz &&
              answers.length != questions.length)) {
        return;
      }
      final restored = <AnsweredQuestion>[];
      for (var i = 0; i < answers.length; i++) {
        final pair = answers[i];
        final q = questions[i];
        if (pair is! List ||
            pair.length != 2 ||
            pair.first != q.id ||
            !q.options.any((o) => o.id == pair.last)) {
          return;
        }
        restored.add(AnsweredQuestion(
            question: q, selectedOptionId: pair.last as String));
      }
      _questions = questions;
      _questionIndex = index;
      _answers.addAll(restored);
      _isChecked = restored.length > index;
      _selectedOptionId = _isChecked
          ? restored.last.selectedOptionId
          : questions[index]
              .options
              .where((o) => o.id == draft['selected'])
              .firstOrNull
              ?.id;
      _currentStreakCombo =
          restored.reversed.takeWhile((a) => a.isCorrect).length;
      if (stage == OnboardingStage.diagnosticQuiz) {
        _diagnosticStartedAt = DateTime.now();
      }
    }
    _stage = stage;
  }

  List<ExamTrack> _tracks;
  final List<AnsweredQuestion> _answers = [];

  OnboardingStage _stage = OnboardingStage.chooseTrack;
  ExamTrack? _selectedTrack;
  ExperienceLevel? _selectedLevel;
  int _selectedDailyGoal = 20;
  List<Question> _questions = const [];
  int _questionIndex = 0;
  String? _selectedOptionId;
  bool _isChecked = false;
  int _currentStreakCombo = 0;
  bool _remindersEnabled = false;
  int _reminderHour = 20;
  int _reminderMinute = 0;
  DateTime? _diagnosticStartedAt;
  Duration _diagnosticElapsed = Duration.zero;
  bool _isLoadingTracks = false;
  String? _tracksError;
  bool _isLoadingDiagnostic = false;
  bool _isCheckingDiagnostic = false;
  String? _diagnosticError;
  int? _serverScorePercent;
  int? _serverCorrectCount;

  bool get usesRemoteApi => _usesRemoteApi;
  List<ExamTrack> get tracks => _tracks;
  OnboardingStage get stage => _stage;
  ExamTrack? get selectedTrack => _selectedTrack;
  ExperienceLevel? get selectedLevel => _selectedLevel;
  int get selectedDailyGoal => _selectedDailyGoal;
  List<Question> get questions => _questions;
  int get questionIndex => _questionIndex;
  String? get selectedOptionId => _selectedOptionId;
  bool get isChecked => _isChecked;
  int get currentStreakCombo => _currentStreakCombo;
  bool get remindersEnabled => _remindersEnabled;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;
  bool get isLoadingTracks => _isLoadingTracks;
  String? get tracksError => _tracksError;
  bool get isLoadingDiagnostic => _isLoadingDiagnostic;
  bool get isCheckingDiagnostic => _isCheckingDiagnostic;
  String? get diagnosticError => _diagnosticError;
  String get reminderTimeLabel =>
      '${_reminderHour.toString().padLeft(2, '0')}:${_reminderMinute.toString().padLeft(2, '0')}';
  Duration get diagnosticElapsed => _diagnosticElapsed;
  List<AnsweredQuestion> get answers => List.unmodifiable(_answers);

  Question? get currentQuestion =>
      _questionIndex < _questions.length ? _questions[_questionIndex] : null;

  bool get isLastQuestion =>
      _questions.isNotEmpty && _questionIndex == _questions.length - 1;

  bool get isCurrentCorrect =>
      _isChecked &&
      currentQuestion != null &&
      currentQuestion!.hasImmediateAnswer &&
      _selectedOptionId == currentQuestion!.correctOptionId;

  int get correctCount =>
      _serverCorrectCount ?? _answers.where((a) => a.isCorrect).length;

  int get totalCount => _questions.length;

  int get scorePercent =>
      _serverScorePercent ??
      (totalCount == 0 ? 0 : ((correctCount / totalCount) * 100).round());

  int get earnedStars => QuizAttemptResult.starsForScore(scorePercent);

  /// 30 XP base welcome gift + 10 XP for each correct placement answer.
  int get earnedXp => totalCount == 0 ? 0 : 30 + (correctCount * 10);

  int get suggestedDailyGoal => switch (_selectedLevel) {
        ExperienceLevel.beginner => 10,
        ExperienceLevel.advanced => 30,
        _ => 20,
      };

  double get flowProgress => switch (_stage) {
        OnboardingStage.chooseTrack => 0.12,
        OnboardingStage.chooseLevel => 0.25,
        OnboardingStage.chooseDailyGoal => 0.38,
        OnboardingStage.diagnosticQuiz => totalCount == 0
            ? 0.5
            : 0.5 + (_questionIndex + (_isChecked ? 1 : 0)) * 0.38 / totalCount,
        OnboardingStage.hookResult => 0.94,
        OnboardingStage.reminderPrompt => 1,
      };

  Future<void> loadTracks() async {
    final loader = _tracksLoader;
    if (loader == null || _isLoadingTracks) return;
    _isLoadingTracks = true;
    _tracksError = null;
    _notify();
    try {
      final fetched = await loader();
      if (_disposed) return;
      _tracks = fetched;
      if (_selectedTrack != null) {
        _selectedTrack =
            fetched.where((t) => t.id == _selectedTrack!.id).firstOrNull;
      }
      if (_selectedTrack == null && fetched.length == 1) {
        _selectedTrack = fetched.single;
      }
      if (fetched.isEmpty) {
        _tracksError = 'Hazırda aktiv istiqamət tapılmadı.';
      }
    } on ApiException catch (e) {
      if (_disposed) return;
      _tracksError = e.message;
    } catch (_) {
      if (_disposed) return;
      _tracksError = 'İstiqamətlər yüklənmədi. İnternet bağlantısını yoxla.';
    } finally {
      _isLoadingTracks = false;
      _notify();
    }
  }

  void returnToTracks() {
    _diagnosticError = null;
    _stage = OnboardingStage.chooseTrack;
    _notify();
  }

  void selectTrack(ExamTrack track) {
    if (_selectedTrack?.id == track.id) return;
    _selectedTrack = track;
    _diagnosticError = null;
    _notify();
  }

  void continueFromTrack() {
    if (_selectedTrack == null) return;
    _stage = OnboardingStage.chooseLevel;
    _notify();
  }

  void selectLevel(ExperienceLevel level) {
    if (_selectedLevel == level) return;
    _selectedLevel = level;
    _selectedDailyGoal = suggestedDailyGoal;
    _notify();
  }

  void continueFromLevel() {
    if (_selectedLevel == null) return;
    _stage = OnboardingStage.chooseDailyGoal;
    _notify();
  }

  void selectDailyGoal(int goal) {
    if (_selectedDailyGoal == goal) return;
    _selectedDailyGoal = goal;
    _notify();
  }

  void skipDiagnostic() {
    _diagnosticError = null;
    _questions = const [];
    _answers.clear();
    _serverScorePercent = null;
    _serverCorrectCount = null;
    _onDiagnosticSkipped?.call();
    _stage = OnboardingStage.reminderPrompt;
    _notify();
  }

  Future<void> startDiagnostic() async {
    final track = _selectedTrack;
    if (track == null || _isLoadingDiagnostic) return;
    final loader = _diagnosticLoader;
    if (loader == null) {
      _beginDiagnostic(
        MockSeedData.diagnosticQuestionsByTrack[track.id] ?? const [],
      );
      return;
    }
    _isLoadingDiagnostic = true;
    _diagnosticError = null;
    _notify();
    try {
      final fetched = await loader(track.id);
      if (_disposed) return;
      _isLoadingDiagnostic = false;
      if (fetched.isEmpty) {
        _diagnosticError = 'Bu istiqamət üçün diaqnostika sualları hazır deyil.';
        _notify();
        return;
      }
      _beginDiagnostic(fetched);
    } on ApiException catch (e) {
      if (_disposed) return;
      _isLoadingDiagnostic = false;
      _diagnosticError = e.message;
      _notify();
    } catch (_) {
      if (_disposed) return;
      _isLoadingDiagnostic = false;
      _diagnosticError = 'Suallar yüklənmədi. İnternet bağlantısını yoxla.';
      _notify();
    }
  }

  void _beginDiagnostic(List<Question> questions) {
    _questions = questions;
    _questionIndex = 0;
    _selectedOptionId = null;
    _isChecked = false;
    _currentStreakCombo = 0;
    _answers.clear();
    _serverScorePercent = null;
    _serverCorrectCount = null;
    _diagnosticError = null;
    _diagnosticStartedAt = DateTime.now();
    _diagnosticElapsed = Duration.zero;
    _stage = _questions.isEmpty
        ? OnboardingStage.hookResult
        : OnboardingStage.diagnosticQuiz;
    _notify();
  }

  void selectOption(String optionId) {
    if (_isChecked || _isCheckingDiagnostic) return;
    if (_selectedOptionId == optionId) return;
    _selectedOptionId = optionId;
    _diagnosticError = null;
    _notify();
  }

  void checkAnswer() {
    final question = currentQuestion;
    final selected = _selectedOptionId;
    if (_isChecked ||
        _isCheckingDiagnostic ||
        question == null ||
        selected == null) {
      return;
    }

    if (!question.hasImmediateAnswer) {
      final entry =
          AnsweredQuestion(question: question, selectedOptionId: selected);
      if (_answers.length > _questionIndex) {
        _answers[_questionIndex] = entry;
      } else {
        _answers.add(entry);
      }
      _diagnosticError = null;
      if (!isLastQuestion) {
        Sfx.quizNext.play();
        _advanceToNextQuestion();
      } else {
        _finishRemoteDiagnostic();
      }
      return;
    }

    final answered = AnsweredQuestion(
      question: question,
      selectedOptionId: selected,
    );
    _answers.add(answered);
    _isChecked = true;
    _currentStreakCombo = answered.isCorrect ? _currentStreakCombo + 1 : 0;
    AppHaptics.answer(answered.isCorrect, _currentStreakCombo);
    Sfx.answer(answered.isCorrect, _currentStreakCombo);
    _notify();
  }

  Future<void> retryFinishRemoteDiagnostic() => _finishRemoteDiagnostic();

  Future<void> _finishRemoteDiagnostic() async {
    final track = _selectedTrack;
    final checker = _diagnosticChecker;
    if (track == null || checker == null || _isCheckingDiagnostic) return;
    _isCheckingDiagnostic = true;
    _diagnosticError = null;
    _notify();
    final payload = [
      for (final a in _answers)
        (questionId: a.question.id, selectedLabel: a.selectedOptionId),
    ];
    try {
      final result = await checker(track.id, payload);
      if (_disposed) return;
      final byId = {for (final item in result.results) item.questionId: item};
      final hydrated = <AnsweredQuestion>[];
      final hydratedQuestions = <Question>[];
      for (final a in _answers) {
        final graded = byId[a.question.id];
        final updatedQ = graded == null
            ? a.question
            : Question(
                id: a.question.id,
                prompt: a.question.prompt,
                options: a.question.options,
                correctOptionId: graded.correctLabel,
                explanation: graded.explanation,
                hint: a.question.hint,
                imageUrl: a.question.imageUrl,
                explanationVisible: graded.explanation.isNotEmpty,
              );
        hydratedQuestions.add(updatedQ);
        hydrated.add(
          AnsweredQuestion(
            question: updatedQ,
            selectedOptionId: a.selectedOptionId,
          ),
        );
      }
      _questions = hydratedQuestions;
      _answers
        ..clear()
        ..addAll(hydrated);
      _serverScorePercent = result.scorePercent;
      _serverCorrectCount = result.correctCount;
      final startedAt = _diagnosticStartedAt;
      _diagnosticElapsed = startedAt == null
          ? Duration.zero
          : DateTime.now().difference(startedAt);
      await _onDiagnosticCompleted?.call(track.id, payload);
      if (_disposed) return;
      _isCheckingDiagnostic = false;
      _stage = OnboardingStage.hookResult;
      _notify();
    } on ApiException catch (e) {
      if (_disposed) return;
      _isCheckingDiagnostic = false;
      _diagnosticError = e.message;
      _notify();
    } catch (_) {
      if (_disposed) return;
      _isCheckingDiagnostic = false;
      _diagnosticError = 'Nəticə yoxlanılmadı. Yenidən cəhd et.';
      _notify();
    }
  }

  void nextFromQuestion() {
    if (!_isChecked) return;
    if (!isLastQuestion) {
      Sfx.quizNext.play();
      _advanceToNextQuestion();
      return;
    }

    final startedAt = _diagnosticStartedAt;
    _diagnosticElapsed =
        startedAt == null ? Duration.zero : DateTime.now().difference(startedAt);
    _stage = OnboardingStage.hookResult;
    _notify();
  }

  void _advanceToNextQuestion() {
    _questionIndex += 1;
    _selectedOptionId = null;
    _isChecked = false;
    _notify();
  }

  void continueFromResult() {
    _stage = OnboardingStage.reminderPrompt;
    _notify();
  }

  void setReminders(bool enabled) {
    _remindersEnabled = enabled;
    _notify();
  }

  void setReminderTime(int hour, int minute) {
    _reminderHour = hour.clamp(0, 23);
    _reminderMinute = minute.clamp(0, 59);
    _notify();
  }

  /// Steps back one stage; returns `false` at the first stage so caller pops.
  bool goBack() {
    switch (_stage) {
      case OnboardingStage.chooseTrack:
        return false;
      case OnboardingStage.chooseLevel:
        _stage = OnboardingStage.chooseTrack;
      case OnboardingStage.chooseDailyGoal:
        _stage = OnboardingStage.chooseLevel;
      case OnboardingStage.hookResult:
        _stage = _questions.isEmpty || _usesRemoteApi
            ? OnboardingStage.chooseDailyGoal
            : OnboardingStage.diagnosticQuiz;
      case OnboardingStage.diagnosticQuiz:
        _stage = OnboardingStage.chooseDailyGoal;
        _questionIndex = 0;
        _selectedOptionId = null;
        _isChecked = false;
        _isCheckingDiagnostic = false;
        _diagnosticError = null;
        _currentStreakCombo = 0;
        _answers.clear();
      case OnboardingStage.reminderPrompt:
        _stage = _answers.isEmpty
            ? OnboardingStage.chooseDailyGoal
            : OnboardingStage.hookResult;
    }
    _notify();
    return true;
  }
}
