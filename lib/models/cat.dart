import 'breed.dart';

/// Изображение кота вместе с информацией о породах.
///
/// Инвариант согласованности: карточка, название породы и детали всегда
/// берут данные из одного экземпляра [Cat] (один `id` + `url` + `breeds`).
class Cat {
  const Cat({
    required this.id,
    required this.url,
    this.breeds = const <Breed>[],
  });

  final String id;
  final String url;
  final List<Breed> breeds;

  /// Название первой породы, либо `null` у кота без породы.
  String? get breedName => breeds.isEmpty ? null : breeds.first.name;

  /// Первая порода, либо `null` у кота без породы.
  Breed? get breed => breeds.isEmpty ? null : breeds.first;

  /// Безопасный разбор. Кот без породы (`breeds` пуст) остаётся валидным.
  ///
  /// Отсутствующий или пустой `id`/`url` — ошибка данных: бросаем
  /// [FormatException], а не создаём некорректную модель.
  factory Cat.fromJson(Map<String, dynamic> json) {
    final id = _string(json['id']);
    final url = _string(json['url']);
    if (id == null || id.isEmpty) {
      throw const FormatException('Cat: отсутствует или пуст "id"');
    }
    if (url == null || url.isEmpty) {
      throw const FormatException('Cat: отсутствует или пуст "url"');
    }
    return Cat(id: id, url: url, breeds: _parseBreeds(json['breeds']));
  }

  static String? _string(dynamic value) => value is String ? value : null;

  static List<Breed> _parseBreeds(dynamic value) {
    if (value is! List) return const <Breed>[];
    return value
        .whereType<Map<String, dynamic>>()
        .map(Breed.fromJson)
        .toList(growable: false);
  }
}
