import 'package:flutter/foundation.dart';

import 'cat_data.dart';

class ClubController extends ChangeNotifier {
  ClubController(
    this._api, {
    this._reactionDuration = const Duration(milliseconds: 420),
  });

  final CatApi _api;
  final Duration _reactionDuration;

  CatProfile? _cat;
  CatProfile? _pendingCat;
  Uint8List? _photo;
  List<Breed>? _breeds;
  String? _catError;
  String? _breedsError;
  bool _catLoading = false;
  bool _breedsLoading = false;
  bool _disposed = false;
  bool? _lastReaction;
  int _likes = 0;

  CatProfile? get cat => _cat;
  Uint8List? get photo => _photo;
  List<Breed>? get breeds => _breeds;
  String? get catError => _catError;
  String? get breedsError => _breedsError;
  bool get catLoading => _catLoading;
  bool get breedsLoading => _breedsLoading;
  bool? get lastReaction => _lastReaction;
  int get likes => _likes;

  bool get canReact =>
      !_disposed && _cat != null && !_catLoading && _catError == null;

  Future<void> loadCat() async {
    if (_disposed || _catLoading || canReact) return;
    await _loadCat();
  }

  Future<void> react({required bool liked}) async {
    if (!canReact) return;
    await _loadCat(liked: liked);
  }

  Future<void> _loadCat({bool? liked}) async {
    _catLoading = true;
    _catError = null;
    _lastReaction = liked;
    if (liked == true) _likes++;
    notifyListeners();

    final transition = liked == null
        ? null
        : Future<void>.delayed(_reactionDuration);
    Uint8List? nextPhoto;
    String? error;

    try {
      final candidate =
          _pendingCat ?? await _api.fetchCat(previousId: _cat?.id);
      if (_disposed) return;
      _pendingCat = candidate;
      nextPhoto = await _api.fetchPhoto(candidate.imageUrl);
    } on CatDataException catch (failure) {
      error = failure.message;
    }

    if (transition != null) await transition;
    if (_disposed) return;

    if (nextPhoto != null) {
      _cat = _pendingCat;
      _photo = nextPhoto;
      _pendingCat = null;
    }
    _catError = error;
    _lastReaction = null;
    _catLoading = false;
    notifyListeners();
  }

  Future<void> loadBreeds() async {
    if (_disposed || _breedsLoading || _breeds != null) return;
    _breedsLoading = true;
    _breedsError = null;
    notifyListeners();

    try {
      final breeds = await _api.fetchBreeds();
      if (!_disposed) _breeds = breeds;
    } on CatDataException catch (failure) {
      if (!_disposed) _breedsError = failure.message;
    } finally {
      if (!_disposed) {
        _breedsLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _api.close();
    super.dispose();
  }
}
