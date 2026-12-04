import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/breed.dart';
import '../models/cat.dart';

/// Ошибка запроса к API с понятным для пользователя сообщением.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// Человекочитаемое сообщение без текста исходного исключения.
  final String message;

  /// HTTP-код, если ответ получен, иначе `null`.
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'ApiException: $message'
      : 'ApiException($statusCode): $message';
}

/// HTTP-клиент TheCatAPI. Единственное место с сетью и разбором JSON;
/// замена источника данных = замена этого класса.
class CatApiClient {
  CatApiClient({
    http.Client? httpClient,
    String? baseUrl,
    String? apiKey,
    this.timeout = const Duration(seconds: 10),
  }) : _http = httpClient ?? http.Client(),
       _baseUrl = baseUrl ?? AppConfig.baseUrl,
       _apiKey = apiKey ?? AppConfig.apiKey;

  final http.Client _http;
  final String _baseUrl;
  final String _apiKey;
  final Duration timeout;

  /// GET /images/search?has_breeds=1&limit=1 → случайный кот с породой.
  Future<Cat> fetchRandomCat() async {
    final uri = _endpoint('images/search').replace(
      queryParameters: const <String, String>{'has_breeds': '1', 'limit': '1'},
    );
    final decoded = await _getJson(uri);
    final list = _asList(decoded);
    if (list.isEmpty) {
      throw const ApiException('Пустой ответ: коты не найдены');
    }
    final first = list.first;
    if (first is! Map<String, dynamic>) {
      throw const ApiException('Неверная структура ответа: элемент не объект');
    }
    try {
      return Cat.fromJson(first);
    } on FormatException catch (e) {
      throw ApiException(e.message.toString());
    }
  }

  /// GET /breeds → список пород.
  Future<List<Breed>> fetchBreeds() async {
    final uri = _endpoint('breeds');
    final decoded = await _getJson(uri);
    final list = _asList(decoded);
    final breeds = <Breed>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException(
          'Неверная структура ответа: элемент не объект',
        );
      }
      breeds.add(Breed.fromJson(item));
    }
    return breeds;
  }

  /// Собирает URL: нормализует хвостовой `/` и сохраняет подпуть.
  Uri _endpoint(String relativePath) {
    final base = _baseUrl.endsWith('/') ? _baseUrl : '$_baseUrl/';
    return Uri.parse(base).resolve(relativePath);
  }

  Map<String, String> _headers() {
    if (_apiKey.isEmpty) return const <String, String>{};
    return <String, String>{'x-api-key': _apiKey};
  }

  Future<dynamic> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await _http.get(uri, headers: _headers()).timeout(timeout);
    } on TimeoutException {
      throw const ApiException('Сервер долго не отвечает (таймаут)');
    } on SocketException {
      throw const ApiException('Нет соединения с сервером');
    } on http.ClientException {
      throw const ApiException('Ошибка соединения с сервером');
    }

    _checkStatus(response);

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException('Некорректный JSON в ответе');
    }
  }

  void _checkStatus(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;
    throw ApiException(_messageForStatus(code), statusCode: code);
  }

  String _messageForStatus(int code) {
    switch (code) {
      case 401:
        return 'Ошибка авторизации: ключ неверный';
      case 403:
        return 'Ключ API неверный или отсутствует';
      case 429:
        return 'Слишком много запросов, повторите позже';
      default:
        return 'Сервер вернул ошибку ($code)';
    }
  }

  List<dynamic> _asList(dynamic value) {
    if (value is List) return value;
    throw const ApiException('Неверная структура ответа: ожидался список');
  }
}
