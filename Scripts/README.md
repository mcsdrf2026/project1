# Runtime scripts

The scripts in this folder are source files for Roblox Studio. The companion
modules live in `../Modules`.

## Roblox hierarchy

- Copy `Modules` to `ReplicatedStorage/Modules`.
- Place `ServerBootstrap.server.lua` in `ServerScriptService`.
- Place `ClientController.client.lua` in `StarterPlayer/StarterPlayerScripts`.
- Start a server play session so the server builds the house and registers its
  proximity prompts.

`ServerBootstrap` owns charge, battery pickups, prompt validation, and the
shared house state. The flashlight beam and HUD run locally for each player.
`HouseBuilder` generates a three-level house with stairwells, rooms, furniture,
drawers, doors, and battery placements. All generated parts are original
primitive geometry; no Toolbox models, sound IDs, or external assets are
silently loaded.

## Current limits

- Roblox Studio Play Test has not been run from these source files yet.
- The map uses procedural Parts and materials. It still needs authored licensed
  furniture meshes, textures, and a visual pass inside Studio.
- Sound effects and ambience are not wired in. Add audio assets you have rights
  to use, then attach spatial `Sound` instances to doors, drawers, lamps, and
  environmental emitters.
- A title screen, pause menu, settings, and saved progression are not included.

The server validates interaction distance and owns battery charge. Client
requests can only toggle the flashlight; a client cannot grant itself batteries.
