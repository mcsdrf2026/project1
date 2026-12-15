# Исходные скрипты

## Состав

- `ServerBootstrap.server.lua` — серверная генерация дома/территории, ProximityPrompt, заряд фонаря, подбор батареек и серверная проверка взаимодействий.
- `ClientController.client.lua` — HUD, подсказка `F`, мобильная кнопка и управление направлением фонаря.
- `HolidayLights.client.lua` — анимация лампочек гирлянды.
- `../Modules/GameConfig.lua` — общая настройка расстояния света, заряда, подсказок и Rojo-имён.
- `../Modules/HouseBuilder.lua` — конструкция комнат/этажей и точки появления игроков.
- `../Modules/OutdoorDecor.lua` — фонари, лес и гирлянда.
- `BuildPlace.ps1` / `SyncPlaceSources.ps1` — обновляют Luau в существующем `.rbxlx`, сохраняя сцену и шаблоны моделей.
- `Install-Rojo.ps1` / `Start-Rojo.ps1` — проверенная установка локального Rojo и запуск его сервера.

## Roblox hierarchy

`default.project.json` maps these sources to `ReplicatedStorage/Modules`, `ServerScriptService/GameRuntime` and `StarterPlayer/StarterPlayerScripts`. It intentionally leaves unrelated Studio instances unmanaged, so the scene and Toolbox templates in the place file remain there. The editable scene is stored in `Game/Roblox_Horror_Game.rbxlx`.

Use the Rojo server/plugin for live source edits. Use `BuildPlace.ps1` to embed updated Luau sources into the saved complete place. Do not build the partial Rojo project over the full place path.

## Validation

The scripts and Rojo mappings are synchronized into the existing XML place by `SyncPlaceSources.ps1`. Server play testing and two-client verification must be done through Roblox Studio; read `PROJECT_STATUS.md` for the latest tested status before relying on a feature.
