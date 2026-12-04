/// Полная информация о породе кота (данные TheCatAPI).
class Breed {
  const Breed({
    this.id,
    this.name,
    this.description,
    this.temperament,
    this.origin,
    this.lifeSpan,
    this.weightMetric,
  });

  final String? id;
  final String? name;
  final String? description;
  final String? temperament;
  final String? origin;
  final String? lifeSpan;
  final String? weightMetric;

  /// Безопасный разбор: отсутствующие поля и поля неверного типа -> `null`.
  factory Breed.fromJson(Map<String, dynamic> json) {
    return Breed(
      id: _string(json['id']),
      name: _string(json['name']),
      description: _string(json['description']),
      temperament: _string(json['temperament']),
      origin: _string(json['origin']),
      lifeSpan: _string(json['life_span']),
      weightMetric: _weightMetric(json['weight']),
    );
  }

  static String? _string(dynamic value) => value is String ? value : null;

  static String? _weightMetric(dynamic weight) {
    if (weight is! Map) return null;
    return _string(weight['metric']);
  }
}
