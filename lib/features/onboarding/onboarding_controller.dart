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

class OnboardingController extends ChangeNotifier {
  OnboardingController({List<ExamTrack>? tracks})
      : _tracks = tracks ?? MockSeedData.tracks {
    if (_tracks.length == 1) {
      _selectedTrack = _tracks.single;
    }
  }

  static const draftKey = 'onboarding_draft_v1';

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

  final List<ExamTrack> _tracks;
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
      _selectedOptionId == currentQuestion!.correctOptionId;

  int get correctCount => _answers.where((a) => a.isCorrect).length;

  int get totalCount => _questions.length;

  int get scorePercent =>
      totalCount == 0 ? 0 : ((correctCount / totalCount) * 100).round();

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
        OnboardingStage.diagnosticQuiz =>
          0.5 + (_questionIndex + (_isChecked ? 1 : 0)) * 0.38 / totalCount,
        OnboardingStage.hookResult => 0.94,
        OnboardingStage.reminderPrompt => 1,
      };

  void returnToTracks() {
    _stage = OnboardingStage.chooseTrack;
    notifyListeners();
  }

  void selectTrack(ExamTrack track) {
    if (_selectedTrack?.id == track.id) return;
    _selectedTrack = track;
    notifyListeners();
  }

  void continueFromTrack() {
    if (_selectedTrack == null) return;
    _stage = OnboardingStage.chooseLevel;
    notifyListeners();
  }

  void selectLevel(ExperienceLevel level) {
    if (_selectedLevel == level) return;
    _selectedLevel = level;
    _selectedDailyGoal = suggestedDailyGoal;
    notifyListeners();
  }

  void continueFromLevel() {
    if (_selectedLevel == null) return;
    _stage = OnboardingStage.chooseDailyGoal;
    notifyListeners();
  }

  void selectDailyGoal(int goal) {
    if (_selectedDailyGoal == goal) return;
    _selectedDailyGoal = goal;
    notifyListeners();
  }

  void startDiagnostic() {
    final track = _selectedTrack;
    if (track == null) return;
    _questions = MockSeedData.diagnosticQuestionsByTrack[track.id] ?? const [];
    _questionIndex = 0;
    _selectedOptionId = null;
    _isChecked = false;
    _currentStreakCombo = 0;
    _answers.clear();
    _diagnosticStartedAt = DateTime.now();
    _diagnosticElapsed = Duration.zero;
    _stage = _questions.isEmpty
        ? OnboardingStage.hookResult
        : OnboardingStage.diagnosticQuiz;
    notifyListeners();
  }

  void selectOption(String optionId) {
    if (_isChecked) return;
    if (_selectedOptionId == optionId) return;
    _selectedOptionId = optionId;
    notifyListeners();
  }

  void checkAnswer() {
    final question = currentQuestion;
    final selected = _selectedOptionId;
    if (_isChecked || question == null || selected == null) return;

    final answered = AnsweredQuestion(
      question: question,
      selectedOptionId: selected,
    );
    _answers.add(answered);
    _isChecked = true;
    _currentStreakCombo = answered.isCorrect ? _currentStreakCombo + 1 : 0;
    AppHaptics.answer(answered.isCorrect, _currentStreakCombo);
    Sfx.answer(answered.isCorrect, _currentStreakCombo);
    notifyListeners();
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
    notifyListeners();
  }

  void _advanceToNextQuestion() {
    _questionIndex += 1;
    _selectedOptionId = null;
    _isChecked = false;
    notifyListeners();
  }

  void continueFromResult() {
    _stage = OnboardingStage.reminderPrompt;
    notifyListeners();
  }

  void setReminders(bool enabled) {
    _remindersEnabled = enabled;
    notifyListeners();
  }

  void setReminderTime(int hour, int minute) {
    _reminderHour = hour.clamp(0, 23);
    _reminderMinute = minute.clamp(0, 59);
    notifyListeners();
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
        _stage = _questions.isEmpty
            ? OnboardingStage.chooseDailyGoal
            : OnboardingStage.diagnosticQuiz;
      case OnboardingStage.diagnosticQuiz:
        _stage = OnboardingStage.chooseDailyGoal;
        _questionIndex = 0;
        _selectedOptionId = null;
        _isChecked = false;
        _currentStreakCombo = 0;
        _answers.clear();
      case OnboardingStage.reminderPrompt:
        _stage = OnboardingStage.hookResult;
    }
    notifyListeners();
    return true;
  }
}
