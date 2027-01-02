import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'dart:async';
import 'dart:collection';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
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
    Stopwatch? stopwatch,
    this.practiceIds = const {},
    this.isSpacedReview = false,
    this.sessionLoader,
    this.onEnergyUpdated,
    required QuizRepository quizRepository,
    required ProgressRepository progressRepository,
  })  : _stopwatch = stopwatch ?? Stopwatch(),
        _quizRepository = quizRepository,
        _progressRepository = progressRepository;

  final Set<String> practiceIds;
  final bool isSpacedReview;
  final Future<QuizSession> Function()? sessionLoader;
  final void Function(Map<String, dynamic> energy)? onEnergyUpdated;
  final String _localId = DateTime.now().microsecondsSinceEpoch.toString();
  final String quizId;
  final String topicId;
  final String subjectId;
  final String quizTitle;
  final QuizRepository _quizRepository;
  final ProgressRepository _progressRepository;

  final Stopwatch _stopwatch;
  bool _foreground = true;
  final List<AnsweredQuestion> _answers = [];
  final Queue<Question> _retryQueue = Queue<Question>();
  bool _inRetryPhase = false;
  Question? _retryQuestion;
  int _retryTotal = 0;
  int _retryTurn = 0;
  int get retryTurn => _retryTurn;
  int _retryRun = 0;
  int _progressBurstCount = 0;
  int _wrongRun = 0;
  bool _recovered = false;
  int get wrongRun => _wrongRun;
  bool get recovered => _recovered;

  bool get isInRetryPhase => _inRetryPhase;
  int get progressBurstCount => _progressBurstCount;
  int get retryRemaining =>
      _retryQueue.length + (_inRetryPhase && !_isChecked ? 1 : 0);

  final Map<String, String> _selectedByQuestion = {};

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isChecked = false;
  bool _isCompleted = false;
  bool _isServerGraded = false;
  Set<String> _locked = const {};
  bool _allAnswersLocked = false;
  bool get allAnswersLocked => _allAnswersLocked;
  bool _finishFailed = false;
  bool _disposed = false;
  String? _attemptId;
  DateTime? _expiresAt;
  int? _remainingSeconds;
  Timer? _deadlineTimer;
  String? _errorMessage;
  int _currentIndex = 0;
  String? _selectedOptionId;
  List<Question> _questions = const [];
  final Map<String, ServerAnswerResult> _serverChecks = {};
  QuizAttemptResult? _result;
  Future<void> _answerSaveChain = Future.value();
  bool _attemptClosedRemotely = false;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isChecked => _isChecked;
  bool get isCompleted => _isCompleted;
  bool get isServerGraded => _isServerGraded;
  bool get isUntimedServerLesson =>
      _isServerGraded &&
      _expiresAt == null &&
      _quizRepository is ApiQuizRepository;
  bool get finishFailed => _finishFailed;
  String? get attemptId => _attemptId;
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
  int get currentRun => _inRetryPhase
      ? _retryRun
      : _answers.reversed.takeWhile((a) => a.isCorrect).length;
  List<AnsweredQuestion> get answers => List.unmodifiable(_answers);
  QuizAttemptResult? get result => _result;

  bool get hasProgress => _answers.isNotEmpty || _selectedByQuestion.isNotEmpty;

  Question? get currentQuestion => _inRetryPhase
      ? _retryQuestion
      : _currentIndex < _questions.length
          ? _questions[_currentIndex]
          : null;

  bool get retryingBlank =>
      _inRetryPhase &&
      _answers.any((a) => a.isBlank && a.question.id == _retryQuestion?.id);

  int get _nextIndex {
    var index = _currentIndex + 1;
    while (
        index < _questions.length && _locked.contains(_questions[index].id)) {
      index++;
    }
    return index;
  }

  bool get hasPendingRetries =>
      _nextIndex >= _questions.length && _retryQueue.isNotEmpty;

  bool get isLastQuestion =>
      _questions.isNotEmpty &&
      _nextIndex >= _questions.length &&
      _retryQueue.isEmpty;

  // Retries can complete the bar but never change the first-pass score.
  bool get isPerfectFinish =>
      isLastQuestion &&
      !_inRetryPhase &&
      isCurrentCorrect &&
      currentRun == _questions.length;

  bool get isCurrentCorrect {
    if (!_isChecked || currentQuestion == null) return false;
    final check = _serverChecks[currentQuestion!.id];
    if (_isServerGraded && !_inRetryPhase && check != null) {
      return check.isCorrect;
    }
    return _selectedOptionId == currentQuestion!.correctOptionId;
  }

  double get progress {
    if (_questions.isEmpty) return 0;
    if (_inRetryPhase) {
      return 1 - retryRemaining / (_questions.length + _retryTotal);
    }
    final completedSteps = _currentIndex +
        (_isChecked ||
                (_isServerGraded &&
                    !isUntimedServerLesson &&
                    _selectedOptionId != null)
            ? 1
            : 0);
    return (completedSteps / (_questions.length + _retryQueue.length))
        .clamp(0.0, 1.0);
  }

  Future<void> load() async {
    _deadlineTimer?.cancel();
    _retryQueue.clear();
    _inRetryPhase = false;
    _retryQuestion = null;
    _retryRun = 0;
    _retryTotal = 0;
    _retryTurn = 0;
    _progressBurstCount = 0;
    _wrongRun = 0;
    _recovered = false;
    _serverChecks.clear();
    _answerSaveChain = Future.value();
    _attemptClosedRemotely = false;
    _finishFailed = false;
    _loadError = null;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final session = sessionLoader != null
          ? await sessionLoader!()
          : await _quizRepository.startSession(quizId);
      if (_disposed) return;
      _attemptId = session.attemptId;
      _isServerGraded = session.isServerGraded;
      _locked = session.lockedQuestionIds;
      _allAnswersLocked = session.allAnswersLocked;
      _expiresAt = session.expiresAt;
      _questions = [...session.questions];
      if (!session.isServerGraded) {
        if (practiceIds.isNotEmpty) {
          _questions = _questions
              .where((q) => practiceIds.contains(q.id))
              .toList()
            ..shuffle();
        } else if ((_progressRepository
                    .getQuizProgress(quizId)
                    ?.attemptsCount ??
                0) >
            0) {
          _questions = [..._questions]..shuffle();
        }
      }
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
          ..stop()
          ..reset();
        if (!_disposed && (_isServerGraded || _foreground)) _stopwatch.start();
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

  void setForeground(bool active) {
    _foreground = active;
    if (_disposed || _isServerGraded) return;
    if (!active) {
      _stopwatch.stop();
    } else if (!_isLoading &&
        !_isSubmitting &&
        !_isCompleted &&
        _questions.isNotEmpty) {
      _stopwatch.start();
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
      _errorMessage = 'Vaxt bitdi, nəticə alınmadı. Yenidən yoxla.';
      _safeNotify();
    }
  }

  void selectOption(String optionId) {
    if (_isChecked || _isCompleted || _isSubmitting) return;
    if (_selectedOptionId == optionId) return;
    _selectedOptionId = optionId;
    _safeNotify();
  }

  bool get canSkip =>
      !_isServerGraded &&
      !_inRetryPhase &&
      !_isLoading &&
      !_isChecked &&
      !_isSubmitting &&
      !_isCompleted &&
      currentQuestion != null;

  bool get skipped =>
      _isChecked &&
      !_inRetryPhase &&
      _answers.isNotEmpty &&
      _answers.last.isBlank;

  void skipQuestion() {
    if (!canSkip) return;
    _wrongRun = 0;
    _recovered = false;
    final question = currentQuestion!;
    _selectedOptionId = null;
    _answers.add(AnsweredQuestion(
        question: question, selectedOptionId: '', outcome: 'BLANK'));
    _retryQueue.addLast(question);
    _isChecked = true;
    _safeNotify();
  }

  // Count only confirmed turns, including retries without changing the score.
  void _publishAnswer(bool correct) {
    _isChecked = true;
    _recovered = correct && _wrongRun >= 2;
    _wrongRun = correct ? 0 : _wrongRun + 1;
    if (correct) _progressBurstCount++;
    final run = currentRun;
    AppHaptics.answer(correct, run);
    Sfx.answer(correct, run);
    _safeNotify();
  }

  void checkAnswer() {
    final question = currentQuestion;
    final selected = _selectedOptionId;
    if (_isChecked || question == null || selected == null) return;

    if (_isServerGraded) return;
    final answer =
        AnsweredQuestion(question: question, selectedOptionId: selected);
    if (_inRetryPhase) {
      _retryRun = answer.isCorrect ? _retryRun + 1 : 0;
    } else if (!_selectedByQuestion.containsKey(question.id)) {
      _selectedByQuestion[question.id] = selected;
      _answers.add(answer);
    }
    if (!answer.isCorrect && !_retryQueue.any((q) => q.id == question.id)) {
      _retryQueue.addLast(question);
    }
    _publishAnswer(answer.isCorrect);
  }

  /// Submits and immediately checks the answer for untimed server-graded
  /// lessons, enabling Duolingo-style feedback, combo bursts, and retry queue.
  Future<ServerAnswerResult?> submitAndCheck() async {
    final question = currentQuestion;
    final selected = _selectedOptionId;
    final attemptId = _attemptId;
    if (_isChecked ||
        _isSubmitting ||
        _isCompleted ||
        question == null ||
        selected == null) {
      return null;
    }

    // Wrong-answer retries in server lessons are graded locally against the
    // server-revealed correctOptionId because the attempt question is locked.
    if (_inRetryPhase && question.hasImmediateAnswer) {
      final answer =
          AnsweredQuestion(question: question, selectedOptionId: selected);
      _retryRun = answer.isCorrect ? _retryRun + 1 : 0;
      if (!answer.isCorrect && !_retryQueue.any((q) => q.id == question.id)) {
        _retryQueue.addLast(question);
      }
      _publishAnswer(answer.isCorrect);
      return ServerAnswerResult(
        questionId: question.id,
        outcome: answer.isCorrect ? 'CORRECT' : 'WRONG',
        selectedLabel: selected,
        correctLabel: question.correctOptionId,
        explanation: question.explanation,
        locked: true,
      );
    }

    final repo = _quizRepository;
    if (attemptId == null || repo is! ApiQuizRepository) return null;

    // Fast path: backend provided correctLabel for non-exam practice lessons
    // so check/feedback/sound/haptics happen in 0 ms while server syncs
    // energy, lock state, and paywall-gated explanation in the background.
    if (isUntimedServerLesson && !_inRetryPhase && question.hasImmediateAnswer) {
      final isCorrect = selected == question.correctOptionId;
      final immediate = ServerAnswerResult(
        questionId: question.id,
        outcome: isCorrect ? 'CORRECT' : 'WRONG',
        selectedLabel: selected,
        correctLabel: question.correctOptionId,
        explanation: question.explanation,
        locked: true,
        wasChecked: true,
      );
      _serverChecks[question.id] = immediate;
      _selectedByQuestion[question.id] = selected;
      final answer = AnsweredQuestion(
        question: question,
        selectedOptionId: selected,
        outcome: immediate.outcome,
      );
      _answers.removeWhere((a) => a.question.id == question.id);
      _answers.add(answer);
      if (!isCorrect && !_retryQueue.any((q) => q.id == question.id)) {
        _retryQueue.addLast(question);
      }
      _publishAnswer(isCorrect);

      final qIndex = _currentIndex;
      _enqueueBackgroundSave(() async {
        final serverCheck = await repo.submitAndCheckAnswer(
          attemptId: attemptId,
          questionId: question.id,
          optionId: selected,
          check: true,
        );
        if (_disposed) return;
        if (serverCheck.energy != null) {
          onEnergyUpdated?.call(serverCheck.energy!);
        }
        final updated = Question(
          id: question.id,
          prompt: question.prompt,
          options: question.options,
          correctOptionId: serverCheck.correctLabel ?? question.correctOptionId,
          explanation: serverCheck.explanation ?? question.explanation,
          hint: question.hint,
          imageUrl: question.imageUrl,
          explanationVisible: serverCheck.explanation != null,
        );
        _serverChecks[question.id] = serverCheck;
        if (qIndex < _questions.length && _questions[qIndex].id == question.id) {
          _questions[qIndex] = updated;
        }
        final answerIdx = _answers.indexWhere((a) => a.question.id == question.id);
        if (answerIdx >= 0) {
          _answers[answerIdx] = AnsweredQuestion(
            question: updated,
            selectedOptionId: selected,
            outcome: serverCheck.outcome,
          );
        }
        final retryList = _retryQueue.toList();
        if (retryList.any((q) => q.id == question.id)) {
          _retryQueue
            ..clear()
            ..addAll(retryList.map((q) => q.id == question.id ? updated : q));
        }
        _safeNotify();
      });
      return immediate;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();

    ServerAnswerResult check;
    try {
      check = await repo.submitAndCheckAnswer(
        attemptId: attemptId,
        questionId: question.id,
        optionId: selected,
        check: true,
      );
    } on ApiException catch (e) {
      _isSubmitting = false;
      if (e.status == 409 || e.status == 410) {
        _finishFailed = true;
        _errorMessage = e.message;
        _safeNotify();
        try {
          await finishServerAttempt();
        } catch (_) {}
        return null;
      }
      _safeNotify();
      rethrow;
    } catch (_) {
      _isSubmitting = false;
      _safeNotify();
      rethrow;
    }

    if (check.energy != null) {
      onEnergyUpdated?.call(check.energy!);
    }

    final revealed = Question(
      id: question.id,
      prompt: question.prompt,
      options: question.options,
      correctOptionId: check.correctLabel ?? question.correctOptionId,
      explanation: check.explanation ?? question.explanation,
      hint: question.hint,
      imageUrl: question.imageUrl,
      explanationVisible: check.explanation != null,
    );
    if (!check.wasChecked) {
      _selectedByQuestion[question.id] = selected;
      _answers.removeWhere((a) => a.question.id == question.id);
      _answers.add(
        AnsweredQuestion(question: revealed, selectedOptionId: selected),
      );
      _isSubmitting = false;
      if (!isLastQuestion) {
        AppHaptics.light();
        _currentIndex = _nextIndex;
        _selectedOptionId = currentQuestion != null
            ? _selectedByQuestion[currentQuestion!.id]
            : null;
        _safeNotify();
        return check;
      }
      _safeNotify();
      await finishServerAttempt();
      return check;
    }
    if (_currentIndex < _questions.length &&
        _questions[_currentIndex].id == question.id) {
      _questions[_currentIndex] = revealed;
    }
    _serverChecks[question.id] = check;
    _selectedByQuestion[question.id] = selected;
    final answer = AnsweredQuestion(
      question: revealed,
      selectedOptionId: selected,
      outcome: check.outcome,
    );
    _answers.removeWhere((a) => a.question.id == question.id);
    _answers.add(answer);
    if (!check.isCorrect && !_retryQueue.any((q) => q.id == revealed.id)) {
      _retryQueue.addLast(revealed);
    }

    _isSubmitting = false;
    _publishAnswer(check.isCorrect);
    return check;
  }

  Future<QuizAttemptResult?> nextQuestion() async {
    if (!_isChecked || _isSubmitting || _isCompleted) return null;

    if (!isLastQuestion) {
      Sfx.quizNext.play();
      if (_nextIndex < _questions.length) {
        _currentIndex = _nextIndex;
      } else {
        if (!_inRetryPhase) {
          _retryTotal = _retryQueue.length;
          _inRetryPhase = true;
        }
        _retryTurn++;
        _retryQuestion = _retryQueue.removeFirst();
      }
      _selectedOptionId =
          _inRetryPhase ? null : _selectedByQuestion[currentQuestion?.id];
      _isChecked = false;
      _safeNotify();
      return null;
    }

    if (_isServerGraded) {
      return finishServerAttempt();
    }

    _isSubmitting = true;
    _safeNotify();

    try {
      _stopwatch.stop();
      final attempt = QuizAttemptResult(
        attemptId: _localId,
        quizId: quizId,
        topicId: topicId,
        subjectId: subjectId,
        quizTitle: quizTitle,
        answers: List.unmodifiable(_answers),
        elapsed: _stopwatch.elapsed,
      );

      if (isSpacedReview && _progressRepository is LocalProgressRepository) {
        await _progressRepository.recordReviewResults(
          subjectId: subjectId,
          topicId: topicId,
          quizId: quizId,
          answers: attempt.answers,
        );
      } else if (practiceIds.isEmpty) {
        await _progressRepository.saveQuizResult(attempt);
      }
      _result = attempt;
      _isCompleted = true;
      return attempt;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  void _enqueueBackgroundSave(Future<void> Function() task) {
    _answerSaveChain = _answerSaveChain.then((_) async {
      if (_attemptClosedRemotely || _isCompleted) return;
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          await task();
          return;
        } on ApiException catch (e) {
          if (e.status == 409 || e.status == 410) {
            _attemptClosedRemotely = true;
            unawaited(_finishServerAttemptInternal(drainQueue: false));
            return;
          }
          if (attempt == 1 ||
              (e.status != null && e.status! >= 400 && e.status! < 500)) {
            return;
          }
        } catch (_) {
          if (attempt == 1) return;
        }
      }
    });
  }

  /// Waits for all queued background answer writes to complete (useful before
  /// exit or in tests).
  Future<void> flushPendingSaves() => _answerSaveChain;

  Future<void> _drainAnswerQueue() async {
    await _answerSaveChain;
  }

  Future<QuizAttemptResult?> submitAndAdvance() async {
    if (_isSubmitting || _isCompleted) return _result;
    final question = currentQuestion;
    final selected = _selectedOptionId;
    final attemptId = _attemptId;
    if (question == null || selected == null || attemptId == null) return null;

    _errorMessage = null;
    _selectedByQuestion[question.id] = selected;
    _answers.removeWhere((a) => a.question.id == question.id);
    _answers.add(
      AnsweredQuestion(question: question, selectedOptionId: selected),
    );

    // Advance immediately (0 ms) and persist answers serially in the background;
    // finishServerAttempt() drains the queue before calling POST /finish.
    _enqueueBackgroundSave(() async {
      await _quizRepository.submitAnswer(
        attemptId: attemptId,
        questionId: question.id,
        optionId: selected,
      );
    });

    if (!isLastQuestion) {
      AppHaptics.light();
      _currentIndex = _nextIndex;
      _selectedOptionId = currentQuestion != null
          ? _selectedByQuestion[currentQuestion!.id]
          : null;
      _safeNotify();
      return null;
    }

    return finishServerAttempt();
  }

  Future<QuizAttemptResult?> finishServerAttempt() =>
      _finishServerAttemptInternal(drainQueue: true);

  Future<QuizAttemptResult?> _finishServerAttemptInternal({
    required bool drainQueue,
  }) async {
    final attemptId = _attemptId;
    if (attemptId == null || _isCompleted || _isSubmitting) return _result;

    _deadlineTimer?.cancel();
    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();

    try {
      if (drainQueue) {
        await _drainAnswerQueue();
      }
      if (_isCompleted) return _result;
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
      _finishFailed = false;
      _isSubmitting = false;
      _safeNotify();
      return result;
    } catch (_) {
      _finishFailed = true;
      _isSubmitting = false;
      _safeNotify();
      rethrow;
    }
  }

  Future<void> saveProgressOnExit() async {
    final attemptId = _attemptId;
    if (!_isServerGraded || attemptId == null || _isCompleted) return;
    try {
      await _drainAnswerQueue();
      await _quizRepository.savePosition(
        attemptId: attemptId,
        position: _currentIndex + 1,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _stopwatch.stop();
    _deadlineTimer?.cancel();
    super.dispose();
  }
}
