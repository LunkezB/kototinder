import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kototinder/api/cat_api_client.dart';
import 'package:kototinder/models/breed.dart';
import 'package:kototinder/models/cat.dart';
import 'package:kototinder/state/app_controller.dart';

Cat _cat(int i) => Cat(id: 'cat-$i', url: 'https://example.com/$i.jpg');

Breed _breed(int i) => Breed(id: 'breed-$i', name: 'Breed $i');

class FakeCatApiClient extends CatApiClient {
  FakeCatApiClient()
    : super(httpClient: MockClient((_) async => http.Response('', 500)));

  Future<Cat> Function()? fetchRandomCatHandler;
  Future<List<Breed>> Function()? fetchBreedsHandler;
  int fetchRandomCatCalls = 0;
  int fetchBreedsCalls = 0;

  @override
  Future<Cat> fetchRandomCat() {
    fetchRandomCatCalls++;
    final handler = fetchRandomCatHandler;
    if (handler == null) {
      throw StateError('fetchRandomCatHandler не задан');
    }
    return handler();
  }

  @override
  Future<List<Breed>> fetchBreeds() {
    fetchBreedsCalls++;
    final handler = fetchBreedsHandler;
    if (handler == null) {
      throw StateError('fetchBreedsHandler не задан');
    }
    return handler();
  }
}

void main() {
  late FakeCatApiClient fake;
  late AppController controller;

  setUp(() {
    fake = FakeCatApiClient();
    controller = AppController(fake);
  });

  group('колода', () {
    test('init успешно загружает первого кота', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();
      expect(controller.deckStatus, DeckStatus.ready);
      expect(controller.currentCat?.id, 'cat-1');
      expect(controller.catError, isNull);
    });

    test('повторный init не запускает второй запрос', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();
      final calls = fake.fetchRandomCatCalls;
      await controller.init();
      expect(fake.fetchRandomCatCalls, calls);
    });

    test('init во время загрузки игнорируется', () async {
      final completer = Completer<Cat>();
      fake.fetchRandomCatHandler = () => completer.future;
      unawaited(controller.init());
      expect(controller.deckStatus, DeckStatus.loading);

      await controller.init();
      expect(fake.fetchRandomCatCalls, 1);

      completer.complete(_cat(1));
      await Future<void>.delayed(Duration.zero);
      expect(controller.deckStatus, DeckStatus.ready);
    });

    test('init во время error не повторяет автоматически', () async {
      fake.fetchRandomCatHandler = () async =>
          throw const ApiException('Нет соединения с сервером');
      await controller.init();
      expect(controller.deckStatus, DeckStatus.error);
      final calls = fake.fetchRandomCatCalls;

      await controller.init();
      expect(fake.fetchRandomCatCalls, calls);
      expect(controller.deckStatus, DeckStatus.error);
    });

    test('init с ошибкой → error и понятное сообщение', () async {
      fake.fetchRandomCatHandler = () async =>
          throw const ApiException('Нет соединения с сервером');
      await controller.init();
      expect(controller.deckStatus, DeckStatus.error);
      expect(controller.catError, 'Нет соединения с сервером');
      expect(controller.currentCat, isNull);
    });

    test('like увеличивает счётчик и загружает следующего кота', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();

      fake.fetchRandomCatHandler = () async => _cat(2);
      controller.like();
      expect(controller.likeCount, 1);
      expect(controller.deckStatus, DeckStatus.loading);

      await Future<void>.delayed(Duration.zero);
      expect(controller.deckStatus, DeckStatus.ready);
      expect(controller.currentCat?.id, 'cat-2');
    });

    test('dislike не меняет счётчик и загружает следующего кота', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();

      fake.fetchRandomCatHandler = () async => _cat(2);
      controller.dislike();
      expect(controller.likeCount, 0);

      await Future<void>.delayed(Duration.zero);
      expect(controller.deckStatus, DeckStatus.ready);
      expect(controller.currentCat?.id, 'cat-2');
    });

    test('like/dislike во время начальной загрузки игнорируются', () async {
      final completer = Completer<Cat>();
      fake.fetchRandomCatHandler = () => completer.future;
      unawaited(controller.init());
      expect(controller.deckStatus, DeckStatus.loading);

      controller.like();
      controller.dislike();
      expect(controller.likeCount, 0);
      expect(fake.fetchRandomCatCalls, 1);

      completer.complete(_cat(1));
      await Future<void>.delayed(Duration.zero);
      expect(controller.deckStatus, DeckStatus.ready);
      expect(controller.likeCount, 0);
    });

    test(
      'повторный like во время загрузки не дублирует счётчик и запрос',
      () async {
        fake.fetchRandomCatHandler = () async => _cat(1);
        await controller.init();

        final completer = Completer<Cat>();
        fake.fetchRandomCatHandler = () => completer.future;
        controller.like();
        expect(controller.likeCount, 1);
        expect(controller.deckStatus, DeckStatus.loading);

        controller.like();
        controller.like();
        expect(controller.likeCount, 1);
        expect(fake.fetchRandomCatCalls, 2);

        completer.complete(_cat(2));
        await Future<void>.delayed(Duration.zero);
        expect(controller.deckStatus, DeckStatus.ready);
        expect(controller.currentCat?.id, 'cat-2');
        expect(controller.likeCount, 1);
        expect(fake.fetchRandomCatCalls, 2);
      },
    );

    test('повторный dislike во время загрузки не дублирует запрос', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();

      final completer = Completer<Cat>();
      fake.fetchRandomCatHandler = () => completer.future;
      controller.dislike();
      controller.dislike();
      expect(fake.fetchRandomCatCalls, 2);

      completer.complete(_cat(2));
      await Future<void>.delayed(Duration.zero);
      expect(controller.currentCat?.id, 'cat-2');
      expect(fake.fetchRandomCatCalls, 2);
    });

    test(
      'ошибка после like: счётчик +1, error, предыдущий кот сохранён',
      () async {
        fake.fetchRandomCatHandler = () async => _cat(1);
        await controller.init();

        fake.fetchRandomCatHandler = () async =>
            throw const ApiException('Сервер недоступен');
        controller.like();
        await Future<void>.delayed(Duration.zero);

        expect(controller.likeCount, 1);
        expect(controller.deckStatus, DeckStatus.error);
        expect(controller.catError, 'Сервер недоступен');
        expect(controller.currentCat?.id, 'cat-1');
      },
    );

    test('retry после ошибки like не увеличивает счётчик повторно', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();

      fake.fetchRandomCatHandler = () async =>
          throw const ApiException('Сервер недоступен');
      controller.like();
      await Future<void>.delayed(Duration.zero);
      expect(controller.likeCount, 1);
      expect(controller.deckStatus, DeckStatus.error);

      fake.fetchRandomCatHandler = () async => _cat(3);
      controller.retryCat();
      await Future<void>.delayed(Duration.zero);
      expect(controller.likeCount, 1);
      expect(controller.deckStatus, DeckStatus.ready);
      expect(controller.currentCat?.id, 'cat-3');
    });

    test('retryCat вне состояния error игнорируется', () async {
      fake.fetchRandomCatHandler = () async => _cat(1);
      await controller.init();
      final calls = fake.fetchRandomCatCalls;
      controller.retryCat();
      expect(fake.fetchRandomCatCalls, calls);
    });

    test('неизвестная ошибка → generic сообщение без сырого текста', () async {
      fake.fetchRandomCatHandler = () async =>
          throw Exception('secret raw detail');
      await controller.init();
      expect(controller.deckStatus, DeckStatus.error);
      expect(
        controller.catError,
        'Не удалось загрузить данные. Повторите попытку.',
      );
      expect(controller.catError, isNot(contains('secret raw detail')));
    });
  });

  group('породы', () {
    test(
      'loadBreeds загружает список и не дублирует параллельные запросы',
      () async {
        final completer = Completer<List<Breed>>();
        fake.fetchBreedsHandler = () => completer.future;

        unawaited(controller.loadBreeds());
        unawaited(controller.loadBreeds());
        expect(fake.fetchBreedsCalls, 1);
        expect(controller.breedsLoading, true);

        completer.complete([_breed(1), _breed(2)]);
        await Future<void>.delayed(Duration.zero);
        expect(controller.breedsLoaded, true);
        expect(controller.breeds, hasLength(2));
        expect(controller.breedsLoading, false);
        expect(fake.fetchBreedsCalls, 1);
      },
    );

    test(
      'loadBreeds с ошибкой → breedsError и retryBreeds перезагружает',
      () async {
        fake.fetchBreedsHandler = () async =>
            throw const ApiException('Ошибка пород');
        await controller.loadBreeds();
        expect(controller.breedsError, 'Ошибка пород');
        expect(controller.breedsLoaded, false);
        expect(controller.breedsLoading, false);

        fake.fetchBreedsHandler = () async => [_breed(1)];
        controller.retryBreeds();
        await Future<void>.delayed(Duration.zero);
        expect(controller.breedsLoaded, true);
        expect(controller.breeds, hasLength(1));
      },
    );

    test('loadBreeds после успеха идемпотентен', () async {
      fake.fetchBreedsHandler = () async => [_breed(1)];
      await controller.loadBreeds();
      expect(controller.breedsLoaded, true);

      await controller.loadBreeds();
      expect(fake.fetchBreedsCalls, 1);
    });
  });

  group('dispose', () {
    test(
      'dispose во время загрузки не бросает после завершения запроса',
      () async {
        final completer = Completer<Cat>();
        fake.fetchRandomCatHandler = () => completer.future;
        unawaited(controller.init());
        expect(controller.deckStatus, DeckStatus.loading);

        controller.dispose();
        completer.complete(_cat(1));
        await Future<void>.delayed(Duration.zero);
        // нет исключения — тест пройден
      },
    );

    test(
      'публичные действия после dispose игнорируются без исключения',
      () async {
        fake.fetchRandomCatHandler = () async => _cat(1);
        await controller.init();
        expect(controller.deckStatus, DeckStatus.ready);

        controller.dispose();

        controller.like();
        controller.dislike();
        controller.retryCat();
        controller.retryBreeds();
        unawaited(controller.init());
        unawaited(controller.loadBreeds());
        // нет исключения — тест пройден
      },
    );
  });
}
