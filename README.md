# gnsh-uvim

**UVIM — Under-Vehicle Inspection Mirror** for FiveM.

A small, standalone, server-authoritative resource that simulates an under-vehicle inspection workflow. It is deliberately **not** a police, bomb-squad, evidence or vehicle-maintenance framework: it focuses on inspection, examination, placement, persistence and simple removal.

## Gameplay loop

1. An ambient or player-placed object exists under a vehicle.
2. The player starts an inspection beside a stationary vehicle.
3. An inspection animation plays and a camera-style NUI opens.
4. The player pans around a vehicle-underbody view and visually locates the suspicious object.
5. The player examines the object and closes the inspection.
6. A world-side **Remove Object** interaction becomes available.
7. After a removal animation/progress bar, the object is removed from the authoritative vehicle state.

## Features

- Deterministic weighted object selection and 9 underbody slots with jitter and bounds clamping.
- Vehicle eligibility checks, class archetypes and realistic removal points.
- Catalog of 12 underbody object definitions with a sanitized NUI payload.
- Server-authoritative ambient generation, ownership, registry, security checks and persistence.
- Optional `qb-target` / `ox_target` integration.
- Pure-Lua test harness under `tests/lua`.

## Installation

1. Copy the resource into your server's `resources` folder as `uvim`.
2. Add `ensure uvim` to `server.cfg` (optionally after `qb-target` / `ox_target`).
3. Tune distances, speeds, TTLs and generation rules in `config/shared.lua`, `config/vehicles.lua` and `config/objects.lua`.

## Documentation

- [`UVIM_Design_Spec.md`](UVIM_Design_Spec.md) — approved design baseline.
- [`UVIM_Implementation_Master_Plan.md`](UVIM_Implementation_Master_Plan.md) — phased implementation plan.
- [`CHANGELOG.md`](CHANGELOG.md) — change history.
