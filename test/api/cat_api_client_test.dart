import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kototinder/api/cat_api_client.dart';

http.Response _json(Object? data, {int status = 200}) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

CatApiClient _client(
  MockClient mock, {
  String baseUrl = 'https://api.thecatapi.com/v1',
  String apiKey = '',
  Duration? timeout,
}) {
  return CatApiClient(
    httpClient: mock,
    baseUrl: baseUrl,
    apiKey: apiKey,
    timeout: timeout ?? const Duration(seconds: 10),
  );
}

void main() {
  group('fetchRandomCat', () {
    test('возвращает кота с url и породой', () async {
      final mock = MockClient((request) async {
        return _json([
          {
            'id': 'abc',
            'url': 'https://example.com/cat.jpg',
            'breeds': [
              {'id': 'abys', 'name': 'Abyssinian'},
            ],
          },
        ]);
      });
      final client = _client(mock);
      final cat = await client.fetchRandomCat();
      expect(cat.id, 'abc');
      expect(cat.url, 'https://example.com/cat.jpg');
      expect(cat.breedName, 'Abyssinian');
    });

    test('кот без породы валиден', () async {
      final mock = MockClient((request) async {
        return _json([
          {'id': 'abc', 'url': 'https://example.com/cat.jpg', 'breeds': []},
        ]);
      });
      final client = _client(mock);
      final cat = await client.fetchRandomCat();
      expect(cat.breeds, isEmpty);
      expect(cat.breedName, isNull);
    });

    test('пустой массив → ApiException', () async {
      final mock = MockClient((request) async => _json([]));
      final client = _client(mock);
      await expectLater(
        client.fetchRandomCat(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Пустой ответ'),
          ),
        ),
      );
    });

    test('кот без url → ApiException', () async {
      final mock = MockClient((request) async {
        return _json([
          {'id': 'abc'},
        ]);
      });
      final client = _client(mock);
      await expectLater(
        client.fetchRandomCat(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('url'),
          ),
        ),
      );
    });
  });

  group('fetchBreeds', () {
    test('возвращает список пород с полями', () async {
      final mock = MockClient((request) async {
        return _json([
          {
            'id': 'abys',
            'name': 'Abyssinian',
            'origin': 'Egypt',
            'weight': {'metric': '3 - 5'},
          },
          {'id': 'beng', 'name': 'Bengal'},
        ]);
      });
      final client = _client(mock);
      final breeds = await client.fetchBreeds();
      expect(breeds, hasLength(2));
      expect(breeds.first.name, 'Abyssinian');
      expect(breeds.first.origin, 'Egypt');
      expect(breeds.first.weightMetric, '3 - 5');
      expect(breeds.last.name, 'Bengal');
    });

    test('корректно декодирует UTF-8 (кириллица)', () async {
      final mock = MockClient((request) async {
        return _json([
          {
            'id': 'abys',
            'name': 'Абиссинская',
            'description': 'Дружелюбная порода',
          },
        ]);
      });
      final client = _client(mock);
      final breeds = await client.fetchBreeds();
      expect(breeds.first.name, 'Абиссинская');
      expect(breeds.first.description, 'Дружелюбная порода');
    });

    test('некорректный элемент в списке пород → ApiException', () async {
      final mock = MockClient((request) async {
        return _json([
          {'id': 'abys', 'name': 'Abyssinian'},
          'not-an-object',
        ]);
      });
      final client = _client(mock);
      await expectLater(
        client.fetchBreeds(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('структура'),
          ),
        ),
      );
    });
  });

  group('заголовок x-api-key', () {
    test('передаётся при непустом ключе', () async {
      String? received;
      final mock = MockClient((request) async {
        received = request.headers['x-api-key'];
        return _json([]);
      });
      final client = _client(mock, apiKey: 'secret');
      await client.fetchBreeds();
      expect(received, 'secret');
    });

    test('не передаётся при пустом ключе', () async {
      String? received;
      final mock = MockClient((request) async {
        received = request.headers['x-api-key'];
        return _json([]);
      });
      final client = _client(mock);
      await client.fetchBreeds();
      expect(received, isNull);
    });
  });

  group('ошибки', () {
    test('некорректный JSON → ApiException', () async {
      final mock = MockClient(
        (request) async => http.Response('not json', 200),
      );
      final client = _client(mock);
      await expectLater(
        client.fetchBreeds(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('JSON'),
          ),
        ),
      );
    });

    test('неверная структура (не список) → ApiException', () async {
      final mock = MockClient((request) async => _json({'id': 'abc'}));
      final client = _client(mock);
      await expectLater(
        client.fetchBreeds(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('структура'),
          ),
        ),
      );
    });

    test('HTTP 401/403/429/500 → ApiException со статусом', () async {
      for (final code in <int>[401, 403, 429, 500]) {
        final mock = MockClient((request) async => http.Response('{}', code));
        final client = _client(mock);
        await expectLater(
          client.fetchRandomCat(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', code),
          ),
        );
      }
    });

    test('403 → понятное сообщение про ключ', () async {
      final mock = MockClient((request) async => http.Response('{}', 403));
      final client = _client(mock);
      await expectLater(
        client.fetchBreeds(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Ключ'),
          ),
        ),
      );
    });

    test('таймаут → ApiException', () async {
      final mock = MockClient((request) => Completer<http.Response>().future);
      final client = _client(mock, timeout: const Duration(milliseconds: 50));
      await expectLater(
        client.fetchBreeds(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('таймаут'),
          ),
        ),
      );
    });

    test('SocketException → ApiException', () async {
      final mock = MockClient(
        (request) async => throw const SocketException('no network'),
      );
      final client = _client(mock);
      await expectLater(client.fetchBreeds(), throwsA(isA<ApiException>()));
    });

    test('ClientException → ApiException', () async {
      final mock = MockClient(
        (request) async => throw http.ClientException('boom'),
      );
      final client = _client(mock);
      await expectLater(client.fetchBreeds(), throwsA(isA<ApiException>()));
    });
  });

  group('base URL', () {
    test('нормализует хвостовой / и сохраняет подпуть', () async {
      const cases = <String, String>{
        'https://api.thecatapi.com/v1': '/v1/images/search',
        'https://api.thecatapi.com/v1/': '/v1/images/search',
        'https://host/api/v2': '/api/v2/images/search',
        'https://host/api/v2/': '/api/v2/images/search',
      };
      for (final entry in cases.entries) {
        Uri? captured;
        final mock = MockClient((request) async {
          captured = request.url;
          return _json([
            {'id': 'x', 'url': 'https://example.com/c.jpg'},
          ]);
        });
        final client = _client(mock, baseUrl: entry.key);
        await client.fetchRandomCat();
        expect(captured, isNotNull, reason: entry.key);
        final url = captured!;
        expect(url.path, entry.value, reason: entry.key);
        expect(url.path.contains('//'), isFalse, reason: entry.key);
        expect(url.queryParameters, {
          'has_breeds': '1',
          'limit': '1',
        }, reason: entry.key);
      }
    });

    test('breeds endpoint использует нормализованный base URL', () async {
      Uri? captured;
      final mock = MockClient((request) async {
        captured = request.url;
        return _json([]);
      });
      final client = _client(mock, baseUrl: 'https://host/api/v2/');
      await client.fetchBreeds();
      final url = captured!;
      expect(url.path, '/api/v2/breeds');
      expect(url.path.contains('//'), isFalse);
    });

    test('использует AppConfig.baseUrl по умолчанию', () async {
      Uri? captured;
      final mock = MockClient((request) async {
        captured = request.url;
        return _json([]);
      });
      final client = CatApiClient(httpClient: mock);
      await client.fetchBreeds();
      expect(captured!.toString(), 'https://api.thecatapi.com/v1/breeds');
    });
  });
}
