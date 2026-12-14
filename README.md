# Roblox Horror Game

An atmospheric exploration horror game set in an abandoned three-level house.
Luau sources live beside the existing editable Roblox place in `Game/`.

## Project layout

- `Game/` — main editable Roblox place (`.rbxlx`).
- `Scripts/` — server, client, and place synchronization scripts.
- `Modules/` — house builder, shared settings, and optional outdoor decorations.
- `Assets/` — asset notes and source resources.
- `Sounds/` — licensed audio resources.
- `Backups/` — dated project backups.
- `Documentation/` — implementation and test status.
- `default.project.json` — Rojo source mapping.

The server builds the house during Play. The saved place contains the gameplay
scripts; the generated Workspace is not stored as a static map preview.

## Controls

- `F` — toggle the flashlight.
- `E` / proximity prompt — collect batteries and open doors or drawers.
- Touch devices use the flashlight button and Roblox proximity prompts.

## Updating the existing place

Run `Scripts/BuildPlace.ps1` to synchronize Luau files into the existing
`.rbxlx` while preserving its saved services and assets. It delegates to
`Scripts/SyncPlaceSources.ps1`; it does not create a blank place. Toolbox models
are stored inside the Roblox place under `ServerStorage/AssetTemplates`.

For Rojo, run `rojo build default.project.json --output Game/Roblox_Horror_Game.rbxlx`
only when a source-only rebuild is intended; model templates stored in Studio
must be imported separately.

See `Documentation/ProjectStatus.md` for verified work and remaining steps.
