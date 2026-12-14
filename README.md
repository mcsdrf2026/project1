# Roblox Horror Game

An atmospheric exploration horror prototype set in an abandoned three-level
house. The Luau source is organized for Rojo and embedded in the editable place
file in `Game/`.

## Project layout

- `Game/` — editable Roblox place (`.rbxlx`).
- `Scripts/` — server and client Luau scripts.
- `Modules/` — shared configuration and procedural house builder.
- `Assets/` — original model and texture assets (currently procedural geometry).
- `Sounds/` — licensed audio assets (none included yet).
- `Backups/` — dated copies before major edits.
- `Documentation/` — status, controls, and implementation notes.
- `default.project.json` — Rojo source mapping for rebuilding the place.

The place includes the shared modules and server/client scripts. The server
builds the house when a play session starts. This environment could not open
Roblox Studio or run a Play Test, so runtime behavior and Studio compatibility
remain unverified.

## Controls

- `F` — toggle flashlight.
- `E` / proximity prompt — collect batteries and open or close doors and drawers.
- Touch devices get a flashlight button and Roblox proximity prompt controls.

## Rebuilding with Rojo

The current `.rbxlx` can be rebuilt from source with `Scripts/BuildPlace.ps1`.
If Rojo is available, run `rojo build default.project.json --output Game/Roblox_Horror_Game.rbxlx` instead.
The generated place contains `Modules` in `ReplicatedStorage`, the server
bootstrap in `ServerScriptService`, and the client controller in
`StarterPlayerScripts`.

See `Documentation/ProjectStatus.md` for verified items and remaining work.
