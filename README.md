# gnsh-uvim

**UVIM — Under-Vehicle Inspection Mirror** for FiveM.

A standalone, server-authoritative FiveM resource simulating an under-vehicle inspection workflow. It is deliberately focused on inspection, examination, placement, persistence, and removal rather than acting as a full police, bomb-squad, or vehicle-maintenance framework.

## Gameplay Loop

1. An ambient or player-placed object exists in one of the underbody slots of a vehicle.
2. A player approaches a stationary, eligible vehicle and starts an inspection (via target menu, `F6` / `/uvim_menu`, or `/uvim_inspect`).
3. An inspection animation plays and the tactical inspection-camera NUI opens over a transparent game overlay.
4. The player pans and zooms across the vehicle underbody view to locate and illuminate the suspicious object until discovery completes.
5. After examining the object (which issues a single-use removal token when removable) and closing the mirror, removal becomes available.
6. Triggering removal plays a duration-enforced progress/animation sequence and removes the object from authoritative server state.

## Features

- **Server-authoritative state & anti-abuse:** Rate-limited actions, active inspection session checks, single-use removal tokens (`Config.RemovalTokenTtlMs`), and authorized player placement (`RequestPlacement`).
- **Deterministic underbody model:** Weighted object selection, 9 underbody slots with jitter/bounds clamping, and 5 vehicle class archetypes (`sedan`, `suv`, `truck`, `van`, `sport`).
- **12 object definitions:** Categorized under `common`, `suspicious`, `illegal`, and `critical` with sanitized NUI payloads.
- **Persistent storage:** Debounced JSON persistence with backup-first writes (`data/player_vehicle_state.json`, `data/player_vehicle_state.backup.json`) and TTL cleanup.
- **Flexible interaction:** Built-in support for `qb-target`, `ox_target`, and an `ox_lib` interaction menu (`F6` / `/uvim_menu`), plus optional external tool-check hooks (`Config.ToolCheck`).

## Installation

1. Copy the resource into your server's `resources/` folder (for example as `gnsh-uvim` or `uvim`).
2. Add `ensure gnsh-uvim` (matching your folder name) to `server.cfg`, after optional dependencies (`qb-target`, `ox_target`, `ox_lib`) if used.
3. Configure distances, generation rates, TTLs, target integration, and debug options in:
   - `config/shared.lua` — distances, spawn probabilities, removal durations, `Config.ToolCheck`, `Config.Target`, `Config.Debug`
   - `config/vehicles.lua` — eligible vehicle classes and archetypes
   - `config/objects.lua` — object definitions, weights, and placeability

## Commands & Keybinds

- `F6` / `/uvim_menu` — Opens the `ox_lib` UVIM interaction menu (or directly triggers inspect/remove fallback if `ox_lib` is not active).
- `/uvim_inspect` — Starts an under-vehicle inspection on the nearest eligible vehicle.
- `/uvim_remove` — Starts removal of an examined, authorized object.
- `/uvim_place [definitionId]` — Debug command requesting placement of an object (defaults to `magnetic_electronic_module`).
- `/uvim_reset` — Debug command clearing and re-rolling ambient objects on the nearest vehicle.
- `/uvim_target_debug` — Prints `qb-target` / `ox_target` registration diagnostics and nearest eligible vehicle info to F8 console.

## Server Exports

- `SetVehicleIdentity(netId, kind, persistentId)`
- `ClearVehicleIdentity(netId)`
- `ResetAmbient(persistentId)`
- `ClearVehicleObjects(persistentId, mode)` (`all`, `ambient_only`, `common_ambient_only`)
- `ServiceVehicle(persistentId, options)`
- `GetVehicleState(persistentId)`
- `GetSanitizedVehicleState(netId)`
- `RequestPlacement(src, definitionId)`

## Tests

Run the pure-Lua and Node.js NUI test suites from the repository root:

```bash
lua tests/lua/run.lua
node --test tests/nui/pan.test.mjs tests/nui/discovery.test.mjs
```

## Documentation

- [`UVIM_Design_Spec.md`](UVIM_Design_Spec.md) — Approved design specification
- [`UVIM_Implementation_Master_Plan.md`](UVIM_Implementation_Master_Plan.md) — Phased implementation plan
- [`CHANGELOG.md`](CHANGELOG.md) — Change history

## License

Private repository — All rights reserved.
