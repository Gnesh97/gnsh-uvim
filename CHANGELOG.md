# Changelog

All notable changes to `uvim` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Phase 1: Bootstrap standalone FiveM resource structure (`fxmanifest.lua`, `shared/constants.lua`, `config/shared.lua`, persistence JSON stores, pure Lua test harness `tests/lua/testlib.lua`).
- Phase 2: Deterministic weighted selection (`shared/weighted.lua`) and 9 underbody slots with jitter and bounds clamping (`shared/slots.lua`).
- Phase 3: Vehicle eligibility checks, class archetypes, local physical placement slots, and realistic removal points (`config/vehicles.lua`, `client/vehicle.lua`).
- Phase 4: Underbody object catalog with 12 definitions (`config/objects.lua`) and NUI payload sanitizer (`shared/sanitize.lua`).
- Phase 5: Server-authoritative ambient generation with conservative player/unknown profiles and strict boundary checks (`server/generation.lua`).
- Phase 6: Authoritative underbody registry with independent stores, no re-rolls, player placement, and removal (`server/registry.lua`).
- Phase 7: Trusted vehicle ownership resolution and server API exports (`server/ownership.lua`, `server/api.lua`).
- Phase 8: Safe JSON persistence, backup-first flush, corruption recovery, and TTL cleanup (`server/persistence.lua`, `server/main.lua`).
- Phase 9: Security rate limits, active inspection sessions, single-use removal tokens, and placement authorizations (`server/security.lua`).
- Phase 10: Client inspection lifecycle state machine, 250ms monitor loop, animation handling, post-inspection removal, and placement flow (`client/inspection.lua`, `client/animation.lua`, `client/nui.lua`, `client/removal.lua`, `client/placement.lua`, `client/debug.lua`, `client/main.lua`).
- Phase 11: Swiss & Shadcn modernist inspection-camera NUI, CRT/lens overlays, 5 underbody SVGs, and 12 object SVGs (`ui/index.html`, `ui/css/app.css`, `ui/js/render.js`, `ui/assets/`).
- Phase 12: Pointer-lock-free smooth pan controller, axis velocity curves, bounds clamping, and mouse-wheel zoom cycling (`ui/js/pan.js`, `tests/nui/pan.test.mjs`).
- Phase 13: Manual discovery engine, lens illumination clear-view tracking, and examination card UI (`ui/js/discovery.js`, `tests/nui/discovery.test.mjs`, `ui/js/app.js`).
- Phase 14: Trusted player object placement, server-side authorization generation, slot inference, and result events (`client/placement.lua`, `server/api.lua`, `server/security.lua`).
- Phase 15: Two-phase secure removal flow with duration enforcement and concurrent inspector synchronization (`client/removal.lua`, `server/api.lua`, `ui/js/render.js`, `ui/js/app.js`).
- Phase 16: External tool check resolver integration (`config/shared.lua`, `server/api.lua`).
- Phase 17: Comprehensive maintenance APIs (`ResetAmbient`, `ClearVehicleObjects`, `ServiceVehicle`, `GetVehicleState`) and Lua API test suite (`server/registry.lua`, `server/api.lua`, `tests/lua/api_test.lua`).
- Fix: Removed `color-scheme: dark` from `ui/index.html` and `ui/css/app.css` to eliminate FiveM CEF `#121212` background canvas occlusion, and hardened unmount transparent display state.
- Fix: Converted `ui/js/pan.js` and `ui/js/discovery.js` to UMD to eliminate FiveM CEF `SyntaxError: Unexpected token 'export'` and resolved `UVIM_Pan is not defined` error.
- UI: Reconfigured NUI viewport into a centered tactical inspection device monitor (`min(84vw, 1080px)` by `min(84vh, 740px)`).
- UI: Fixed vehicle stage coordinate offset to center vehicle underbody horizontally and vertically on inspection start.
- UI: Made outer NUI root background 100% transparent without any backdrop filter or overlay, rendering the game world completely clear around the monitor window.
- Config: Increased test ambient spawn rates (`npc = 0.90`, `player = 0.80`, balanced category weights) in `config/shared.lua` and documented default production rates for easy reversion.
- Debug: Added `/uvim_reset` command to quickly clear and re-roll ambient objects on the nearest vehicle during testing.
- UI: Redesigned the examination modal into a vertical Swiss/Shadcn card layout with dynamic category badge, chassis location, and clean typography. Fixed CSS `flex-direction: column` typo.
- UX: Added direct removal action (`[SPACE]` / button) right inside the examination card, and added in-world help prompt (`[E] Sök`) when the mirror is closed.
- Feature: Added ALT target eye-menu integration (`client/target.lua`) for `qb-target` and `ox_target` (`Config.Target` in `config/shared.lua`). Players can now start inspection ("Araç Altını İncele") and remove detected objects ("Tespit Edilen Parçayı Sök") directly from the ALT menu.
- Fix: Resolved target registration conflict where `ox_target` presence caused early return; added dual registration (`AddGlobalVehicle` + `AddTargetBone`) for `qb-target`, retry hooks, and `/uvim_target_debug` diagnostic command.
- Improvement: Registered UVIM options across all 32 vehicle bones in `qb-target` (doors, hood, trunk, wheels, chassis, windows) and increased distance to 5.0m so looking anywhere at the vehicle activates the target options.
- Feature: Added standalone UVIM Interaction Menu (`/uvim_menu` or `F6` hotkey) via `ox_lib` context menu as an instant alternative to target raycasting.
- Fix: Corrected `qb-target/client.lua` vehicle raycasting where a ped-only line-of-sight check (`HasEntityClearLosToEntity`) was inappropriately setting `entityHit = nil` on vehicles.
- UX: Removed in-world GTA help text notification (`[E] Tespit Edilen Parçayı Sök`) to keep the screen completely clean; removal is now handled via the ALT target eye-menu, the F6 menu, or direct NUI dismount.
- Config: Reverted procedural ambient object spawn chances and category weights back to production defaults (%18 for NPC vehicles, %6 for player-owned vehicles).
