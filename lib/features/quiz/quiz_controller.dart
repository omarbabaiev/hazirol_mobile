import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/quiz_repository.dart';

class QuizController extends ChangeNotifier {
  QuizController({
    required this.quizId,
    required this.topicId,
    required this.subjectId,
    required this.quizTitle,
    required QuizRepository quizRepository,
    required ProgressRepository progressRepository,
  })  : _quizRepository = quizRepository,
        _progressRepository = progressRepository;

  final String quizId;
  final String topicId;
  final String subjectId;
  final String quizTitle;
  final QuizRepository _quizRepository;
  final ProgressRepository _progressRepository;

  final Stopwatch _stopwatch = Stopwatch();
  final List<AnsweredQuestion> _answers = [];
  final Map<String, String> _selectedByQuestion = {};

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isChecked = false;
  bool _isCompleted = false;
  bool _isServerGraded = false;
  bool _disposed = false;
  String? _attemptId;
  DateTime? _expiresAt;
  int? _remainingSeconds;
  Timer? _deadlineTimer;
  String? _errorMessage;
  int _currentIndex = 0;
  String? _selectedOptionId;
  List<Question> _questions = const [];
  QuizAttemptResult? _result;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isChecked => _isChecked;
  bool get isCompleted => _isCompleted;
  bool get isServerGraded => _isServerGraded;
  bool get isTimeExpired =>
      _isServerGraded && _expiresAt != null && (_remainingSeconds ?? 1) <= 0;
  int? get remainingSeconds => _remainingSeconds;
  String? get errorMessage => _errorMessage;
  ApiException? _loadError;
  ApiException? get loadError => _loadError;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  int get currentIndex => _currentIndex;
  String? get selectedOptionId => _selectedOptionId;
  List<Question> get questions => _questions;
  int get currentRun => _answers.reversed.takeWhile((a) => a.isCorrect).length;
  List<AnsweredQuestion> get answers => List.unmodifiable(_answers);
  QuizAttemptResult? get result => _result;

  bool get hasProgress => _answers.isNotEmpty || _selectedByQuestion.isNotEmpty;

  Question? get currentQuestion =>
      _currentIndex < _questions.length ? _questions[_currentIndex] : null;

  bool get isLastQuestion =>
      _questions.isNotEmpty && _currentIndex == _questions.length - 1;

  bool get isCurrentCorrect =>
      _isChecked &&
      currentQuestion != null &&
      _selectedOptionId == currentQuestion!.correctOptionId;

  // Server sessions reveal correctness only on the graded result screen.
  bool get hasPerfectFinish =>
      !isServerGraded &&
      isLastQuestion &&
      isChecked &&
      currentRun == _questions.length;

  double get progress {
    if (_questions.isEmpty) return 0;
    final completedSteps = _currentIndex +
        (_isChecked || _isServerGraded && _selectedOptionId != null ? 1 : 0);
    return (completedSteps / _questions.length).clamp(0.0, 1.0);
  }

  Future<void> load() async {
    _deadlineTimer?.cancel();
    _loadError = null;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final session = await _quizRepository.startSession(quizId);
      _attemptId = session.attemptId;
      _isServerGraded = session.isServerGraded;
      _expiresAt = session.expiresAt;
      _questions = session.questions;
      _currentIndex = _questions.isEmpty
          ? 0
          : session.initialQuestionIndex.clamp(0, _questions.length - 1);

      _selectedByQuestion
        ..clear()
        ..addAll(session.initialAnswers);
      _answers.clear();
      for (final q in _questions) {
        final pre = _selectedByQuestion[q.id];
        if (pre != null) {
          _answers.add(AnsweredQuestion(question: q, selectedOptionId: pre));
        }
      }

      _selectedOptionId = currentQuestion != null
          ? _selectedByQuestion[currentQuestion!.id]
          : null;
      _isChecked = false;
      _isCompleted = false;
      _result = null;
      _errorMessage = null;

      if (_questions.isNotEmpty) {
        _stopwatch
          ..reset()
          ..start();
        _startDeadlineTimer();
      }
    } on ApiException catch (e) {
      _questions = const [];
      _loadError = e;
      _errorMessage = e.message;
    } catch (_) {
      _questions = const [];
      _errorMessage = 'Test sualları yüklənmədi. İnternet bağlantısını yoxla.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Re-evaluates server exam deadline immediately (e.g. after app resume).
  void syncTimer() {
    if (_disposed || _isCompleted || _expiresAt == null) return;
    _startDeadlineTimer();
  }

  void _startDeadlineTimer() {
    _deadlineTimer?.cancel();
    final expiresAt = _expiresAt;
    if (expiresAt == null) {
      _remainingSeconds = null;
      return;
    }

    void tick() {
      if (_disposed) {
        _deadlineTimer?.cancel();
        return;
      }
      final diffMs = expiresAt.difference(DateTime.now()).inMilliseconds;
      final secs = diffMs <= 0 ? 0 : (diffMs + 999) ~/ 1000;
      if (_remainingSeconds != secs) {
        _remainingSeconds = secs;
        _safeNotify();
      }
      if (secs == 0) {
        _deadlineTimer?.cancel();
        if (!_isCompleted && !_isSubmitting && _isServerGraded) {
          unawaited(_autoFinishOnExpiry());
        }
      }
    }

    tick();
    if ((_remainingSeconds ?? 0) > 0) {
      _deadlineTimer =
          Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
  }

  Future<void> _autoFinishOnExpiry() async {
    try {
      await finishServerAttempt();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _safeNotify();
    } catch (_) {
      _errorMessage = 'Vaxt bitdi, nəticə alınmadı. Yenidən yoxlayın.';
      _safeNotify();
    }
  }

  void selectOption(String optionId) {
    if (_isChecked || _isCompleted || _isSubmitting) return;
    if (_selectedOptionId == optionId) return;
    _selectedOptionId = optionId;
    _safeNotify();
  }

  void checkAnswer() {
    final question = currentQuestion;
    final selected = _selectedOptionId;
    if (_isChecked || question == null || selected == null) return;

    _selectedByQuestion[question.id] = selected;
    _answers.removeWhere((a) => a.question.id == question.id);
    _answers.add(
      AnsweredQuestion(
        question: question,
        selectedOptionId: selected,
      ),
    );
    _isChecked = true;
    final run = currentRun;
    AppHaptics.answer(_answers.last.isCorrect, run);
    Sfx.answer(_answers.last.isCorrect, run);
    _safeNotify();
  }

  Future<QuizAttemptResult?> nextQuestion() async {
    if (!_isChecked || _isSubmitting) return null;

    if (!isLastQuestion) {
      Sfx.quizNext.play();
      _currentIndex += 1;
      _selectedOptionId = null;
      _isChecked = false;
      _safeNotify();
      return null;
    }

    _isSubmitting = true;
    _safeNotify();

    try {
      _stopwatch.stop();
      final attempt = QuizAttemptResult(
        quizId: quizId,
        topicId: topicId,
        subjectId: subjectId,
        quizTitle: quizTitle,
        answers: List.unmodifiable(_answers),
        elapsed: _stopwatch.elapsed,
      );

      await _progressRepository.saveQuizResult(attempt);
      _result = attempt;
      _isCompleted = true;
      return attempt;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<QuizAttemptResult?> submitAndAdvance() async {
    if (_isSubmitting || _isCompleted) return _result;
    final question = currentQuestion;
    final selected = _selectedOptionId;
    final attemptId = _attemptId;
    if (question == null || selected == null || attemptId == null) return null;

    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await _quizRepository.submitAnswer(
        attemptId: attemptId,
        questionId: question.id,
        optionId: selected,
      );
    } on ApiException catch (e) {
      _isSubmitting = false;
      if (e.status == 410 || e.status == 409) {
        return finishServerAttempt();
      }
      _safeNotify();
      rethrow;
    } catch (_) {
      _isSubmitting = false;
      _safeNotify();
      rethrow;
    }

    _selectedByQuestion[question.id] = selected;
    _answers.removeWhere((a) => a.question.id == question.id);
    _answers.add(
      AnsweredQuestion(question: question, selectedOptionId: selected),
    );

    if (!isLastQuestion) {
      _currentIndex += 1;
      _selectedOptionId = currentQuestion != null
          ? _selectedByQuestion[currentQuestion!.id]
          : null;
      _isSubmitting = false;
      _safeNotify();
      return null;
    }

    _isSubmitting = false;
    return finishServerAttempt();
  }

  Future<QuizAttemptResult?> finishServerAttempt() async {
    final attemptId = _attemptId;
    if (attemptId == null || _isCompleted || _isSubmitting) return _result;

    _deadlineTimer?.cancel();
    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();

    try {
      _stopwatch.stop();
      final result = await _quizRepository.finishSession(
        attemptId: attemptId,
        quizId: quizId,
        topicId: topicId,
        subjectId: subjectId,
        quizTitle: quizTitle,
        questions: _questions,
        fallbackElapsed: _stopwatch.elapsed,
      );
      await _progressRepository.saveQuizResult(result);
      _result = result;
      _isCompleted = true;
      _isSubmitting = false;
      _safeNotify();
      return result;
    } catch (_) {
      _isSubmitting = false;
      _safeNotify();
      rethrow;
    }
  }

  Future<void> saveProgressOnExit() async {
    final attemptId = _attemptId;
    if (!_isServerGraded || attemptId == null || _isCompleted) return;
    try {
      await _quizRepository.savePosition(
        attemptId: attemptId,
        position: _currentIndex + 1,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _deadlineTimer?.cancel();
    super.dispose();
  }
}
