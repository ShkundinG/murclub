import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'cat_data.dart';
import 'club_cache.dart';

class ClubController extends ChangeNotifier {
  ClubController(
    this._api, {
    this._cache,
    this._reactionDuration = const Duration(milliseconds: 200),
  });

  final CatApi _api;
  final ClubCache? _cache;
  final Duration _reactionDuration;

  final _candidates = Queue<CatProfile>();
  ReadyCat? _current;
  Future<ReadyCat?>? _prefetched;
  List<Breed>? _breeds;
  String? _catError;
  String? _breedsError;
  bool _catLoading = false;
  bool _breedsLoading = false;
  bool _disposed = false;
  bool _supportsBatch = false;
  bool _savedCard = false;
  bool _savedBreeds = false;
  bool? _lastReaction;
  int _likes = 0;

  CatProfile? get cat => _current?.cat;
  Uint8List? get photo => _current?.photo;
  List<Breed>? get breeds => _breeds;
  String? get catError => _catError;
  String? get breedsError => _breedsError;
  bool get catLoading => _catLoading;
  bool get breedsLoading => _breedsLoading;
  bool? get lastReaction => _lastReaction;
  int get likes => _likes;
  bool get savedCard => _savedCard;
  bool get savedBreeds => _savedBreeds;
  bool get canSkipPhoto => _catError != null && _candidates.isNotEmpty;

  bool get canReact =>
      !_disposed && _current != null && !_catLoading && _catError == null;

  Future<void> loadCat() async {
    if (_disposed || _catLoading || canReact) return;
    final restore = _current == null && _catError == null;
    await _loadCat(restore: restore);
  }

  Future<void> skipPhoto() async {
    if (_disposed || _catLoading || !canSkipPhoto) return;
    _candidates.removeFirst();
    await _loadCat();
  }

  Future<void> react({required bool liked}) async {
    if (!canReact) return;
    await _loadCat(liked: liked);
  }

  Future<void> _loadCat({bool? liked, bool restore = false}) async {
    _catLoading = true;
    _catError = null;
    _lastReaction = liked;
    if (liked == true) _likes++;
    notifyListeners();

    final transition = liked == null
        ? null
        : Future<void>.delayed(_reactionDuration);
    ReadyCat? next;
    var restored = false;
    String? error;

    try {
      if (restore && _cache != null) {
        next = await _cache.readCard();
        restored = next != null;
      }
      if (_disposed) return;
      final prepared = _prefetched;
      _prefetched = null;
      next ??= await (prepared ?? _downloadNext());
    } on CatDataException catch (failure) {
      error = failure.message;
    }

    if (transition != null) await transition;
    if (_disposed) return;

    if (next != null) {
      _current = next;
      _savedCard = restored;
      final cache = _cache;
      if (!restored && cache != null) unawaited(cache.saveCard(next));
    }
    _catError = error;
    _lastReaction = null;
    _catLoading = false;
    notifyListeners();
    if (next != null && !_disposed && !_catLoading) {
      _prefetchNext(allowRequest: restored || _supportsBatch);
    }
  }

  Future<ReadyCat?> _downloadNext() async {
    if (_candidates.isEmpty) {
      final batch = await _api.fetchCats(previousId: cat?.id, limit: 4);
      if (_disposed) return null;
      _supportsBatch = batch.length > 1;
      _candidates.addAll(batch);
    }
    final candidate = _candidates.first;
    final photo = await _api.fetchPhoto(candidate.imageUrl);
    if (_disposed) return null;
    _candidates.removeFirst();
    return (cat: candidate, photo: photo);
  }

  void _prefetchNext({required bool allowRequest}) {
    if (_prefetched != null || (_candidates.isEmpty && !allowRequest)) return;
    final pending = _downloadNext();
    _prefetched = pending;
    unawaited(
      pending.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          // The foreground request will retry if this failed before an action.
          if (identical(_prefetched, pending)) _prefetched = null;
        },
      ),
    );
  }

  Future<void> loadBreeds() async {
    if (_disposed || _breedsLoading || (_breeds != null && !_savedBreeds)) {
      return;
    }
    _breedsLoading = true;
    _breedsError = null;
    notifyListeners();

    try {
      if (_breeds == null && _cache != null) {
        final saved = await _cache.readBreeds();
        if (_disposed) return;
        if (saved != null) {
          _breeds = saved;
          _savedBreeds = true;
          notifyListeners();
        }
      }
      final breeds = await _api.fetchBreeds();
      if (_disposed) return;
      _breeds = breeds;
      _savedBreeds = false;
      final cache = _cache;
      if (cache != null) unawaited(cache.saveBreeds(breeds));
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
