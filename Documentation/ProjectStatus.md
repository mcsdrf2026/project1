# Project status — 2026-12-14

## Delivered source

- `Modules/GameConfig.lua` — flashlight tuning, pickup values, and interaction limits.
- `Modules/HouseBuilder.lua` — original procedural three-floor house geometry,
  furniture, lighting props, staircase openings, batteries, doors, and drawers.
- `Scripts/ServerBootstrap.server.lua` — server-owned flashlight charge,
  proximity-prompt validation, battery collection, drawer and door animation,
  and atmospheric Lighting effects.
- `Scripts/ClientController.client.lua` — F/gamepad/touch flashlight controls,
  visible local flashlight model, SpotLight beam, charge HUD, and battery count.
- `Scripts/BuildPlace.ps1` — embeds current modules and gameplay scripts in the
  editable XML place file.
- `default.project.json` — Rojo mapping for an editable place build.
- `Game/Roblox_Horror_Game.rbxlx` — editable place containing those scripts;
  the server builds the map after the play session begins.

Static review fixes in this pass: moved the spawn onto the porch, corrected
battery surface heights, made drawers hollow so revealed batteries can be
reached, added a visible handheld flashlight, and made doors swing from an edge.

## Discovery and verification

- Required project folders were created under `Roblox_Horror_Game/`.
- Roblox Studio was searched in the app list, standard Program Files paths,
  installed-program registry entries, and the Start menu. A `Roblox Studio.lnk`
  exists, but its target points to a missing `CodexSandboxOffline` profile path;
  launching it failed with “The system cannot find the file specified.” The
  computer-use session was then stopped with Escape.
- Roblox Player is registered, but it does not provide Studio editing or Play Test.
- Luau files were inspected, the project JSON was parsed, and the place XML was
  rebuilt and parsed locally. The place contains two ModuleScripts, one server
  Script, and one LocalScript.
- No Studio Output, Play Test, multiplayer test, or in-Studio open check has
  been performed.

## Current limitations

- No Toolbox models were imported. The house is generated from original Roblox
  primitive geometry and still needs a detailed visual pass.
- No licensed audio assets are included; spatial ambience and interaction sounds
  remain to be added.
- Start menu, pause/settings screen, persistent inventory, and sensitivity/volume
  controls remain to be implemented.
- Roblox Studio access is required to inspect the place visually and verify the
  gameplay loop in Play Test. Install the existing Studio launcher correctly or
  repair its shortcut target, then open the `.rbxlx` in `Game/`. The map is
  generated when the server script runs in Play; the Edit workspace is not a
  serialized preview of the house.
- A local Git repository was created on `main` and committed as
  `Create atmospheric Roblox horror game project`. Push to the requested
  GitHub URL was attempted but blocked because Windows Git has no HTTPS
  credentials (`SEC_E_NO_CREDENTIALS`). Sign in with Git Credential Manager,
  then run `git push -u origin main` from this project folder.
