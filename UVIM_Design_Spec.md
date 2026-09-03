# UVIM — Under-Vehicle Inspection Mirror Design Specification

**Date:** 2026-09-03  
**Resource name:** `uvim`  
**Target:** FiveM / GTA V  
**Status:** Approved design baseline for implementation

---

## 1. Product definition

UVIM is a small, standalone FiveM resource that simulates an under-vehicle inspection mirror workflow without turning into a large police, bomb-squad, evidence, tracker, or vehicle-maintenance framework.

The core gameplay loop is:

```text
Ambient/player object exists under vehicle
        ↓
Player starts inspection beside a stationary vehicle
        ↓
Inspection animation begins
        ↓
Realistic inspection-camera-style NUI opens
        ↓
Player freely pans around a vehicle-underbody view
        ↓
Suspicious object must be visually located
        ↓
Player examines the object
        ↓
Inspection closes
        ↓
A world-side Remove Object interaction becomes available
        ↓
Generic removal animation/progress
        ↓
Object is removed from authoritative vehicle state
```

The resource must remain focused on **inspection, examination, placement, persistence, and simple removal**.

It must not become a generic evidence system, bomb-disposal minigame, live GPS tracking system, dispatch framework, inventory framework, crafting system, police job, or vehicle-inspection suite.

---

## 2. Product goals

1. Be visually polished despite small scope.
2. Work as a standalone resource with no mandatory framework dependency.
3. Have server-authoritative under-vehicle state.
4. Allow both ambient/random objects and player-placed objects.
5. Make dangerous random objects genuinely rare.
6. Treat player-owned or ownership-unknown vehicles much more conservatively than known NPC vehicles.
7. Prevent re-rolling by repeatedly inspecting the same vehicle.
8. Use logical under-vehicle object placement instead of networked physical props attached under moving vehicles.
9. Keep NUI interaction manual: no automatic “scan all” mechanic.
10. Keep testing narrow enough that the resource can realistically be finished and released without months of systemic debugging.

---

## 3. Explicit non-goals

The following are out of scope for V1:

- Bomb-defusal minigames.
- Wire cutting.
- Explosive construction logic.
- Forensics.
- Fingerprints.
- Evidence bags.
- Police dispatch.
- Police MDT integration.
- Automatic alerts.
- GPS tracking after a tracker is discovered.
- Tracker map blips.
- Crafting.
- Tool durability.
- XP/levels.
- Jobs.
- Skill checks.
- Large database schemas.
- Vehicle repair simulation.
- Vehicle damage inspection.
- Engine, brakes, tires, lights, suspension inspection.
- Networked underbody prop attachments.
- Real gameplay camera placed physically below the vehicle.
- Threat meters.
- Object highlighting.
- Automatic object labels before examination.
- “Objects found: X/Y” counters.
- Full-screen red warnings.
- Admin dashboards.
- Multi-stage defusal/removal logic.

If a future feature belongs to one of these categories, it should be a separate resource or a separately approved V2 plan.

---

## 4. Technical direction

### 4.1 Runtime

- FiveM resource.
- Lua 5.4 for client/server code.
- Vanilla HTML/CSS/JavaScript NUI.
- No React/Vue/Svelte build chain.
- No mandatory `ox_lib`, framework, inventory, target, database, or UI dependency.
- `fx_version 'cerulean'`.
- `game 'gta5'`.

### 4.2 State authority

All under-vehicle objects are authoritative on the server.

Clients may request:
- start inspection,
- examine an object,
- place an object,
- remove an object.

Clients may never authoritatively decide:
- whether an ambient object exists,
- which ambient category spawned,
- whether a vehicle state has already been generated,
- whether an object is removable,
- whether an object was removed,
- whether a player-owned vehicle should use NPC probabilities.

### 4.3 Entity identifiers

Cross-network vehicle references use network IDs, never client-local entity handles.

NPC/session state uses a server-issued session token associated with the current vehicle entity lifetime.

Persistent player-owned state uses a stable `persistentId` supplied by a trusted ownership integration.

### 4.4 Persistence

No database dependency in V1.

Built-in persistent store:
- `data/player_vehicle_state.json`
- `data/player_vehicle_state.backup.json`

The server keeps data in memory and performs debounced writes.

Known NPC vehicles are not persisted across entity destruction or restart.

Ownership-unknown vehicles use the conservative player probability profile but remain session-only unless a trusted integration supplies a stable player-owned identity.

---

## 5. Ownership model

Every inspected vehicle resolves to one of three kinds:

```text
npc
player
unknown
```

### `npc`

The server has trusted evidence that the current vehicle is an NPC/world vehicle.

Behavior:
- NPC ambient generation profile.
- State lives for current entity lifetime only.
- No restart persistence.

### `player`

A trusted external resource registered a stable identity:

```text
persistentId = "garage_vehicle_18427"
```

Behavior:
- Player ambient generation profile.
- Persistent state.
- Restart safe.
- Random state never re-rolls simply because the resource restarted.

### `unknown`

The resource cannot safely determine ownership.

Behavior:
- Uses the **player-owned conservative random profile**.
- Session-only state.
- No assumption that it is an NPC vehicle.

This fail-safe is intentional. Unknown vehicles must never receive the more aggressive NPC probabilities.

---

## 6. Random generation profiles

Random generation is performed once per generated state. Reopening inspection does not re-roll.

### 6.1 Known NPC vehicles

Default chance that an ambient object exists:

```text
18%
```

If an object is generated, category weights are:

```text
Common       75.00%
Suspicious   19.00%
Illegal       5.00%
Critical      1.00%
```

### 6.2 Known player-owned vehicles

Default chance that an ambient object exists:

```text
6%
```

If an object is generated, category weights are:

```text
Common       97.00%
Suspicious    2.50%
Illegal       0.45%
Critical      0.05%
```

Approximate total per-state probabilities:

```text
Common       5.82%
Suspicious   0.15%
Illegal      0.027%
Critical     0.003%
```

### 6.3 Unknown vehicles

Use the same profile as known player-owned vehicles.

### 6.4 Object count

V1 ambient generation creates either zero or one object. Player-placed objects may coexist with it.

---

## 7. Object categories and initial catalog

The implementation must separate **category** from **visual/examination text**. The UI must not reveal the category name before examination.

### Common
- `loose_undertray`
- `road_debris`
- `heat_shield_fragment`
- `loose_cable_clip`
- `old_service_tag`
- `harmless_electronic_junk`

Common objects are harmless, removable, and may receive a 3–7 day TTL when they are ambient objects on persistent player vehicles.

### Suspicious
- `magnetic_electronic_module`
- `unknown_wired_module`
- `sealed_small_package`

Examination describes what can be seen but does not automatically declare criminal intent.

### Illegal
- `concealed_contraband_pack`
- `concealed_narcotics_pack`

These are removable, but UVIM does not implement downstream evidence/police handling.

### Critical
- `hazardous_wired_assembly`

Examination may state that a compact power source and multiple wires are visible and that further handling may be unsafe. UVIM must not provide construction or disassembly instructions. Generic removal is disabled.

---

## 8. Object sources

Every instance has one source:

```text
ambient_npc
ambient_player
ambient_unknown
player_placed
```

Rules:
- `player_placed` never expires automatically.
- Suspicious/illegal/critical ambient objects do not auto-expire.
- Removing an object never causes an automatic replacement roll.

---

## 9. Underbody slots

Logical slots:

```text
front_left
front_center
front_right
mid_left
mid_center
mid_right
rear_left
rear_center
rear_right
```

Every object stores:
- slot,
- normalized X/Y render offset,
- rotation,
- scale.

Random objects get small creation-time jitter. Player placement infers slot from the player’s position relative to the vehicle.

---

## 10. Player placement

Trusted external server inventory/script:

```text
decides player can use item
        ↓
requests a short-lived UVIM placement authorization
        ↓
UVIM triggers the authorized client placement flow
        ↓
UVIM finds stationary nearby vehicle
        ↓
UVIM infers slot from physical player position
        ↓
short placement animation
        ↓
server validates and stores player_placed instance
```

UVIM does not consume inventory items. The calling integration owns consume/refund behavior. Player placement commits require a short-lived, source-bound, definition-bound authorization created by UVIM on a trusted server-side request; the client cannot freely create arbitrary placeable definitions.

---

## 11. Inspection entry conditions

Inspection may begin only when:
- player is alive,
- on foot,
- not ragdolled,
- not already inspecting,
- supported vehicle within 3.0m,
- vehicle exists,
- vehicle speed <= 0.25 m/s.

Unsupported default classes:
- motorcycles,
- cycles,
- boats,
- helicopters,
- planes,
- trains.

Model overrides may change eligibility/archetype.

---

## 12. Inspection interruption

Monitor every 250ms only while inspection is active.

Abort when:
- vehicle disappears,
- speed > 0.5 m/s,
- player > 4.0m away,
- player dies,
- player ragdolls,
- player enters a vehicle,
- NUI exits,
- resource stops.

Cleanup must always restore focus, animation, controls, cosmetic prop state, and internal session state. Cleanup must be idempotent.

---

## 13. Inspection presentation

The NUI must look like a professional inspection-camera feed.

Required:
- dark feed,
- subtle vignette,
- subtle grain/noise,
- restrained chromatic aberration,
- low-light underbody,
- soft inspection light,
- minimal REC indicator,
- device ID,
- zoom indicator,
- signal indicator,
- timestamp,
- rare brief mild interference.

Forbidden:
- scan progress,
- threat meter,
- radar/minimap,
- red outline,
- glow,
- automatic object name,
- object counter,
- giant warnings.

---

## 14. Underbody archetypes

V1 supports:

```text
sedan
suv
van
truck
sport
```

Local assets:

```text
ui/assets/underbodies/sedan.svg
ui/assets/underbodies/suv.svg
ui/assets/underbodies/van.svg
ui/assets/underbodies/truck.svg
ui/assets/underbodies/sport.svg
```

No remote image dependency.

---

## 15. Free-pan model

Pointer-lock is not a hard requirement.

NUI uses absolute mouse position to control pan velocity:
1. normalize pointer relative to center,
2. central deadzone = no pan,
3. farther from center = faster pan,
4. smooth acceleration/deceleration,
5. clamp to stage bounds,
6. inspection light follows pointer position,
7. wheel cycles 1.0x / 1.5x / 2.0x.

---

## 16. Object discovery

Object becomes discoverable only when:
- rendered center is within inspection-light radius,
- sufficiently inside viewport,
- held in clear view for hidden duration.

Default hold:

```text
1200 ms
```

No progress bar.

Once discovered, `[E] Examine` may appear. Fast sweeping must not instantly discover objects.

Discovery is local-session UX state, not persistent physical state.

---

## 17. Examination

The game describes visible properties rather than always naming the object.

Suspicious example:

```text
SMALL ATTACHED OBJECT

A compact rectangular device is attached
to the chassis by a magnetic mount.

Visible features:
• sealed casing
• small antenna
• indicator aperture
```

Critical example:

```text
COMPLEX ELECTRONIC ASSEMBLY

Multiple wires are visible.
A compact power source appears attached.
The assembly is secured directly to the chassis.

Further handling may be unsafe.
```

A valid examination of a removable object may produce a short-lived removal authorization token.

---

## 18. Remove Object interaction

Removal occurs after leaving NUI:

```text
discover + examine
        ↓
exit inspection
        ↓
world interaction near matching vehicle area
        ↓
[Remove Object]
        ↓
generic animation/progress
        ↓
server re-validates
        ↓
object removed
```

Defaults:
- Common: 2000ms, removable.
- Suspicious: 5000ms, removable.
- Illegal: 5000ms, removable.
- Critical: not removable.

Optional `requiredTool` is supported, but there is no inventory dependency. If a tool is configured without a trusted server tool resolver, removal fails safely.

---

## 19. Persistence policy

### NPC
- state generated once,
- entity-lifetime only,
- removed when entity disappears,
- no disk persistence.

### Known player-owned
- keyed by trusted `persistentId`,
- survives restart,
- ambient-generated flag persists,
- common ambient TTL 72–168h,
- common expiry does not trigger reroll,
- suspicious/illegal/critical ambient persist until removed,
- player-placed persist until removed.

### Unknown
- conservative random profile,
- session-only,
- no disk persistence.

### Reset APIs
Expose:
- clear all,
- reset ambient,
- service/cleaning reset.

Service defaults preserve player-placed and serious objects.

---

## 20. Security

Server validates:
- rate limits,
- net ID/entity,
- player/entity coarse distance,
- active inspection,
- object/vehicle relationship,
- placement definition,
- removal token,
- removal expiry,
- critical-removal rejection.

Server never accepts client authority for category, probability, source, persistent identity, TTL, removability, or removal duration.

---

## 21. Performance

No permanent idle `Wait(0)` loop.

Do not:
- enumerate all world vehicles while idle,
- continuously scan nearby entities,
- render hidden NUI continuously.

High-frequency work exists only during inspection, placement, or armed removal.

Server cleanup: 60s default. Persistence writes: debounced.

---

## 22. Public integration surface

Other resources can:
- start inspection,
- start placement,
- set/clear trusted vehicle identity,
- reset/clear persistent state,
- query deep-copied sanitized server state.

Internal mutable tables are never exported.

---

## 23. V1 release acceptance

V1 is acceptable only when:

1. Reinspection never re-rolls generated state.
2. Unknown ownership uses conservative values.
3. Player-owned critical ambient chance remains extremely low.
4. NPC state ends with entity lifetime.
5. Known player state survives restart.
6. Common TTL cleanup does not reroll.
7. Player-placed persists until removed.
8. Free-pan works without pointer-lock at all 3 zoom levels.
9. No automatic object label before examination.
10. Sweep-spamming does not instantly discover.
11. Critical generic removal is impossible.
12. Removal token replay fails.
13. Removal fails on invalid distance/context.
14. Vehicle movement aborts cleanly.
15. Death/ragdoll aborts cleanly.
16. NUI focus is always restored.
17. Resource restart never leaves player stuck.
18. No mandatory framework dependency.
19. No mandatory remote assets.
20. Idle performance has no high-frequency loops.
