/// Конфигурация приложения.
///
/// Значения задаются только на этапе сборки через `--dart-define`
/// (или `--dart-define-from-file=config.json`) и читаются из
/// `String.fromEnvironment`. В рантайме файлы конфигурации не читаются.
abstract final class AppConfig {
  /// Ключ TheCatAPI. Пустая строка, если ключ не передан.
  static const String apiKey = String.fromEnvironment('CAT_API_KEY');

  /// Базовый адрес TheCatAPI (пути `/images/search` и `/breeds` дописываются
  /// к нему без двойных слешей и потери пути).
  static const String baseUrl = String.fromEnvironment(
    'CAT_API_BASE_URL',
    defaultValue: 'https://api.thecatapi.com/v1',
  );
}
