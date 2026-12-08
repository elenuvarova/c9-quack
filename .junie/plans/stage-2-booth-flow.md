---
sessionId: session-261208-102549-1r4z
---

# Requirements

### Overview & Goals

Этап 2 из утверждённого плана (`docs/plan.ru.md`, T8–T13): из серого прототипа получается полная игра для стенда. Плюс две правки, о которых ты попросила: утка и «не только жуки».

Что должно получиться:
- заставка, где играет бот → партия → страница журнала → ввод имени (если счёт в десятке) → таблица → снова заставка;
- рекорды хранятся в файле и переживают перезапуск, сеть не нужна;
- таблица на втором мониторе, если он есть; если нет, она внутри заставки;
- меню оператора по удержанию Esc;
- прогон на 1000 партий подряд без утечек;
- вместо части жуков летают шутки программистов;
- утка рисуется из картинки-наброска, а не из кругов.

**Два факта, которые важно знать до старта:**
- **Остановку 13 декабря пропускаем по твоему решению.** Запишу это в `AI_SHOWCASE.md` и `docs/handoff.md`. Лист `docs/playtest.md` остаётся в силе: проверку можно провести 13 декабря уже на более полной сборке. Если игра окажется скучной, часть экранов придётся переделать.
- **У Junie нет подключения к PixelLab.** Оно настроено только у Claude (в Air). Ключ из чужих настроек я брать не буду. Поэтому место под картинку утки делаю в любом случае, а сам набросок появится одним из двух способов: ты подключаешь PixelLab к Junie, или запускаешь готовый запрос через Claude в Air и кладёшь файл в папку. До этого на экране остаётся нынешняя утка из фигур.

### Scope

#### In Scope
- T8 таблица рекордов и её файл.
- T9 все экраны и правила переходов между ними.
- T10 бот и заставка.
- T11 окно таблицы на втором экране.
- T12 меню оператора, `user://booth.cfg`, `docs/booth-guide.md`.
- T13 прогон на устойчивость, `tools/soak.sh`.
- Шутки программистов среди багов; в коде моль (`Kind.MOTH`) становится багом (`Kind.BUG`).
- Место под спрайт утки и набросок PixelLab с пометкой «набросок, не финал».
- После каждой задачи: коммит в `proto/greybox`, строка в `AI_SHOWCASE.md`, правка `docs/handoff.md`.

#### Out of Scope
- T14 (веб-адрес, DNS, Coolify): нужно твоё отдельное «да».
- Слияние в `main` и отправка на GitHub.
- Звук. Его ещё нет, поэтому «первое нажатие в вебе включает звук» делать не из чего; громкость в меню оператора сохраняется и начнёт работать, когда появится звук.
- Финальная графика и новая палитра. Голубая остаётся временной.
- Проверка на настоящем втором мониторе: его сейчас нет. Окно проверю только принудительным запуском на одном экране.
- Сама проверка 13 декабря с людьми.

### User Stories
- Как посетитель стенда, я вижу, как утка сама играет на заставке, и за пять секунд понимаю, что делать.
- Как игрок, после партии я вижу свой счёт, ввожу три буквы стрелками и нахожу себя в таблице.
- Как оператор стенда, я держу Esc две секунды и могу сбросить таблицу, поменять длину партии и включить режим «нажал — держит».
- Как Елена, я хочу, чтобы игра работала весь день без перезапуска.

### Functional Requirements

**Баги-шутки**
- Съедобные баги бывают четырёх видов: жук, красная волнистая линия, `NULL`, потерянная точка с запятой.
- Вид не влияет на правила: цена и скорость по-прежнему зависят от размера.
- Первый баг партии и все баги в первые 8 секунд всегда жуки, чтобы новичок сначала понял правило.
- Доли видов лежат в `data/tuning.tres` (стартово 55 / 15 / 15 / 15).
- Сбитый баг любого вида лежит на «земле», перевёрнут и дёргается; летящий имеет тень и крылышки.
- Бабочка, курсор и уведомление не меняются.

**Утка**
- Если есть файл `assets/sprites/sketch/duck.png`, утка рисуется из него: смотрит туда, куда идёт, надувается при заряде, мигает после потери жизни.
- Если файла нет, рисуется нынешняя утка из фигур, игра не падает.
- Картинка рисуется крупнее круга столкновений (в 2,6 раза от радиуса), правила при этом не меняются.
- Набросок записан в `assets/ASSETS.md` как временный; в `docs/handoff.md` стоит пункт «удалить перед подачей».
- Лист с вариантами я открываю тебе в «Просмотре» командой `open`, раз прошлый лист у тебя не открылся.

**Рекорды (T8)**
- Сортировка по убыванию счёта; при равенстве выше тот, кто раньше.
- Имя всегда три буквы A–Z.
- Не больше 100 записей.
- Пустой, испорченный или недоступный файл даёт пустую таблицу, игра не падает.
- Запись через временный файл и переименование.

**Экраны (T9)**
- ATTRACT → PLAY → RESULT → NAME → BOARD → ATTRACT.
- NAME показывается, только если счёт входит в сегодняшнюю десятку и он больше нуля.
- Партия, оконченная простоем (`idle`), сразу возвращает на заставку: игрок ушёл.
- RESULT и BOARD листаются сами через 6 с, кнопка пропускает; первую секунду RESULT кнопка не действует.
- 15 с без ввода на NAME: счёт сохраняется под теми буквами, что на экране.
- Каждая партия получает новый `Run` и новую арену; после возврата на заставку от прошлой партии не остаётся узлов.
- Страница журнала показывает съеденных багов «приклеенными» (до 40 штук, дальше «+N more»), счёт и причину конца.

**Заставка и бот (T10)**
- На заставке бот играет настоящие партии; поверх название и «PRESS ●».
- Партии бота не попадают ни в журнал партий, ни в таблицу.
- `--demo` заменяет игрока ботом на всех экранах (для записи кадров).

**Второй экран (T11)**
- Два экрана и не веб: таблица в отдельном окне (десятка за сегодня, лучший за всё время, счёт текущего игрока вживую).
- Один экран, веб, или монитор выдернули на ходу: таблица показывается внутри заставки каждые 12 с.

**Меню оператора (T12)**
- Esc 2 с открывает меню с любого экрана; стрелки и кнопка управляют.
- Пункты: сброс таблицы (с подтверждением), громкость, экран для таблицы, потолок партии (90/120/150/180 с), режим «нажал — держит».
- Настройки живут в `user://booth.cfg`; испорченный файл даёт значения по умолчанию.
- После закрытия игра возвращается на заставку.

**Устойчивость (T13)**
- Тест: 1000 партий подряд, число узлов и объектов после первой и тысячной совпадает.
- `tools/soak.sh` пишет в `user://soak.log` каждые 100 партий: число объектов, узлов, память, худшее время кадра.
- Прогон не трогает настоящие `sessions.csv` и `scores.json`.

### Non-Functional Requirements
- Только GDScript, Godot 4.7.2, холст 320×180.
- Сначала тест, потом код; все числа баланса и времени экранов в `Tuning`.
- Текст в игре и документах на английском.
- Весь набор тестов остаётся быстрым: тест на 1000 партий укладывается в 90 с.

# Technical Design

### Current Implementation
- `scripts/core/run.gd` (`Run`): вся партия без узлов, `step(dt, move, quack_held)`, сигналы `bug_eaten`, `life_lost`, `finished`.
- `scripts/core/drifter_state.gd`: `enum Kind { MOTH, FEATURE, CURSOR, NOTIFICATION }`; `drift_spawner.gd` выбирает вид и размер одним генератором с зерном.
- `scripts/game/arena.gd` (`Arena`): каждый физический кадр зовёт `input_source.call()` и `run.step`, рисует всё фигурами (`_draw_duck`, `_draw_beetle`).
- `scripts/app/main.gd` (`Main`): три экрана `TITLE / PLAY / SCORE` в одном файле, один постоянный узел `Arena` из `scenes/main.tscn`, журнал партий через `SessionLog`.
- `scripts/app/demo_pilot.gd`: скриптовый автопилот для `--demo`.
- Зависимости в тестах подменяются через поля (`m.session_log_path`, `m.input_source`), автозагрузок в `project.godot` нет.
- Состояние: ветка `proto/greybox`, дерево чистое, по `docs/handoff.md` 80/80 тестов.

### Key Decisions
- **Правила экранов живут отдельно, без узлов** (`BoothFlow`), по образцу `Run`. Ты попросила выбрать лучший вариант: этот проверяется тестами целиком и позволяет гонять 1000 партий на ускорении. Экраны в `scripts/ui/` только рисуют.
- **Без автозагрузок.** В плане `scores.gd` и `booth.gd` помечены как autoload, но я делаю их обычными объектами, которые создаёт `Main`. Так тесты подставляют свои пути к файлам, как уже сделано с `session_log_path`, и нет глобального состояния. Имена файлов из плана сохраняю.
- **Вид бага — отдельное поле `look`, а не новый `Kind`.** Правила не меняются. Вид выбирает отдельный генератор с тем же зерном, поэтому прежние последовательности появления не сдвигаются и старые тесты остаются в силе.
- **`Kind.MOTH` → `Kind.BUG`, `moth_*` → `bug_*`** отдельным коммитом-переименованием до добавления видов. В `data/tuning.tres` этих полей нет, файл не ломается.
- **Бот отдаёт тот же словарь, что и клавиатура:** `{"move", "quack"}`, а не `quack_held` из плана. Тогда он подключается к `Arena.input_source` без переходников.
- **Времена экранов лежат в `Tuning`** (новая группа `Booth`), потолок партии из меню оператора накладывается на копию `Tuning`.
- **Партия по простою идёт сразу на заставку**, минуя RESULT и BOARD.
- **Картинка утки крупнее круга столкновений** (константа рисования в `Arena`, как `FLY_HEIGHT`), баланс не трогаю.
- **PixelLab только через доступный инструмент.** Если в сессии его нет, ключи из настроек Claude не беру; остаётся готовый запрос и пустое место под файл.

### Proposed Changes

**Баги.** Переименование по `scripts/` и `tests/`. `DriftSpawner` получает второй генератор `_look_rng` и ставит `d.look`; первый баг и все баги до `opening_time` — `BEETLE`. В `Arena` `_draw_drifter` для `Kind.BUG` разводит по `look`: существующий `_draw_beetle`, новые `_draw_squiggle`, `_draw_null_tag`, `_draw_semicolon`; общие крылышки `Palette.BUG_WING` в полёте и общий «лежит перевёрнутый» вид. `Run` копит список съеденного для журнала.

**Утка.** `Arena._ready` один раз проверяет `ResourceLoader.exists` и запоминает текстуру. `_draw_duck` при наличии текстуры рисует её через `draw_set_transform(at, 0, Vector2(_facing, 1))` и `draw_texture_rect`; иначе идёт нынешний код фигурами. Набросок: 8 вариантов 32×32 (вид сбоку, вправо, очки, худи, невозмутимая морда, толстый контур, прозрачный фон) в `docs/img/probe-2/`, лист через `tools/contact_sheet.gd`, выбранный копируется в `assets/sprites/sketch/duck.png`.

**Рекорды.** `ScoreTable` — чистые данные и правила. `Scores` читает и пишет файл: запись в `path + ".tmp"`, затем `DirAccess.rename_absolute`; любая ошибка даёт `push_warning`, таблица остаётся в памяти.

**Экраны.** `Main` становится сборщиком: создаёт `Scores`, `BoothFlow`, `Booth`, слушает `flow.screen_changed`. На ATTRACT и PLAY создаёт новую `Arena` из `scenes/game/arena.tscn` и освобождает старую через `queue_free`. По `arena.run_finished` в PLAY пишет строку `SessionLog` и зовёт `flow.run_finished`. По `flow.name_confirmed` зовёт `scores.submit` и кладёт место в `flow.last_rank`. Постоянный узел `Arena` и `Overlay` в `scenes/main.tscn` заменяются на пустой `ArenaSlot` и узлы экранов. Логика «кнопка, зажатая при входе, не считается» и секунда блокировки переезжают из `Main` в `BoothFlow`.

**Бот и заставка.** `DuckBot` решает по состоянию `Run`: идти к ближайшему сбитому багу; коротко крякнуть, если летящий баг в радиусе тапа; заряжать, если подлетают несколько багов и рядом нет бабочки; уходить вбок от курсора и не наступать на сбитую бабочку. На заставке `Main` запускает арену с ботом и перезапускает её по окончании. `DemoPilot` и его файл удаляются; `--demo` включает `use_bot_player()`: бот в партии, тап кнопкой раз в полсекунды на остальных экранах.

**Второй экран.** `Booth` раз в секунду сверяет `DisplayServer.get_screen_count()` и открывает или закрывает `Window` с узлом `Leaderboard` (масштаб содержимого 320×180, целочисленный). В `project.godot` добавляется `display/window/subwindows/embed_subwindows=false`, иначе окно не станет настоящим. `Attract` показывает таблицу внутри себя только в режиме `INLINE`. Флаг `-- --board-window` открывает окно на единственном экране для проверки глазами.

**Меню оператора.** В `Controls.KEYS` и `PAD_BUTTONS` добавляется действие `operator` (Esc, без кнопки геймпада). `Booth` считает удержание 2 с и открывает `OperatorMenu`; пока меню открыто, `Main` не тикает поток и арену. `HoldToggle` оборачивает кнопку игрока только в PLAY и сбрасывается, когда заряд закончился (кряк или писк).

**Устойчивость.** `--soak` включает бота-игрока, пути `user://soak-sessions.csv` и `user://soak-scores.json`, запись в `user://soak.log` через `Performance.get_monitor` (`OBJECT_COUNT`, `OBJECT_NODE_COUNT`, `OBJECT_ORPHAN_NODE_COUNT`, `MEMORY_STATIC`). `tools/soak.sh fast` — без окна, `Engine.time_scale` 16 и поднятый `max_physics_steps_per_frame`; `tools/soak.sh long` — с окном, обычная скорость, 2 часа.

### Data Models / Contracts

```gdscript

# scripts/core/drifter_state.gd

enum Kind { BUG, FEATURE, CURSOR, NOTIFICATION }
enum Look { BEETLE, SQUIGGLE, NULL_TAG, SEMICOLON }
var look: Look = Look.BEETLE

# scripts/core/tuning.gd

@export var bug_look_weights: PackedInt32Array = PackedInt32Array([55, 15, 15, 15])
@export_group("Booth")
@export var screen_idle_limit: float = 15.0
@export var result_time: float = 6.0
@export var result_lock: float = 1.0
@export var board_time: float = 6.0
@export var attract_board_every: float = 12.0
@export var attract_board_time: float = 5.0

# scripts/core/run.gd

var eaten: Array[Dictionary] = []   # {"look": int, "size": int}, in eating order

# scripts/core/score_table.gd

class_name ScoreTable extends RefCounted
const MAX_ENTRIES := 100
func submit(name: String, score: int, unix_time: int) -> int      # place, from 1
func top(n: int, since_unix := 0) -> Array[Dictionary]            # {"name", "score", "time"}
func qualifies(score: int, n := 10, since_unix := 0) -> bool      # false for score 0
func clear() -> void
func to_json() -> String
static func from_json(text: String) -> ScoreTable
static func clean_name(raw: String) -> String                     # three letters A-Z
static func day_start(unix_time: int, bias_minutes: int) -> int   # local midnight

# scripts/app/scores.gd

class_name Scores extends RefCounted
signal changed
var path := "user://scores.json"
var table: ScoreTable
func load_table() -> void
func submit(name: String, score: int) -> int
func reset() -> void
func today_start() -> int

# scripts/core/name_picker.gd

class_name NamePicker extends RefCounted
var slot := 0
func tick(dt: float, move: Vector2, pressed: bool) -> bool   # true when confirmed
func name() -> String

# scripts/core/booth_flow.gd

class_name BoothFlow extends RefCounted
enum Screen { ATTRACT, PLAY, RESULT, NAME, BOARD }
signal screen_changed(screen: Screen)
signal name_confirmed(name: String, score: int)
var screen: Screen
var screen_time: float
var last_score: int
var last_cause: StringName
var last_rank: int            # 0 = not on the board
var picker: NamePicker
func _init(tuning: Tuning, table: ScoreTable) -> void
func tick(dt: float, input: Dictionary) -> void               # {"move": Vector2, "quack": bool}
func run_finished(score: int, cause: StringName, today_start: int) -> void
func to_attract() -> void

# scripts/core/duck_bot.gd

class_name DuckBot extends RefCounted
func decide(run: Run) -> Dictionary                           # {"move": Vector2, "quack": bool}

# scripts/core/hold_toggle.gd

class_name HoldToggle extends RefCounted
func filter(pressed: bool, is_charging: bool) -> bool

# scripts/app/booth_config.gd

class_name BoothConfig extends RefCounted
var volume := 8            # 0..10
var board_screen := -1     # -1 = auto
var run_cap := 150.0
var toggle_hold := false
static func load_from(path: String) -> BoothConfig
func save_to(path: String) -> void

# scripts/app/booth.gd

class_name Booth extends Node
enum BoardMode { WINDOW, INLINE }
static func board_mode(screen_count: int, is_web: bool) -> BoardMode
```

Переходы `BoothFlow`:

| Откуда | Событие | Куда |
|---|---|---|
| ATTRACT | нажатие кнопки | PLAY |
| PLAY | `run_finished`, причина `idle` | ATTRACT |
| PLAY | `run_finished`, другая причина | RESULT |
| RESULT | кнопка после `result_lock` или прошло `result_time` | NAME, если `qualifies`; иначе BOARD |
| NAME | имя подтверждено или `screen_idle_limit` без ввода | BOARD (`name_confirmed`) |
| BOARD | кнопка или прошло `board_time` | ATTRACT |

### File Structure

```
scripts/core/score_table.gd      new
scripts/core/booth_flow.gd       new
scripts/core/name_picker.gd      new
scripts/core/duck_bot.gd         new
scripts/core/hold_toggle.gd      new
scripts/core/drifter_state.gd    Kind.BUG, Look
scripts/core/drift_spawner.gd    look choice
scripts/core/run.gd              eaten list, rename
scripts/core/tuning.gd           bug_* rename, bug_look_weights, Booth group
scripts/app/main.gd              rewritten as the composition root
scripts/app/scores.gd            new
scripts/app/booth.gd             new
scripts/app/booth_config.gd      new
scripts/app/operator_menu.gd     new (menu state, no drawing)
scripts/app/controls.gd          operator action
scripts/app/demo_pilot.gd        removed
scripts/game/arena.gd            bug looks, duck sprite slot
scripts/ui/attract.gd            new
scripts/ui/result_logbook.gd     new
scripts/ui/name_entry.gd         new
scripts/ui/leaderboard.gd        new
scripts/ui/operator_menu_view.gd new
scenes/main.tscn                 ArenaSlot + screen nodes
project.godot                    embed_subwindows=false
assets/sprites/sketch/duck.png   temporary PixelLab sketch
assets/ASSETS.md                 sketch row
docs/img/probe-2/                duck candidates, sheet, README with the prompt
docs/booth-guide.md              new
tools/soak.sh                    new
tests/core/test_score_table.gd, test_booth_flow.gd, test_name_picker.gd,
           test_duck_bot.gd, test_hold_toggle.gd          new
tests/app/test_scores.gd, test_booth.gd, test_booth_config.gd,
          test_operator_menu.gd                            new
tests/soak/test_soak.gd                                    new
tests/app/test_main.gd, tests/game/test_arena.gd,
tests/core/test_run.gd, test_drift_spawner.gd              updated
docs/design.md, docs/handoff.md, README.md, AI_SHOWCASE.md updated
```

### Architecture Diagram

`Main` собирает всё вместе. Ввод (клавиатура или бот) идёт в `BoothFlow` и в `Arena`. `BoothFlow` решает, какой экран показан, и сообщает `Main`. Экраны в `scripts/ui/` читают `BoothFlow` и `ScoreTable` и только рисуют. `Scores` и `BoothConfig` работают с файлами.

```mermaid
graph TD
  Controls --> Main
  DuckBot --> Main
  Main --> BoothFlow
  Main --> Arena
  Arena --> Run
  BoothFlow --> NamePicker
  BoothFlow --> ScoreTable
  Main --> Views[Attract, ResultLogbook, NameEntry, Leaderboard]
  Main --> Scores
  Scores --> ScoreTable
  Scores --> ScoresFile[(scores.json)]
  Main --> Booth
  Booth --> BoardWindow[Board window]
  Booth --> OperatorMenu
  Booth --> BoothConfig
  BoothConfig --> CfgFile[(booth.cfg)]
```

### Risks
- **Нет доступа к PixelLab у Junie.** Тогда этап 2 оставляет место под файл и готовый запрос, утка остаётся из фигур. Остальные этапы от этого не зависят.
- **Набросок 32×32 рисуется в размерах 18–39 px**, то есть с дробным масштабом; пиксели будут неровными. Для временной картинки это допустимо, финальный спрайт получит свои размеры.
- **Шутки могут ухудшить понятность за 5 секунд.** Смягчение: первые 8 секунд только жуки, доля шуток меняется в `tuning.tres` (нули возвращают одних жуков).
- **Надпись `NULL` шире круга столкновений** у мелкого размера. Смотрю на кадрах; если мешает, мелкий `NULL` получает укороченную метку.
- **Многодневный стенд и предел в 100 записей.** Старые высокие счета могут вытеснять сегодняшние низкие. В `docs/booth-guide.md` будет правило: сбрасывать таблицу в начале дня.
- **Второе окно на macOS не проверено на настоящем мониторе.** Код и переключение `WINDOW`/`INLINE` покрыты тестом, вид окна проверяется флагом `--board-window`; честный пробел остаётся в `handoff.md`.
- **Переименование не должно менять поведение.** Оно идёт отдельным коммитом, набор тестов до и после зелёный.
- **`queue_free` срабатывает в конце кадра.** Тесты на утечки ждут кадр перед подсчётом узлов.
- **Двухчасовой прогон дольше одной команды.** Запускаю в фоне в конце; если сессия закроется раньше, записываю это как несделанное.

# Testing

### Validation Approach
- Каждая задача начинается с теста GdUnit4, который сначала падает по нужной причине; потом код; потом весь набор через `tools/test.sh`.
- После этапов с изменениями на экране записываю кадры: `godot --path . --write-movie <scratch>/f.png --fixed-fps 30 --quit-after 1800 -- --demo`, смотрю увеличенные кадры каждого экрана.
- В конце `tools/export.sh web` и `tools/export.sh macos`.

### Key Scenarios
- **Баги:** одно зерно даёт ту же последовательность видов, размеров и мест, что и до правки (кроме поля `look`); на 500 появлениях встречаются все четыре вида; первый баг и баги первых 8 секунд — жуки; нулевые доли шуток дают только жуков; `Run.eaten` растёт на каждый съеденный баг.
- **Утка:** арена запускается и без файла наброска; размер рисунка считается из радиуса и заряда.
- **`ScoreTable`:** порядок по убыванию, при равенстве раньше ранний; имя `"ab1"` → три буквы A–Z; мусор и пустая строка → пустая таблица; 101-я запись обрезается; `top(n, since)` отсекает вчерашние; `qualifies(0)` → false; `day_start` для двух часовых поясов.
- **`Scores`:** сохранил, загрузил новым объектом — записи на месте; недоступный путь не роняет игру; после записи нет файла `.tmp`.
- **`BoothFlow`:** каждая строка таблицы переходов; кнопка, зажатая при входе на экран, не считается; первая секунда RESULT глуха к кнопке; `idle` ведёт сразу на ATTRACT; счёт вне десятки пропускает NAME; простой на NAME сохраняет счёт.
- **`NamePicker`:** вверх A→B, вниз A→Z, вправо меняет ячейку, кнопка на третьей ячейке подтверждает.
- **`Main`:** полный круг ATTRACT → … → ATTRACT; после круга число узлов такое же, как до него; партия бота на заставке не пишет в `sessions.csv` и в таблицу; `--demo` доходит до PLAY и дальше до BOARD.
- **`DuckBot`:** идёт к сбитому багу; крякает под летящим; уходит от курсора; одно зерно — одна партия; доигрывает партию со счётом больше нуля.
- **`Booth`:** `board_mode(1, false)` и `board_mode(2, true)` → `INLINE`, `board_mode(2, false)` → `WINDOW`; смена числа экранов на ходу переключает режим.
- **Меню оператора:** сброс требует двух нажатий; потолок партии попадает в `tuning.run_time_cap` новой партии; настройки переживают сохранение и загрузку.
- **`HoldToggle`:** нажал — держит, нажал снова — отпустил; сброс после писка.
- **Устойчивость:** 1000 партий через `Main` с ботом (короткий потолок партии и крупный шаг времени), счётчики узлов и объектов после 1-й и 1000-й равны.

### Edge Cases
- Файл `scores.json` или `booth.cfg` пустой, с мусором, только для чтения.
- Счёт равен десятому в таблице: в десятку не входит.
- Монитор выдернули, пока открыто окно таблицы.
- Esc удержан во время партии: партия брошена, в журнал партий не пишется.
- Уведомление «Got a min?» на кадрах: в прошлый раз не попалось, ищу его на записи уровня 4.

### Test Changes
- `tests/app/test_main.gd`: переписывается под `BoothFlow.Screen`; `test_demo_pilot_starts_and_plays` становится тестом бота-игрока.
- `tests/core/test_drift_spawner.gd`, `test_run.gd`, `tests/game/test_arena.gd`: переименование `MOTH` → `BUG` и новые тесты видов.
- Новые файлы тестов перечислены в Technical Design → File Structure.
- Не проверяется автоматически: вид окна на втором мониторе, двухчасовой прогон, веб-сборка в браузере.

# Delivery Steps

### ✓ Step 1: Баги: Kind.BUG и шутки программистов
Среди съедобных багов летают жук, красная волнистая линия, NULL и точка с запятой; в коде моль переименована в баг.

- Отдельным коммитом переименовать `Kind.MOTH` → `Kind.BUG` и `moth_*` → `bug_*` в `scripts/core/` (`drifter_state.gd`, `drift_spawner.gd`, `run.gd`, `tuning.gd`), `scripts/game/arena.gd` и тестах; набор тестов зелёный до и после.
- Сначала тесты в `tests/core/test_drift_spawner.gd` и `test_run.gd`: все четыре вида на 500 появлениях, первые 8 секунд только жуки, прежняя последовательность по зерну не сдвинулась, `Run.eaten` растёт.
- Добавить `DrifterState.Look` и поле `look`, `Tuning.bug_look_weights`, отдельный генератор вида в `DriftSpawner`, список `Run.eaten`.
- В `Arena` нарисовать три новых вида в полёте и сбитыми; жук остаётся как есть.
- Записать кадры `--demo`, посмотреть увеличенными, заодно найти уведомление «Got a min?».
- Обновить таблицу персонажей в `docs/design.md`, `docs/handoff.md`, строку в `AI_SHOWCASE.md` (включая решение начать этап 2 до 13 декабря).

### ✓ Step 2: Утка: место под спрайт и набросок PixelLab
Утка рисуется из `assets/sprites/sketch/duck.png`, если файл есть, и из фигур, если его нет.

- Тест в `tests/game/test_arena.gd`: арена работает без файла; размер рисунка считается из радиуса и заряда.
- В `scripts/game/arena.gd`: загрузка текстуры один раз, рисование с поворотом по `_facing`, масштаб 2,6 радиуса, прежняя утка как запасной путь.
- Если в сессии есть инструмент PixelLab: 8 вариантов 32×32 в `docs/img/probe-2/`, лист через `tools/contact_sheet.gd`, открыть лист командой `open`, один вариант положить в `assets/sprites/sketch/duck.png`.
- Если инструмента нет: ключи из настроек Claude не брать; записать готовый запрос в `docs/img/probe-2/README.md` и сообщить Елене два способа получить файл.
- Строка в `assets/ASSETS.md` («временный набросок PixelLab»), пункт «удалить перед подачей» в `docs/handoff.md`, строка в `AI_SHOWCASE.md`.

### ✓ Step 3: T8: таблица рекордов и её файл
Рекорды сортируются, обрезаются до 100 и переживают перезапуск игры.

- Сначала `tests/core/test_score_table.gd`: порядок и равенство, три буквы A–Z, мусор и пустая строка, обрезка, `top` с датой, `qualifies`, `day_start`.
- Написать `scripts/core/score_table.gd` (`ScoreTable`).
- Сначала `tests/app/test_scores.gd`: сохранить и загрузить, недоступный путь, нет остатка `.tmp`.
- Написать `scripts/app/scores.gd` (`Scores`): запись через временный файл и `DirAccess.rename_absolute`, сигнал `changed`, `reset()`, `today_start()`.
- Коммит, строка в `AI_SHOWCASE.md`.

### * Step 4: T9: правила экранов и сами экраны
Игра проходит круг заставка → партия → журнал → имя → таблица → заставка, и после круга не остаётся узлов прошлой партии.

- Добавить группу `Booth` в `scripts/core/tuning.gd`.
- Сначала `tests/core/test_booth_flow.gd` и `test_name_picker.gd` по таблице переходов; затем `scripts/core/booth_flow.gd` и `name_picker.gd`.
- Написать экраны в `scripts/ui/`: `result_logbook.gd` (съеденные баги из `Run.eaten`, счёт, причина), `name_entry.gd`, `leaderboard.gd` (десятка за сегодня, лучший за всё время, подсветка новой записи), `attract.gd` (пока название и «PRESS ●»).
- Переписать `scripts/app/main.gd` и `scenes/main.tscn`: новая `Arena` на каждую партию, `SessionLog` как раньше, `scores.submit` по `name_confirmed`.
- Переписать `tests/app/test_main.gd`: полный круг, счёт вне десятки, `idle`, равное число узлов до и после.
- Записать кадры каждого экрана, проверить, что текст не уходит за края 320×180.
- Обновить раздел Flow в `docs/design.md`, коммит, строка в `AI_SHOWCASE.md`.

###   Step 5: T10: бот и живая заставка
На заставке бот играет настоящие партии, а `--demo` проходит ботом все экраны.

- Сначала `tests/core/test_duck_bot.gd`: идёт к сбитому багу, крякает под летящим, уходит от курсора, одно зерно — одна партия, счёт больше нуля.
- Написать `scripts/core/duck_bot.gd` (`DuckBot.decide(run)`).
- В `Main`: арена с ботом на ATTRACT, перезапуск по окончании, партии бота не пишутся в `sessions.csv` и таблицу; `use_bot_player()` для `--demo`.
- В `scripts/ui/attract.gd`: показ таблицы внутри заставки каждые `attract_board_every` секунд.
- Удалить `scripts/app/demo_pilot.gd`, заменить его тест в `tests/app/test_main.gd`.
- Записать кадры заставки, коммит, строка в `AI_SHOWCASE.md`.

###   Step 6: T11–T12: второй экран и меню оператора
Таблица открывается в окне на втором экране, а оператор по Esc меняет настройки стенда.

- Сначала `tests/app/test_booth.gd` (`board_mode`, смена числа экранов), `test_booth_config.gd`, `test_operator_menu.gd`, `tests/core/test_hold_toggle.gd`.
- Написать `scripts/app/booth.gd`: окно с `Leaderboard`, опрос числа экранов раз в секунду, счёт текущего игрока вживую, флаг `--board-window`; добавить `embed_subwindows=false` в `project.godot`.
- Написать `scripts/app/booth_config.gd` (`user://booth.cfg`), `scripts/app/operator_menu.gd`, `scripts/ui/operator_menu_view.gd`; действие `operator` в `scripts/app/controls.gd`.
- Написать `scripts/core/hold_toggle.gd` и подключить его к кнопке игрока в PLAY; потолок партии накладывать на копию `Tuning`.
- Написать `docs/booth-guide.md` на одну страницу, включая «сбрасывай таблицу в начале дня».
- Проверить окно флагом `--board-window`; записать в `docs/handoff.md`, что настоящий второй монитор не проверен. Коммит, строка в `AI_SHOWCASE.md`.

###   Step 7: T13: прогон на устойчивость и итог этапа
Тысяча партий подряд не оставляет лишних узлов и объектов, а `tools/soak.sh` ведёт журнал прогона.

- Сначала `tests/soak/test_soak.gd`: 1000 партий через `Main` с ботом, счётчики после 1-й и 1000-й равны; уложиться в 90 с за счёт короткого потолка партии и крупного шага.
- Исправить найденные утечки.
- Добавить в `Main` режим `--soak` (отдельные файлы `soak-sessions.csv`, `soak-scores.json`, запись в `user://soak.log`) и написать `tools/soak.sh fast|long`.
- Запустить `tools/soak.sh fast`, затем десять минут обычной скорости, прочитать журнал; двухчасовой прогон запустить в фоне и записать результат или то, что он не завершён.
- Весь набор `tools/test.sh`, `tools/export.sh web` и `macos`.
- Обновить `docs/handoff.md` (сделано, честные пробелы, что дальше), `README.md` (стенд, прогон), строка в `AI_SHOWCASE.md`. В `main` не сливать и не отправлять.