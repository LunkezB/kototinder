import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/cat_api_client.dart';
import '../models/breed.dart';
import '../models/cat.dart';

/// Статус колоды котов (карточка текущего кота).
enum DeckStatus { initial, loading, ready, error }

/// Единственный владелец состояния приложения.
///
/// Хранит текущего кота, счётчик лайков и каталог пород. Сеть отделена от
/// виджетов: контроллер вызывает [CatApiClient] и уведомляет слушателей.
class AppController extends ChangeNotifier {
  AppController(CatApiClient api) : _api = api;

  final CatApiClient _api;

  // Колода.
  DeckStatus _deckStatus = DeckStatus.initial;
  Cat? _currentCat;
  String? _catError;
  int _likeCount = 0;

  // Каталог пород.
  List<Breed> _breeds = const <Breed>[];
  bool _breedsLoading = false;
  bool _breedsLoaded = false;
  String? _breedsError;

  bool _disposed = false;

  DeckStatus get deckStatus => _deckStatus;

  /// Последний успешно загруженный кот (не стирается при ошибке).
  Cat? get currentCat => _currentCat;

  /// Понятное сообщение об ошибке загрузки кота, либо `null`.
  String? get catError => _catError;

  int get likeCount => _likeCount;

  List<Breed> get breeds => _breeds;
  bool get breedsLoading => _breedsLoading;
  bool get breedsLoaded => _breedsLoaded;
  String? get breedsError => _breedsError;

  /// Начальная загрузка первого кота. Вызывается один раз.
  Future<void> init() {
    if (_disposed || _deckStatus != DeckStatus.initial) {
      return Future<void>.value();
    }
    return _beginTransition();
  }

  /// Лайк: счётчик +1 ровно один раз, затем загрузка следующего кота.
  void like() {
    if (_disposed || _deckStatus != DeckStatus.ready) return;
    _likeCount++;
    unawaited(_beginTransition());
  }

  /// Дизлайк: только загрузка следующего кота, счётчик не меняется.
  void dislike() {
    if (_disposed || _deckStatus != DeckStatus.ready) return;
    unawaited(_beginTransition());
  }

  /// Повтор загрузки после ошибки: только сеть, счётчик не меняется.
  void retryCat() {
    if (_disposed || _deckStatus != DeckStatus.error) return;
    unawaited(_beginTransition());
  }

  /// Загрузка списка пород (лениво, идемпотентно).
  Future<void> loadBreeds() async {
    if (_disposed || _breedsLoading || _breedsLoaded) return;
    _breedsLoading = true;
    _breedsError = null;
    notifyListeners();
    try {
      final list = await _api.fetchBreeds();
      if (_disposed) return;
      _breeds = list;
      _breedsLoaded = true;
    } catch (e) {
      if (_disposed) return;
      _breedsError = _friendlyMessage(e);
    } finally {
      if (!_disposed) {
        _breedsLoading = false;
        notifyListeners();
      }
    }
  }

  /// Повтор загрузки пород после ошибки.
  void retryBreeds() {
    unawaited(loadBreeds());
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _beginTransition() {
    _deckStatus = DeckStatus.loading; // lock до notifyListeners()
    _catError = null;
    notifyListeners();
    return _fetchNextCat();
  }

  Future<void> _fetchNextCat() async {
    try {
      final cat = await _api.fetchRandomCat();
      if (_disposed) return;
      _currentCat = cat;
      _deckStatus = DeckStatus.ready;
    } catch (e) {
      if (_disposed) return;
      _catError = _friendlyMessage(e);
      _deckStatus = DeckStatus.error;
    } finally {
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  String _friendlyMessage(Object error) {
    if (error is ApiException) return error.message;
    return 'Не удалось загрузить данные. Повторите попытку.';
  }
}
