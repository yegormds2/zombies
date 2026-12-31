# NEON OUTBREAK — навигация по проекту

Игра на Godot 4 и GDScript. Все пути отсчитываются от корня проекта, которому в Godot соответствует `res://`. При переносе модулей или добавлении карты обновляй этот путеводитель.

## С чего начать

- [project.godot](project.godot) задаёт настройки проекта. Главная сцена [main.tscn](main.tscn) запускает [scripts/game.gd](scripts/game.gd).
- В `game.gd` ищи сборку мира в `_ready()`, начало и перезапуск забега в `start()`, переходы между меню в `menu()`.
- [scripts/maps/club_nova/map.gd](scripts/maps/club_nova/map.gd) содержит название карты и ссылки на её компоненты. Три боя с боссами входят в один забег.
- [scripts/maps/de_dust_2x2/map.gd](scripts/maps/de_dust_2x2/map.gd) подключает вторую карту. Меню записывает выбор в `game.selected_map`. Метод `game.start()` создаёт нужную сетку и волны, а при первом запуске пустынного района строит `district`. Бенчмарк использует Club Nova.
- [README.md](README.md) описывает правила игры, управление, запуск и тесты. [WINDOWS.md](WINDOWS.md) посвящён сборке под Windows.

## Общие системы

| Каталог | Где искать |
| --- | --- |
| `scripts/core/` | Профили и сохранения в `save.gd`, настройки в `settings.gd`, сложность в `difficulty.gd`, контроллер в `gamepad.gd`, звук в `audio.gd`, замеры в `benchmark.gd` |
| `scripts/gameplay/` | Движение и бой в `player.gd`, `weapons.gd`, `effects.gd`. Взаимодействия и покупки в `interaction.gd`, `economy.gd`. Предметы и улучшения в `pickups.gd`, `bonuses.gd`, `perks.gd`, `defense.gd` |
| `scripts/ui/` | Меню и HUD в `ui.gd`, профили в `profile_menu.gd`, галерея врагов в `gallery.gd`, музыка в `music.gd`, фон в `night.gdshader` |
| `art/`, `sound/` | Графика и звук для всех карт. Спрайты противников лежат в `art/enemies/`, оружия в `art/weapons/` |
| `tools/` | Генераторы графики и звука, схема клуба `CLUB_MAP.png`. Каталог исключён из импорта через `.gdignore` |

## Club Nova

Все пути в этом разделе указаны относительно `scripts/maps/club_nova/`.

| Задача | Файлы |
| --- | --- |
| Изменить планировку, маршруты или двери | `world/grid.gd` хранит сетку и навигацию, `world/club.gd` строит геометрию. В `world/` также находятся `dj.gd` и шейдеры клуба |
| Настроить волны | [waves.gd](scripts/maps/club_nova/waves.gd) задаёт размер волны в `count_for()`, выбор вида в `species()` и ход волны в `update()`. В `show.gd` находятся баннеры и HUD сцены |
| Настроить моба | [enemies/roster.gd](scripts/maps/club_nova/enemies/roster.gd) хранит ID, характеристики и текстуры. В `enemies/enemy.gd` смотри `wake()` для расчёта параметров при появлении и `move()` для поведения |
| Изменить появление врагов | `enemies/spawn.gd` выбирает точку. `enemies/pool.gd` создаёт и повторно использует экземпляры `enemies/infected.tscn` |
| Волна 10 — Dead Air | `bosses/dead_air/stage.gd` управляет ареной и фазами, `stage_shots.gd` отвечает за снаряды, `ride.gd` и `ride_models.gd` за погоню |
| Волна 15 — Marshal | `bosses/marshal/matrix.gd` управляет фазами. Метод `spawn_agent()` использует слот босса и переопределяет параметры агента. Окружение и интерфейс находятся в `matrix_world.gd` и `matrix_hud.gd` |
| Волна 20 — Octopus | `bosses/octopus/moon.gd` управляет лунной миссией. Рядом лежат `moon_world.gd`, `moon_grid.gd`, `moon_hud.gd` и `lunar_surface.gdshader` |

## de_dust_2x2

Пути относительно `scripts/maps/de_dust_2x2/`.

- [world/grid.gd](scripts/maps/de_dust_2x2/world/grid.gd) задаёт улицы, ящики, киоски, старт на базе T, высоты и навигацию. На мосту одной позиции XZ соответствуют две высоты. Для движения передавай текущий уровень земли в `slide()`, `standing_floor()`, `waypoint()` и `rebuild()`. Только внутри графа у нижних клеток есть смещение `LOWER`.
- `world/district.gd` строит геометрию и вывески, `world/atlas.gd` генерирует пиксельные текстуры, `world/sunset.gdshader` рисует небо.
- `waves.gd` ведёт бесконечные волны. [enemies/roster.gd](scripts/maps/de_dust_2x2/enemies/roster.gd) задаёт ID карты, параметры, спрайты и дебюты. `kind` хранит ID карты, `role` выбирает общее поведение, награду и звук. На Dust скорпион имеет ID 3, маг — 4. В клубе эти роли идут в обратном порядке. Полёт дрона описан в `enemies/drone.gd`, электрошары в `scripts/gameplay/effects.gd`. Генератор `tools/dust_enemies.py` создаёт спрайты в `art/enemies/de_dust_2x2/`. `bosses/warden.gd` задаёт параметры и вторую фазу Стража. Пул, базовая логика врагов и выбор места появления пока находятся в `club_nova/enemies/`.
- [tests/dust.gd](tests/dust.gd) запускается из общего сценария `tests/smoke.gd` и проверяет выбор карты, покупки, мост, волны, босса и возврат в клуб.

## При расширении игры

- Для новой карты создай соседний каталог `scripts/maps/<id>/` со своим `map.gd`, миром, волнами, мобами и боссами. Автоматического обнаружения карт пока нет. Карты явно подключаются в `scripts/ui/ui.gd` и `scripts/game.gd`. Проверь также прямые ссылки на карту в `scripts/ui/gallery.gd` и `scripts/core/settings.gd`.
- При добавлении врага сохраняй существующие числовые ID. Проверь выбор вида в волнах, поведение, отрисовку в пуле, звуки и галерею. Индекс Marshal в галерее и ID вида в бою имеют разный смысл.
- При переносе файлов сохраняй связанные `.uid` и проверяй пути `preload`, `extends`, ссылки в сценах и тестах. Каталог `.godot/` содержит локальный кэш редактора.

## Проверки из корня проекта

| Команда | Назначение |
| --- | --- |
| `python3 tests/check.py` | Связность карты, комбинации ворот, очереди волн и пути к ресурсам |
| `./run.sh --smoke` | Импорт и запуск [tests/smoke.gd](tests/smoke.gd) в Godot без окна. Ожидаемый итог — `NEON SMOKE  0 failures` |
| `./run.sh --source` | Ручная проверка игры из исходников даже при наличии готовой сборки |
