# Переезд хранения на drift — состояние задачи

План: `docs/plans/2026-11-22-drift-migration.md` (закреплён в git, Task 5 дописан). Полки нет.

## Суть решения

- Прод-код типизирован абстрактными `SongStorage` и `BaseTagStore`; обе фабрики отдают drift-реализации на `appDatabase()`. Prefs/file-реализации (`PrefsSongStorage`, `FileSongStorage`, prefs `TagStore`) остаются в коде как запасной путь, их никто не импортирует.
- `fileName` семантически стал guid (uuid v4, текст); ренейм-цепочка упразднена (`renameSong` удалён из интерфейса, тэги неприкосновенны при смене названия).
- Схема = серверная из клиент-серверного плана: `song`, `playlist`, `playlist_song`, `setting` (drift-классы `SongRows`/`PlaylistRows`/`PlaylistSongRows`/`SettingRows` + `tableName` в единственном числе; датаклассы `SongRow`…).
- `deletedAt` × 3 и `position` — задел под синк, локально не используются.
- Контент хранится сырым телом без шапок; `transpose` — колонка (пишется напрямую в SQLite, парсинга шапок в drift-мире нет).
- `DriftSongStorage.deleteSong` сам чистит связки тэгов и осиротевшие плейлисты (через `DriftTagStore.deleteSong`) — вызывающим чистить тэги не надо.
- Шрифт — глобальная настройка устройства (`setting.fontSize`), per-song `fontSize` из модели уходит (Task 3).
- Сид примера убран: пустая БД — пустой главный экран.
- Веб отрезан (вариант 3); drift через wasm — отдельная задача, если платформа понадобится.
- Тэги = плейлисты: карта `guid → [тэги]`, тэг живёт пока висит на песне, осиротевшие плейлисты чистятся.

## Сделано (коммиты)

- `1c81794` — схема БД (4 таблицы, drift 2.35.4, тесты на `NativeDatabase.memory()`).
- `6b4a034` — синглтон `appDatabase()` (LazyDatabase, `songbook.sqlite`).
- `1238d3d` — `DriftTagStore` (18 тестов), интерфейс без `renameSong`, редактор без ренейм-цепочки.
- `0f6b74e` — `DriftSongStorage`: listSongs (сорт по title lower), writeSong (create = новый guid / update = тот же), deleteSong, `seedIfFirstRun` = legacy-импорт: `.txt` из `songs/` → строки (transpose из шапки, тело чистое), тэги из prefs `tags_data` → плейлисты (переиспользует `DriftTagStore.setTags`), каталог → `songs.imported`, битые файлы пропускаются, повтор — no-dup.
- `07bc049` — `FontSizeStore` (get дефолт 20, set/get upsert) + тест.
- `5c521a6` — `BaseTagStore` (abstract, `factory BaseTagStore() => DriftTagStore(appDatabase())`), prefs `TagStore` и `DriftTagStore` делают `implements BaseTagStore`; фабрика `SongStorage()` → `DriftSongStorage(appDatabase())`; прод-код типизирован `BaseTagStore`; мёртвый `tagStore` редактора удалён; тесты обеих фабрик.
- `e7df489` — `DriftSongStorage.deleteSong` чистит связки и сироту-плейлист; `test/song_environment.dart` (`SongEnvironment`: `seedSong` / `ensureTag` / `addTagToSong`) для сетапов.
- `ad07581` — `TransposeStore.set(id, semitones)` (только сеттер: стартовое транспонирование экран берёт из `song.transpose`) + тест.

## В полёте — Task 3 (циклы TDD по `unit-test`, ревью после каждого)

Осталось:

5. Экран песни: «На полтона выше» → `TransposeStore.set` (параметр `transposeStore:`), `_persist` остаётся обёрткой (`_persistChain` + снекбар).
6. Экран песни: шрифт при открытии из `FontSizeStore` (параметр `fontSizeStore:`, `_fontSize` стартует с `defaultFontSize`, грузится в `initState`).
7. Экран песни: «Увеличить шрифт» → `FontSizeStore.set`.
8. Редактор: шрифт из `FontSizeStore` (новый `song_editor_screen_test.dart`).
9. Экран песни: после редактирования `_transposes.set(id, 0)` — иначе контент сохранится уже транспонированным при старой колонке (параметр `storage:`, прокидывается в редактор).

Механика после циклов:

- home `onDismissed`: убрать `_tags.deleteSong` (лишний после `e7df489`); в `home_screen_test` `_FakeStorage` чистит тэги как настоящий; тест «свайп-удаление песни вычищает тэги» удалить, «мёртвый тэг снимает фильтр» остаётся.
- `models/song.dart`: без `fontSize`/`rawContent`/`withHeaders`; `fromRaw` выкусывает `# font:` (легаси-импорт), не парся; в `song_test` минус 7 шрифтовых/`rawContent` тестов.
- Редактор: `_save` пишет чистое тело, возвращает `Song` без `fontSize`, принимает `fontSizeStore:`.
- Веб: `main.dart` → `kIsWeb ? WebUnsupportedScreen : HomeScreen`; убрать `kIsWeb`-ветку в `_openSearch`; удалить `browser_launcher{,_io,_web}.dart`. Веб-сборка с `NativeDatabase` не слинкуется (`dart:ffi`) — экран это заявка о намерении.
- Сетапы остальных drift-тестов (топ-левел `seedSong`, `seedTags`) → `SongEnvironment`.
- Убрать 3 unused import `tables.dart` (`drift_tag_store.dart`, `drift_song_storage_test.dart`, `drift_tag_store_test.dart`).
- `fontSize: 20` из `_song()` в `song_detail_screen_test`.
- Prefs/file-реализации песен, prefs `TagStore`, `example_song.dart` — остаются (решено).

Финальное переименование (после механики): `tag_store.dart` → `prefs_tag_store.dart` (`TagStore` → `PrefsTagStore`, `tag_store_test` → `prefs_tag_store_test`, 14 × `TagStore.seeded` в тестах экранов), `base_tag_store.dart` → `tag_store.dart` (`BaseTagStore` → `TagStore`, `tag_store_factory_test` → `tag_store_test`); прод-код `BaseTagStore` → `TagStore`. Перемещения — `mv` без индекса. IDE (Android Studio) подключена через MCP: корень проекта — `mobile-app`, переименования — `rename_refactoring`, отчёт — после чистого `get_file_problems`.

## Отдельные заходы (решено)

- FK в схеме: `references(..., onDelete: KeyAction.cascade)` на `playlist_song`, `PRAGMA foreign_keys = ON` в `MigrationStrategy.beforeOpen` (drift сам не выставляет), миграция v1→v2 с пересозданием `playlist_song`, порядок вставок при синке (партиал может приехать раньше родителя). Cascade код не упрощает — осиротевшие плейлисты всё равно чистит приложение; смысл — целостность на уровне БД, ранний фидбэк.
- `examples/dart.md` для скилла `unit-test` (репо `Knopka/ai-skills`): команда `fvm flutter test <файл> --name`, Red/Green под `testWidgets`, `SongEnvironment` как пример фикстуры.

## После — Task 4, 5

- Task 4: механическое переименование `fileName` → `id` по всему пакету (отдельный коммит).
- Task 5: пустой главный экран — без песен нет строки поиска, путь к DeepSeek только через создание пустой песни.

## Грабли среды

- Flutter только через `fvm flutter` (3.47.6, `.fvmrc`); системный 3.41.4 не резолвит зависимости (wakelock_plus).
- build_runner иногда отдаёт протухшую схему после переименований — лечится `fvm dart run build_runner clean` + build.
- drift: колонки int — `integer()`, не `int()`; upsert — `onConflict: DoUpdate(...)`; and-условия — оператор `&`.
- Тесты: `NativeDatabase.memory()`, сетапы низкоуровневые (через `SongEnvironment` — прямые вставки компаньонами), не через методы стора.
- `testWidgets` не прокачивает реальный асинхрон: прод-путь `appDatabase()` (`LazyDatabase` + `NativeDatabase.createInBackground`, изолянт) в виджет-тесте повисает навсегда — сторы в экраны инжектить параметрами на `AppDatabase(NativeDatabase.memory())`; in-memory drift работает (drift на `Future.sync` = микротаски, `await` в теле теста проходит).
- Абстрактная база с безымянной `factory` не расширяется `extends` (`no_generative_constructors_in_superclass`), второй конструктор с тем же именем не объявить — наследники через `implements`.
- Android Studio автоматически кладёт новые файлы в индекс — перед коммитом `git add` по файлам заново.
