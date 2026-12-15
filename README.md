# Roblox Horror Game

Атмосферная кооперативная хоррор-игра в заброшенном трёхэтажном доме. Основной игровой мир, Toolbox-модели и скрипты сохранены в одном полноценном месте Roblox Studio. Rojo используется дополнительно для синхронизации исходников и не требуется, чтобы открыть игру.

## Структура

- `Game/Roblox_Horror_Game.rbxlx` — основной полный проект Roblox Studio.
- `Backups/Roblox_Horror_Game_for_school_final_2026-12-15.rbxlx` — отдельная полная копия, открывается без Rojo.
- `Modules/` — Luau-модули конфигурации, генерации дома и уличного декора.
- `Scripts/` — серверный и клиентский код, скрипты проверки/синхронизации проекта и Rojo.
- `Tools/Rojo.rbxm` — официальный плагин Rojo 7.7.1 для Roblox Studio.
- `default.project.json` — частичное отображение исходников на Roblox services; неизвестные экземпляры явно сохраняются.
- `Assets/`, `Sounds/`, `Documentation/`, `Backups/` — сведения о моделях и ресурсах, инструкции, статус и резервные копии.
- `.tools/` — локальный Rojo CLI и проверочные сборки. Папка исключена из Git; на другом ПК CLI устанавливается из официального релиза скриптом.

В папке `.rbxlx` сохранены игровые шаблоны моделей и ссылки Roblox на их Mesh/Texture content. Roblox Studio может скачать эти внешние ресурсы при первом открытии или запуске, поэтому учебному ПК потребуется интернет и вход в Roblox.

## Скачать на учебный ПК

1. Установите [Roblox Studio](https://create.roblox.com/) и [GitHub Desktop](https://desktop.github.com/).
2. Войдите в свой GitHub-аккаунт в GitHub Desktop. В Roblox Studio выполните отдельный вход в Roblox.
3. В GitHub Desktop выберите **File → Clone repository… → URL**, вставьте `https://github.com/mcsdrf2026/project1`, укажите папку и нажмите **Clone**.
4. Через **Current branch** выберите `project1`.
5. В проводнике откройте `Game/Roblox_Horror_Game.rbxlx` в Roblox Studio (**File → Open from File**). Если основной файл занят или повреждён, откройте `Backups/Roblox_Horror_Game_for_school_final_2026-12-15.rbxlx`.
6. Нажмите **F5** для Play Test. Управление: `WASD` — движение, мышь — осмотр, `E` — подсказки взаимодействий, `F` — фонарик.

Полные шаги установки Rojo, кооперативной проверки и показа игры приведены в [инструкции для учебного компьютера](Documentation/OPEN_ON_ANOTHER_COMPUTER.md).

## Rojo: синхронизировать только код

Установщик проекта закреплён на проверенной версии **Rojo 7.7.1**. В проводнике откройте папку репозитория, кликните адресную строку, напечатайте `powershell` и нажмите Enter. В открывшемся окне выполните:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Scripts\Install-Rojo.ps1
```

Скрипт скачивает Windows x64 архив с официального GitHub-релиза, проверяет SHA-256, помещает CLI в игнорируемый `.tools/` и копирует версионный плагин в `%LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm`. Перезапустите Roblox Studio, чтобы загрузить плагин.

1. Откройте полный `.rbxlx` в Roblox Studio.
2. Оставьте открытым отдельное окно PowerShell с командой:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Scripts\Start-Rojo.ps1
   ```

3. В Studio откройте вкладку **Plugins**, выберите **Rojo** и нажмите **Connect**.
4. Из репозитория синхронизируются `ReplicatedStorage/Modules`, `ServerScriptService/GameRuntime` и скрипты `StarterPlayer/StarterPlayerScripts`. Сцена и шаблоны моделей остаются внутри открытого `.rbxlx`.
5. После завершения остановите Rojo в окне PowerShell. Для обычного показа Rojo запускать не нужно.

Это намеренно **частичный** Rojo-проект: его `default.project.json` не описывает сцену и модели, чтобы Rojo не строил пустую замену месту. Не запускайте `rojo build default.project.json --output Game/Roblox_Horror_Game.rbxlx`: такой source-only build не включает полный сохранённый мир. Для обновления исходников внутри готового места применяйте `Scripts/BuildPlace.ps1`; он изменяет Luau-источники существующего XML-файла, сохраняя встроенные модели и игровую сцену.

Состав и фактические проверки перечислены в [PROJECT_STATUS.md](PROJECT_STATUS.md). История изменений остаётся нетронутой; финальные изменения подготовлены в локальной ветке `project1` для самостоятельной проверки и одного Commit в GitHub Desktop.
