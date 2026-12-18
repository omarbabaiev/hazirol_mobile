import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

class SubjectsController extends ChangeNotifier {
  SubjectsController({
    required CatalogRepository catalogRepository,
    required ProgressRepository progressRepository,
    AuthRepository? authRepository,
  })  : _catalog = catalogRepository,
        _progress = progressRepository,
        _auth = authRepository {
    _lastTrackId = _auth?.currentUser?.activeTrackId;
    _progress.changes.addListener(_onProgressChanged);
    _auth?.changes.addListener(_onAuthChanged);
  }

  final CatalogRepository _catalog;
  final ProgressRepository _progress;
  final AuthRepository? _auth;

  bool _isLoading = true;
  bool _disposed = false;
  ApiException? _loadError;
  String? _lastTrackId;
  String? _lastUserId;
  List<Subject> _subjects = const [];
  RecommendedStudy? _recommended;

  bool get isLoading => _isLoading;
  ApiException? get loadError => _loadError;
  String? get errorMessage => _loadError?.message;
  List<Subject> get subjects => _subjects;
  RecommendedStudy? get recommended => _recommended;
  int get dailySolvedCount => _progress.getDailySolvedCount();

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    _lastUserId ??= _auth?.currentUser?.id;
    _lastTrackId ??= _auth?.currentUser?.activeTrackId;
    _isLoading = _subjects.isEmpty;
    _loadError = null;
    _safeNotify();

    try {
      final fetchedSubjects = await _catalog.getSubjects();
      if (_disposed) return;
      _subjects = fetchedSubjects;
      try {
        _recommended = await _catalog.getRecommendedStudy();
      } catch (_) {}
      _loadError = null;
    } on ApiException catch (e) {
      _loadError = e;
    } catch (_) {
      _loadError = const ApiException(
          message: 'Fənlər yüklənmədi. İnternet bağlantısını yoxla.');
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void _onProgressChanged() {
    load();
  }

  void _onAuthChanged() {
    final nextUser = _auth?.currentUser?.id;
    final nextTrack = _auth?.currentUser?.activeTrackId;
    if (nextUser == _lastUserId && nextTrack == _lastTrackId) return;
    _lastUserId = nextUser;
    _lastTrackId = nextTrack;
    _subjects = const [];
    _recommended = null;
    load();
  }

  @override
  void dispose() {
    _disposed = true;
    _progress.changes.removeListener(_onProgressChanged);
    _auth?.changes.removeListener(_onAuthChanged);
    super.dispose();
  }
}
