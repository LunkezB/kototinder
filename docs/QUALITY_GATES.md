# Quality Gates «Кототиндер»

Объявлены до реализации. Проверяющий повторяет гейты; заявленный, но не воспроизводимый результат не засчитывается.

## Автоматические гейты (порядок прогона)

1. **Форматирование:** `dart format --set-exit-if-changed .` → без изменений.
2. **Анализатор:** `flutter analyze` → 0 замечаний (flutter_lints).
3. **Тесты:** `flutter test` → все зелёные:
   - `AppController`: успешный Like — счётчик 0→1, статус `ready`, новый кот;
   - `AppController`: неудачный Like — счётчик 0→1, статус `error`, `currentCat` сохранён;
   - `AppController`: Retry после неудачного Like — счётчик остаётся 1;
   - `AppController`: повторное нажатие во время загрузки — счётчик не растёт;
   - виджет-тест `Dismissible`: свайп вправо → +1, без исключения «dismissed Dismissible».

   Фактический набор на 2026-12-05 — 61 тест в 5 файлах (`api/cat_api_client_test.dart` 19, `state/app_controller_test.dart` 19, `ui/cat_card_screen_test.dart` 10, `ui/breeds_screen_test.dart` 8, `widget_test.dart` 5); перечисленные кейсы входят в него.
4. **Сборка release (без файла с ключом):**
   `flutter build apk --release --dart-define=CAT_API_KEY=dummy --dart-define=CAT_API_BASE_URL=https://api.thecatapi.com/v1` → успешно.

## Ручные сценарии приёмки

- Свежая установка APK.
- Лайк и дизлайк свайпом и кнопкой.
- Быстрые повторные нажатия.
- Несколько котов подряд.
- Детали с тем же изображением и Back.
- Список пород и детали породы.
- Отключение сети при запуске и посреди работы + повтор.
- Узкий экран.
- Сборка без файла с ключом; неверный/отсутствующий ключ.

**Статус:** не подтверждены. Установка APK на устройство/эмулятор, ручная приёмка и публикация не выполнялись, поэтому ни один сценарий не отмечен пройденным.

## Журнал прогонов

Привязка — HEAD на момент прогона. Плановые команды гейтов 1–4 выше не менялись; в журнале указаны фактические команды прогона. Гейт 1 зафиксирован read-only вариантом (`--output=none`) — файлы не перезаписывались. Прогон гейта 4 в объявленном виде (с `--dart-define=CAT_API_KEY=dummy`, без файла с ключом) отдельно не зафиксирован: фактическая release-сборка выполнена с `--dart-define-from-file=config.json`, ключ в Git не попадает.

| Дата | Commit (HEAD на момент прогона) | Гейт | Фактическая команда | Результат |
|---|---|---|---|---|
| 2026-12-05 | `8260f34` + незакоммиченная правка `android/app/src/main/AndroidManifest.xml` (вошла в `90e013a`) | 1. Форматирование | `dart format --output=none --set-exit-if-changed .` (read-only вариант гейта 1) | 19 файлов, 0 изменений, exit 0 |
| 2026-12-05 | рабочее дерево: `8260f34` + правка манифеста (вошла в `90e013a`) | 2. Анализатор | `flutter analyze` | `No issues found!` (0 замечаний), exit 0 |
| 2026-12-05 | рабочее дерево: `8260f34` + правка манифеста (вошла в `90e013a`) | 3. Тесты | `flutter test` | 61/61 passed, exit 0 |
| 2026-12-05 21:16 MSK | рабочее дерево: `8260f34` + правка манифеста (вошла в `90e013a`) | 4. Release APK | `flutter build apk --release --dart-define-from-file=config.json` | exit 0; `build/app/outputs/flutter-apk/app-release.apk`, 46 882 716 B (44.71 MB), `assembleRelease` ≈ 55 с |
| 2026-12-05 21:16 MSK | тот же APK | Проверка APK (дополнение к гейту 4) | `aapt dump permissions …\app-release.apk`; `aapt2 dump permissions …\app-release.apk` (build-tools 36.1.0) | `uses-permission: name='android.permission.INTERNET'`; package `ru.kototinder.kototinder` → **INTERNET подтверждён в собранном APK** |
| 2026-12-05 ~20:26 MSK | `2bb9144` + незакоммиченные изменения иконки | Debug APK — диагностическая запись, не гейт сдачи | `flutter build apk --debug` | ❌ `Could not GET https://repo.maven.apache.org/maven2/org/jetbrains/kotlin/kotlin-gradle-plugins-bom/2.2.20/kotlin-gradle-plugins-bom-2.2.20.pom`; `[!] Gradle threw an error while downloading artifacts from the network`; `assembleDebug` exit 1 — сетевой сбой окружения (Maven Central / plugins.gradle.org), **не** ошибка Dart-кода; release-гейт 4 пройден отдельно |

## Журнал ревью результата агента

| Найдено | Исправление |
|---|---|
| В release-манифесте отсутствовало `android.permission.INTERNET` — в `android/app/src/main/AndroidManifest.xml` объявления не было (копии в debug/profile на release не влияют). Найдено проверкой собранного APK через `aapt dump permissions` | Добавлено в `main`-манифест — коммит `90e013a`; наличие в APK подтверждено `aapt`/`aapt2` (см. журнал прогонов) |
| В коммит `5cc063e` случайно попал файл-артефакт `NUL` (166 B) | Удалён из индекса и с диска — коммит `ef0ce80` |
| SPEC расходился с кодом: `TabBar` вместо Material 3 `NavigationBar`; упоминались несуществующие `_deckSeq`/`_breedsSeq`; не были описаны `_disposed`, `retryBreeds`, реальное имя `_breedsLoading`, пустое состояние каталога пород | Синхронизировано в этом этапе правкой `docs/SPEC.md` (docs-коммит поверх `90e013a`) |
| После прерванных Gradle-сборок в дереве появлялся untracked `android/.kotlin/` | Правило добавлено в `.gitignore` — коммит `8260f34` |

## История разработки

Документы появились до кода: `3de5a86` (2026-12-04 23:52 MSK) — SPEC и quality gates, затем слайсы реализации. Последовательность коммитов `master` сохранена как есть; ветка одна, тегов нет. Коммит `5cc063e` повторяет сообщение `67321e7`, но фактически добавил только случайный `NUL` (удалён в `ef0ce80`). Служебные ref'ы `refs/cline/checkpoints/*` — технические метки инструмента, коммитами проекта не являются.

| # | Commit | Дата (MSK) | Изменение |
|---|---|---|---|
| 1 | `c52ba5d` | 2026-12-04 20:16 | инициализация проекта Flutter |
| 2 | `3de5a86` | 2026-12-04 23:52 | SPEC + QUALITY_GATES до реализации |
| 3 | `a66e5f3` | 2026-12-05 00:24 | модели `Cat`/`Breed` + `AppConfig` |
| 4 | `2f79947` | 2026-12-05 00:52 | `CatApiClient` + тесты |
| 5 | `915e266` | 2026-12-05 01:34 | `AppController` и состояния |
| 6 | `24958c9` | 2026-12-05 02:00 | каркас приложения и нижняя навигация |
| 7 | `67321e7` | 2026-12-05 02:17 | экран кота, карточка, детали |
| 8 | `5cc063e` | 2026-12-05 02:36 | случайный артефакт `NUL` (удалён в `ef0ce80`) |
| 9 | `2bb9144` | 2026-12-05 20:20 | каталог пород и детали породы |
| 10 | `24e6479` | 2026-12-05 20:35 | иконки (Android mipmap + Windows ICO) |
| 11 | `ef0ce80` | 2026-12-05 20:37 | удаление `NUL` |
| 12 | `8260f34` | 2026-12-05 20:39 | `.gitignore`: `android/.kotlin/` |
| 13 | `90e013a` | 2026-12-05 21:19 | `INTERNET` в `main`-манифесте |
| 14 | `ffdc3d5` | 2026-12-05 21:27 | `docs: синхронизация SPEC и журналов quality gates с реализацией` |
