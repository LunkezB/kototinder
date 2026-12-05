# Спецификация «Кототиндер» (ДЗ-1)

- **Траектория:** с агентом (SDD).
- **Статус:** согласована до начала реализации; 2026-12-05 (HEAD `90e013a`) §2 синхронизирован с кодом — границы, решения и AC не менялись.
- **Источник требований:** task.txt (преподаватель).

## 1. Границы

**Входит.** Главный экран со случайным котом (изображение + название породы); лайк/дизлайк свайпом и кнопками; счётчик лайков; детали кота (то же изображение + полная порода, Back); вкладка «Породы» (список + детали: описание и 3–4 характеристики); обработка ошибок с повтором; собственная иконка.

**Не входит.** История/список лайков, авторизация, профиль, пагинация и предзагрузка очереди котов, дисковый кэш, локализация. Дополнительные функции не компенсируют дефекты основных сценариев.

## 2. Архитектура

Слои: `ui` (виджеты) → `state` (`AppController`, `ChangeNotifier`) → `api` (`CatApiClient`, `http`) + `models` (`Cat`, `Breed`).

Стек: runtime — `http`; dev — `flutter_launcher_icons`; изображения — `Image.network` (`loadingBuilder`/`errorBuilder`); состояние — встроенный `ChangeNotifier` + `ListenableBuilder`; JSON — ручной `fromJson`. Без Clean Architecture, DI-фреймворка и кодогенерации.

### Модели
- `Breed`: `id`, `name`, `description`, `temperament`, `origin`, `lifeSpan`, `weightMetric`. `fromJson` «мягкий» (отсутствующее поле → `null`).
- `Cat`: `id`, `url`, `List<Breed> breeds`; `breedName`/`breed` из `breeds.first`, иначе `null`.

### API-контракты
- База: `const String.fromEnvironment('CAT_API_BASE_URL', defaultValue: 'https://api.thecatapi.com/v1')`.
- Ключ: `const String.fromEnvironment('CAT_API_KEY')` → заголовок `x-api-key` (если непустой).
- `GET {base}/images/search?has_breeds=1&limit=1` → первый элемент → `Cat`.
- `GET {base}/breeds` → `List<Breed>`.
- URL: `Uri.parse(base.endsWith('/') ? base : '$base/').resolve('images/search' | 'breeds')` — без двойных слешей и потери пути.
- Таймаут 10 с на запрос; TLS не отключается; HTTP не используется.

### Состояние — `AppController`
`DeckStatus { initial, loading, ready, error }`.

- Колода: `_deckStatus`, `_currentCat` (последний успешный; **не стирается** при ошибке), `_catError` (отдельно от данных), `_likeCount`, `_disposed` (флаг уничтожения контроллера).
- Каталог: `_breeds`, `_breedsLoading`, `_breedsLoaded`, `_breedsError`.

Инварианты:
1. `like()`/`dislike()` разрешены только при `ready` (блок на initial/loading/error).
2. `like()`: `_likeCount++` синхронно до любого `await`, затем переход.
3. `_beginTransition()`: `_deckStatus = loading` **до** `notifyListeners()`.
4. Ошибка загрузки → `_catError` + статус `error`; `_currentCat` не трогаем.
5. `retryCat()` = только сеть (без инкремента счётчика).
6. `loadBreeds()` защищён `_breedsLoading || _breedsLoaded` (идемпотентен), вызывается лениво при первом открытии вкладки; `retryBreeds()` — повторный `loadBreeds()` после `_breedsError`.
7. Рендер области карточки — по `_deckStatus`, не по `currentCat != null` (loading → спиннер, error → retry, ready → карточка).
8. `_disposed`: все асинхронные ветки (`_fetchNextCat`, `loadBreeds`, `init`) проверяют флаг перед мутацией состояния и `notifyListeners()`; `dispose()` выставляет флаг — «notify after dispose» невозможен.
9. `init()` стартует только из `initial` (повторный вызов — no-op); `retryCat()` — только из `error`.

Токенов поколений (`_deckSeq`/`_breedsSeq`) нет: переход разрешён только из `ready`, retry — только из `error`, старт — только из `initial`, поэтому устаревший ответ не может применить переход повторно; гонки закрывают статус-гарды (п. 1, 9) и `_disposed` (п. 8).

### Свайп
`Dismissible(key: ValueKey(cat.id), direction: DismissDirection.horizontal)`, действие в `onDismissed` (после завершения анимации): `startToEnd` → like, `endToStart` → dislike. Кнопки вызывают те же методы. Запасной вариант при проблемах — `GestureDetector` + `AnimationController`.

### Навигация
`HomeShell` (Material 3 `NavigationBar` «Кот»/«Породы», `IndexedStack`) → `CatDetailsScreen(cat)`, `BreedDetailsScreen(breed)` через `MaterialPageRoute`. `TabBar`/`TabController` не используются: на иконке вкладки — `Semantics(identifier: 'breeds_tab')`, `loadBreeds()` вызывается при первом переключении на вкладку, `IndexedStack` сохраняет состояние обеих вкладок. Контроллер живёт над `Navigator`, поэтому Back не меняет кота и не сбрасывает счётчик.

### Ошибки
Ошибка → понятное сообщение + `retry_button` (без текста исключения). Общий виджет `ErrorView` (иконка, сообщение, кнопка «Повторить» с `Semantics(identifier: 'retry_button')`) используется и для колоды, и для каталога пород. Тексты формируются в `CatApiClient`/`_friendlyMessage`: `Нет соединения с сервером`, `Ошибка соединения с сервером`, `Сервер долго не отвечает (таймаут)`, 401 `Ошибка авторизации: ключ неверный`, 403 `Ключ API неверный или отсутствует`, 429 `Слишком много запросов, повторите позже`, `Сервер вернул ошибку (N)`, `Некорректный JSON в ответе`, `Неверная структура ответа: ожидался список`/`элемент не объект`, `Пустой ответ: коты не найдены`, `Cat: отсутствует или пуст "id"/"url"`; любое другое исключение → `Не удалось загрузить данные. Повторите попытку.`
Данные (не ошибка): кот без породы → «Без породы»; отсутствуют поля породы → «—»; картинка не загрузилась → `errorBuilder`-плейсхолдер. Кнопки во всех случаях работают.

### Каталог пород (UI-состояния)
`BreedsScreen` рендерит по порядку: `breedsLoading` → спиннер; `breedsError` → `ErrorView` с `retryBreeds`; `breeds.isEmpty` → «Пород не найдено»; иначе `ListView.separated` (название `?? '—'`, тап → `BreedDetailsScreen`). Загрузка стартует при первом переключении на вкладку; повторное открытие вкладки и возврат из деталей ничего не перезагружают (`_breedsLoaded` + `IndexedStack`).

### Согласованность
Один экземпляр `Cat` (id + url + breeds) — единый источник для карточки, названия породы и деталей. Счётчик меняется только в `like()`, синхронно, под guard'ом. Одно действие = один переход + максимум один лайк.

### Конфигурация и сборка
`AppConfig` читает значения только из `String.fromEnvironment`; передаются `--dart-define=CAT_API_KEY=…` либо файлом `--dart-define-from-file=config.json`. Образец с плейсхолдером — `config.example.json` (`PASTE_YOUR_KEY_HERE`); реальный `config.json` в `.gitignore`, ключа в репозитории нет. В рантайме файлы конфигурации не читаются.

### Артефакты платформ
Android: в `android/app/src/main/AndroidManifest.xml` объявлено `<uses-permission android:name="android.permission.INTERNET"/>` — release собирается из `main`-манифеста, копии в debug/profile на него не влияют. Иконка — `flutter_launcher_icons`: legacy `mipmap-*` 48–192 px и `windows/runner/resources/app_icon.ico` 256×256; adaptive-иконки не настраивались.

## 3. Критерии приёмки

- **AC1.** Главный экран показывает случайного кота и название породы; без породы — «Без породы».
- **AC2.** Лайк кнопкой и свайпом вправо: счётчик **+1 ровно один раз**, затем новый кот; быстрые повторные нажатия/свайпы → не более одного лайка и одного перехода.
- **AC3.** Дизлайк кнопкой и свайпом влево: новый кот, счётчик не меняется; та же защита от повторов.
- **AC4.** Карточка, порода и детали — один кот (`id`/`url`/порода совпадают); Back → тот же кот, счётчик не сброшен.
- **AC5.** Вкладка «Породы» → список; тап → описание + 3–4 характеристики.
- **AC6.** Каждое состояние ошибки (нет сети на старте/в работе, таймаут, 401/403/429/5xx, некорректный JSON, пустой массив, нет `url`) → понятное сообщение + `retry_button`; без падения и текста исключения; счётчик и породы сохранены.
- **AC7.** Retry после неудачного Like не увеличивает счётчик повторно.
- **AC8.** Первичная загрузка и загрузка следующего кота блокируют Like/Dislike; загрузка пород защищена от дублей.
- **AC9.** После ошибки получения следующего кота старый кот не показывается как новый; после retry появляется свежий кот.
- **AC10.** Кот без породы — валидные данные (без retry); отсутствующие поля породы — «—»; не загрузившаяся картинка — плейсхолдер; кнопки работают.
- **AC11.** Присутствуют `Semantics(identifier:)` + `Key`: `cat_card`, `cat_breed_name`, `like_button`, `dislike_button`, `like_counter` (текст содержит число), `breeds_tab`, `retry_button`.
- **AC12.** Без/с неверным ключом — понятное сообщение, без падения; без отключения TLS и перехода на HTTP; базовый URL с/без хвостового `/` и с подпутём работает для обоих endpoint'ов.
- **AC13.** `dart format .` и `flutter analyze` (flutter_lints) без замечаний; нет необоснованных `!`; нет мёртвого кода и «запасных» абстракций; ключ через `--dart-define`, в Git его нет.

## 4. Журнал решений

| Дата | Решение | Причина |
|---|---|---|
| 04.12.2026 | `http` (не dio), `Image.network` (не CachedNetworkImage) | минимальный стек, без лишних зависимостей |
| 04.12.2026 | `ChangeNotifier` + `ListenableBuilder` | встроено во Flutter, без внешнего state-пакета |
| 04.12.2026 | `DeckStatus` enum; `_currentCat` не стирается при ошибке | разделить данные и ошибку; не показывать старого кота как нового |
| 04.12.2026 | Счётчик оптимистичный; `retryCat()` без инкремента | одно действие = один лайк |
| 04.12.2026 | `Dismissible` с действием в `onDismissed` | анимация завершается до смены состояния |
| 04.12.2026 | Ручной `fromJson` | без build_runner, меньше движущихся частей |
| 05.12.2026 | Material 3 `NavigationBar` вместо `TabBar` | нижняя навигация без `TabController` и `DefaultTabController`; меньше состояния на экране |
| 05.12.2026 | Токены поколений (`_deckSeq`/`_breedsSeq`) не вводились | переходы разрешены только из `ready`/`error`/`initial`, устаревший ответ отсекается статус-гардами и `_disposed` |
| 05.12.2026 | `uses-permission INTERNET` в `main`-манифесте | без него release-сборка не имеет доступа к сети (debug-манифест на release не влияет) |
| 05.12.2026 | Конфигурация через `--dart-define`/`--dart-define-from-file` + `config.example.json` | ключ передаётся только на сборке и не попадает в Git |

