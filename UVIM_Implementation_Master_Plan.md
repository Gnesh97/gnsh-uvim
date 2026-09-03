# UVIM — Under-Vehicle Inspection Mirror Implementation Master Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a production-ready standalone FiveM resource named `uvim` that supports manual under-vehicle inspection through a realistic free-pan NUI, rare ambient objects, player-placed objects, safe persistence, examination, and generic world-side removal.

**Architecture:** Keep the authoritative object registry on the server, use network IDs only as entity-lifetime references, and persist only trusted player-owned vehicle state. The client owns gameplay presentation and local vehicle interaction, while the NUI renders a logical underbody scene rather than a physical GTA camera. All random generation, mutation, removal authorization, and persistent identity decisions remain server-authoritative.

**Tech Stack:** FiveM, CfxLua/Lua 5.4, fullscreen NUI, vanilla HTML/CSS/JavaScript, resource-local JSON persistence, Node built-in test runner for NUI pure logic, pure Lua 5.4 unit tests for deterministic shared/server logic.

**Spec:** `docs/superpowers/specs/2026-09-03-uvim-design.md`

## Global Constraints

- Resource name is exactly `uvim`.
- `fx_version 'cerulean'`.
- `game 'gta5'`.
- Lua 5.4 only.
- No mandatory framework dependency.
- No mandatory database dependency.
- No mandatory target/inventory/UI library.
- No live under-vehicle GTA camera.
- No networked physical findings attached below moving vehicles.
- No bomb-defusal gameplay.
- No tracker-map functionality.
- No police dispatch/evidence framework.
- No automatic threat meter.
- Unknown ownership must use the same conservative ambient profile as player-owned vehicles.
- All object creation/removal/persistence mutations are server-authoritative.
- Clients never submit category, probability, source, persistent identity, TTL, removability, or removal duration.
- Ambient generation creates zero or one ambient object only.
- Re-inspection never re-rolls already-generated ambient state.
- Player-placed objects never expire automatically in V1.
- Critical objects are not removable through the generic UVIM removal interaction.
- Every NUI callback must always return a JSON response.
- Do not use a permanent `Wait(0)` loop while idle.
- Do not enumerate all vehicles in the world to discover targets.
- Keep files focused.
- Use tests before implementation for pure logic tasks.
- Commit after every independently reviewable task.

---

# 0. Final target file structure

```text
uvim/
├── fxmanifest.lua
├── README.md
├── config/
│   ├── shared.lua
│   ├── objects.lua
│   └── vehicles.lua
├── shared/
│   ├── constants.lua
│   ├── weighted.lua
│   ├── slots.lua
│   └── sanitize.lua
├── client/
│   ├── main.lua
│   ├── vehicle.lua
│   ├── inspection.lua
│   ├── animation.lua
│   ├── placement.lua
│   ├── removal.lua
│   ├── nui.lua
│   └── debug.lua
├── server/
│   ├── main.lua
│   ├── ownership.lua
│   ├── registry.lua
│   ├── generation.lua
│   ├── persistence.lua
│   ├── security.lua
│   ├── api.lua
│   └── debug.lua
├── ui/
│   ├── index.html
│   ├── css/
│   │   └── app.css
│   ├── js/
│   │   ├── app.js
│   │   ├── pan.js
│   │   ├── discovery.js
│   │   └── render.js
│   └── assets/
│       ├── underbodies/
│       │   ├── sedan.svg
│       │   ├── suv.svg
│       │   ├── van.svg
│       │   ├── truck.svg
│       │   └── sport.svg
│       └── objects/
│           ├── loose_undertray.svg
│           ├── road_debris.svg
│           ├── heat_shield_fragment.svg
│           ├── loose_cable_clip.svg
│           ├── old_service_tag.svg
│           ├── harmless_electronic_junk.svg
│           ├── magnetic_electronic_module.svg
│           ├── unknown_wired_module.svg
│           ├── sealed_small_package.svg
│           ├── concealed_contraband_pack.svg
│           ├── concealed_narcotics_pack.svg
│           └── hazardous_wired_assembly.svg
├── data/
│   ├── player_vehicle_state.json
│   └── player_vehicle_state.backup.json
└── tests/
    ├── lua/
    │   ├── testlib.lua
    │   ├── run.lua
    │   ├── weighted_test.lua
    │   ├── slots_test.lua
    │   ├── generation_test.lua
    │   ├── registry_test.lua
    │   └── persistence_test.lua
    └── nui/
        ├── pan.test.mjs
        └── discovery.test.mjs
```

### File responsibility rules

- `config/*`: editable product configuration only.
- `shared/*`: pure logic with no FiveM native calls where possible. `weighted.lua` and `sanitize.lua` are loaded server-side only; `constants.lua` and `slots.lua` are shared.
- `client/vehicle.lua`: nearby vehicle, class/archetype, slot/world-point helpers.
- `client/inspection.lua`: inspection state machine only.
- `client/animation.lua`: animation, control state, cosmetic prop cleanup only.
- `client/placement.lua`: placement flow only.
- `client/removal.lua`: post-inspection world removal flow only.
- `client/nui.lua`: NUI bridge only.
- `server/ownership.lua`: trusted ownership classification only.
- `server/registry.lua`: authoritative underbody state only.
- `server/generation.lua`: random generation only.
- `server/persistence.lua`: serialization/TTL/disk only.
- `server/security.lua`: rate limits/sessions/tokens only.
- `server/api.lua`: exports and net-event orchestration.
- `ui/js/pan.js`: pure pan/zoom math.
- `ui/js/discovery.js`: pure discovery timing.
- `ui/js/render.js`: DOM rendering.
- `ui/js/app.js`: NUI lifecycle/input orchestration.

---

# Task 1: Bootstrap the standalone resource and pure test harness

**Files**
- Create: `fxmanifest.lua`
- Create: `config/shared.lua`
- Create: `shared/constants.lua`
- Create: `tests/lua/testlib.lua`
- Create: `tests/lua/run.lua`
- Create: `data/player_vehicle_state.json`
- Create: `data/player_vehicle_state.backup.json`

**Produces**
- `UVIM.Constants`
- global `Config`
- dependency-free Lua test runner

- [ ] **1.1 Create `fxmanifest.lua`**

```lua
fx_version 'cerulean'
game 'gta5'

author 'UVIM'
description 'Under-Vehicle Inspection Mirror'
version '1.0.0'

ui_page 'ui/index.html'

shared_scripts {
    'shared/constants.lua',
    'shared/slots.lua',
    'config/shared.lua',
    'config/vehicles.lua'
}

client_scripts {
    'client/vehicle.lua',
    'client/animation.lua',
    'client/nui.lua',
    'client/inspection.lua',
    'client/placement.lua',
    'client/removal.lua',
    'client/debug.lua',
    'client/main.lua'
}

server_scripts {
    'shared/weighted.lua',
    'shared/sanitize.lua',
    'config/objects.lua',
    'server/ownership.lua',
    'server/registry.lua',
    'server/generation.lua',
    'server/persistence.lua',
    'server/security.lua',
    'server/api.lua',
    'server/debug.lua',
    'server/main.lua'
}

files {
    'ui/index.html',
    'ui/css/app.css',
    'ui/js/*.js',
    'ui/assets/underbodies/*.svg',
    'ui/assets/objects/*.svg'
}
```

Do not add framework dependencies.

- [ ] **1.2 Create constants**

`shared/constants.lua`:

```lua
UVIM = UVIM or {}

UVIM.Constants = {
    OwnershipKind = {
        NPC = 'npc',
        PLAYER = 'player',
        UNKNOWN = 'unknown'
    },

    Source = {
        AMBIENT_NPC = 'ambient_npc',
        AMBIENT_PLAYER = 'ambient_player',
        AMBIENT_UNKNOWN = 'ambient_unknown',
        PLAYER_PLACED = 'player_placed'
    },

    Category = {
        COMMON = 'common',
        SUSPICIOUS = 'suspicious',
        ILLEGAL = 'illegal',
        CRITICAL = 'critical'
    },

    CategoryOrder = {
        'common',
        'suspicious',
        'illegal',
        'critical'
    },

    Slots = {
        'front_left',
        'front_center',
        'front_right',
        'mid_left',
        'mid_center',
        'mid_right',
        'rear_left',
        'rear_center',
        'rear_right'
    },

    ZoomLevels = { 1.0, 1.5, 2.0 },

    SchemaVersion = 1
}
```

- [ ] **1.3 Create exact default configuration**

`config/shared.lua`:

```lua
Config = Config or {}

Config.StartDistance = 3.0
Config.AbortDistance = 4.0
Config.MaxStartSpeed = 0.25
Config.MaxInspectionSpeed = 0.50
Config.SessionMonitorMs = 250

Config.Generation = {
    npc = {
        objectPresentChance = 0.18,
        categoryWeights = {
            common = 75.00,
            suspicious = 19.00,
            illegal = 5.00,
            critical = 1.00
        }
    },

    player = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    },

    unknown = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    }
}

Config.CommonTtlHours = { min = 72, max = 168 }
Config.DiscoveryHoldMs = 1200
Config.RemovalTokenTtlMs = 60000
Config.PersistenceDebounceMs = 2000
Config.CleanupIntervalMs = 60000

Config.RemovalDurations = {
    common = 2000,
    suspicious = 5000,
    illegal = 5000
}

Config.ToolCheck = {
    resource = nil,
    export = nil
}

Config.InspectionPropModel = nil

Config.Debug = {
    enabled = false
}
```

- [ ] **1.4 Initialize persistence files**

Both JSON files:

```json
{
  "schemaVersion": 1,
  "vehicles": {}
}
```

- [ ] **1.5 Create test harness**

`tests/lua/testlib.lua` must implement:
- `test(name, fn)`
- `assertEqual`
- `assertTrue`
- `assertFalse`
- `assertNear`
- `assertTableLength`
- deterministic summary
- non-zero exit on failures

No third-party library.

- [ ] **1.6 Create `tests/lua/run.lua`**

Load tests explicitly and deterministically.

Run:

```bash
lua tests/lua/run.lua
```

- [ ] **1.7 Commit**

```bash
git add fxmanifest.lua config shared data tests/lua
git commit -m "chore: bootstrap standalone uvim resource"
```

---

# Task 2: Weighted selection and slot math

**Files**
- Create: `shared/weighted.lua`
- Create: `shared/slots.lua`
- Create: `tests/lua/weighted_test.lua`
- Create: `tests/lua/slots_test.lua`

**Interfaces**

```lua
UVIM.Weighted.choose(weights, roll, orderedKeys) -> key|nil
UVIM.Slots.fromNormalizedLocal(nx, ny) -> slot
UVIM.Slots.basePosition(slot) -> x, y
UVIM.Slots.withJitter(slot, jitterX, jitterY) -> x, y
```

- [ ] **2.1 Write failing weighted tests**

Cover:
- first range,
- last range,
- non-100 total,
- zero/empty,
- non-positive weights,
- deterministic key order.

- [ ] **2.2 Verify failure**

```bash
lua tests/lua/run.lua
```

- [ ] **2.3 Implement deterministic weighted selection**

Do not rely on Lua map iteration order.

Normalized `roll` is `[0,1)`.

- [ ] **2.4 Write all nine slot tests**

Rules:

```text
nx < -0.25 => left
nx >  0.25 => right
else        => center

ny >  0.25 => front
ny < -0.25 => rear
else        => mid
```

- [ ] **2.5 Implement slot base positions**

```lua
local base = {
    front_left   = { x = 0.25, y = 0.20 },
    front_center = { x = 0.50, y = 0.20 },
    front_right  = { x = 0.75, y = 0.20 },
    mid_left     = { x = 0.25, y = 0.50 },
    mid_center   = { x = 0.50, y = 0.50 },
    mid_right    = { x = 0.75, y = 0.50 },
    rear_left    = { x = 0.25, y = 0.80 },
    rear_center  = { x = 0.50, y = 0.80 },
    rear_right   = { x = 0.75, y = 0.80 }
}
```

Clamp jittered positions to `[0.08, 0.92]`.

- [ ] **2.6 Run tests and commit**

```bash
lua tests/lua/run.lua
git add shared/weighted.lua shared/slots.lua tests/lua
git commit -m "feat: add deterministic weighting and underbody slots"
```

---

# Task 3: Vehicle eligibility, archetypes, placement slots, removal points

**Files**
- Create: `config/vehicles.lua`
- Create: `client/vehicle.lua`

**Interfaces**

```lua
UVIM.Vehicle.findNearestEligible(maxDistance) -> vehicle|0
UVIM.Vehicle.getArchetype(vehicle) -> string
UVIM.Vehicle.getPlacementSlot(vehicle, pedCoords) -> string
UVIM.Vehicle.getRemovalPoint(vehicle, slot, preferredSide) -> vector3
UVIM.Vehicle.isEligible(vehicle) -> boolean, reason
```

- [ ] **3.1 Configure class archetypes**

```lua
Config.VehicleClassArchetypes = {
    [0]  = 'sedan',
    [1]  = 'sedan',
    [2]  = 'suv',
    [3]  = 'sedan',
    [4]  = 'sedan',
    [5]  = 'sedan',
    [6]  = 'sport',
    [7]  = 'sport',
    [9]  = 'suv',
    [10] = 'truck',
    [11] = 'truck',
    [12] = 'van',
    [17] = 'van',
    [18] = 'sedan',
    [19] = 'truck',
    [20] = 'truck'
}

Config.VehicleModelOverrides = {}
```

Unsupported default classes: `8,13,14,15,16,21,22`.

- [ ] **3.2 Implement one-shot nearest-vehicle lookup**

Only run when the user starts inspection/placement. No permanent world scan.

- [ ] **3.3 Implement eligibility**

Require:
- entity exists,
- is vehicle,
- supported class or explicit override.

Speed is checked by calling flow.

- [ ] **3.4 Implement placement slot from physical position**

Use `GetOffsetFromEntityGivenWorldCoords` and `GetModelDimensions`.

GTA local convention:
- +X right,
- -X left,
- +Y front,
- -Y rear.

Normalize by model dimensions then use shared slot thresholds.

- [ ] **3.5 Implement reachable removal point**

Never make the player stand literally beneath center chassis.

- left/right slots use matching side.
- center uses side nearest player.
- front/mid/rear controls longitudinal point.

- [ ] **3.6 In-game acceptance**

Test sedan, SUV, sport, van, truck, motorcycle rejection.

- [ ] **3.7 Commit**

```bash
git add config/vehicles.lua client/vehicle.lua
git commit -m "feat: add vehicle eligibility and underbody archetypes"
```

---

# Task 4: Object catalog and NUI sanitization

**Files**
- Create: `config/objects.lua`
- Create: `shared/sanitize.lua`
- Create: `tests/lua/generation_test.lua`

**Schema**

```lua
{
    id = 'loose_undertray',
    category = 'common',
    ambientWeight = 1.0,
    ambientEnabled = true,
    playerPlaceable = false,
    visualId = 'loose_undertray',
    allowedSlots = {
        'front_left', 'front_center', 'front_right',
        'mid_left', 'mid_center', 'mid_right',
        'rear_left', 'rear_center', 'rear_right'
    },
    renderScale = 1.0,
    discoveryHoldMs = 1200,
    removable = true,
    removalDurationMs = 2000,
    requiredTool = nil,
    ttlPolicy = 'common_ambient',
    examination = {
        heading = 'LOOSE UNDERBODY PANEL',
        lines = {
            'A plastic underbody panel appears partially detached.',
            'No obvious threat indicators are visible.'
        },
        warning = nil
    }
}
```

- [ ] **4.1 Populate exact IDs**

Common:
- `loose_undertray`
- `road_debris`
- `heat_shield_fragment`
- `loose_cable_clip`
- `old_service_tag`
- `harmless_electronic_junk`

Suspicious:
- `magnetic_electronic_module`
- `unknown_wired_module`
- `sealed_small_package`

Illegal:
- `concealed_contraband_pack`
- `concealed_narcotics_pack`

Critical:
- `hazardous_wired_assembly`

Use this exact initial behavior matrix:

| definitionId | ambientEnabled | playerPlaceable | removable | ttlPolicy | removalDurationMs |
|---|---:|---:|---:|---|---:|
| `loose_undertray` | true | false | true | `common_ambient` | 2000 |
| `road_debris` | true | false | true | `common_ambient` | 2000 |
| `heat_shield_fragment` | true | false | true | `common_ambient` | 2000 |
| `loose_cable_clip` | true | false | true | `common_ambient` | 2000 |
| `old_service_tag` | true | false | true | `common_ambient` | 2000 |
| `harmless_electronic_junk` | true | false | true | `common_ambient` | 2000 |
| `magnetic_electronic_module` | true | true | true | `none` | 5000 |
| `unknown_wired_module` | true | true | true | `none` | 5000 |
| `sealed_small_package` | true | true | true | `none` | 5000 |
| `concealed_contraband_pack` | true | true | true | `none` | 5000 |
| `concealed_narcotics_pack` | true | true | true | `none` | 5000 |
| `hazardous_wired_assembly` | true | true | false | `none` | 0 |

`playerPlaceable=true` means “eligible for a trusted server-issued placement authorization”; it does **not** mean a client may freely create the object.

- [ ] **4.2 Enforce category rules**

- common: `ttlPolicy='common_ambient'`
- suspicious/illegal/critical: `ttlPolicy='none'`
- critical: `removable=false`
- dangerous examination is descriptive only; no real-world construction/disassembly instructions.

- [ ] **4.3 Implement NUI sanitizer**

Unexamined payload may include only:

```lua
{
    instanceId = 'uvim_7f3a91c2',
    visualId = 'magnetic_electronic_module',
    x = 0.68,
    y = 0.44,
    rotation = 12,
    scale = 0.9,
    discoveryHoldMs = 1200
}
```

Do not include category/source/removability/tool/weights/persistent identity.

- [ ] **4.4 Write sanitizer tests and run**

```bash
lua tests/lua/run.lua
```

- [ ] **4.5 Commit**

```bash
git add config/objects.lua shared/sanitize.lua tests/lua/generation_test.lua
git commit -m "feat: define underbody object catalog"
```

---

# Task 5: Server-authoritative ambient generation

**Files**
- Create: `server/generation.lua`
- Extend: `tests/lua/generation_test.lua`

**Interfaces**

```lua
UVIM.Generation.profileFor(kind) -> profile
UVIM.Generation.generateAmbient(kind, rng, now) -> state
UVIM.Generation.createInstance(definition, source, slot, rng, now) -> instance
```

`rng()` returns `[0,1)` and is injected in tests.

- [ ] **5.1 Test profile selection**

Invalid/unknown kind must fall back to `unknown`, never NPC.

- [ ] **5.2 Test presence boundaries**

```text
NPC:    roll 0.1799 => present
NPC:    roll 0.18   => absent
Player: roll 0.0599 => present
Player: roll 0.06   => absent
```

Use strict `< chance`.

- [ ] **5.3 Test category selection**

Ordered categories:

```lua
{ 'common', 'suspicious', 'illegal', 'critical' }
```

- [ ] **5.4 Implement generation state**

```lua
{
    generatedAmbient = true,
    generatedAt = now,
    objects = {}
}
```

Zero or one ambient object only.

- [ ] **5.5 Instance shape**

```lua
{
    instanceId = 'uvim_<unique>',
    definitionId = 'road_debris',
    source = 'ambient_npc',
    slot = 'rear_left',
    x = 0.23,
    y = 0.79,
    rotation = -8,
    scale = 1.0,
    createdAt = now,
    expiresAt = nil
}
```

- [ ] **5.6 Add statistical smoke check**

100,000 deterministic samples:
- print approximate frequencies,
- use broad non-flaky sanity bands only.

- [ ] **5.7 Commit**

```bash
lua tests/lua/run.lua
git add server/generation.lua tests/lua/generation_test.lua
git commit -m "feat: add conservative ambient generation"
```

---

# Task 6: Authoritative registry

**Files**
- Create: `server/registry.lua`
- Create: `tests/lua/registry_test.lua`

**Interfaces**

```lua
UVIM.Registry.getOrCreate(vehicleContext, now, rng)
UVIM.Registry.getObject(vehicleContext, instanceId)
UVIM.Registry.addPlayerPlaced(vehicleContext, definitionId, slot, now, rng)
UVIM.Registry.removeObject(vehicleContext, instanceId)
UVIM.Registry.cleanupEntity(sessionKey)
UVIM.Registry.resetAmbient(persistentId)
UVIM.Registry.clearPersistentVehicle(persistentId, mode)
```

Vehicle context:

```lua
{
    kind = 'npc' | 'player' | 'unknown',
    netId = 123,
    entitySessionKey = 'entity_123_7f3a91c2',
    persistentId = nil | 'garage_vehicle_18427'
}
```

`entitySessionKey` is created server-side the first time an NPC/unknown network ID is tracked:

```text
entity_<netId>_<randomToken>
```

Maintain a `sessionByNetId` map. The 60-second cleanup checks tracked entities; when the entity no longer exists, delete the session key, registry state, ownership mapping, and `sessionByNetId` entry. Never accept `entitySessionKey` from a client.

- [ ] **6.1 Test independent stores**

```lua
local npcStates = {}
local unknownStates = {}
local persistentStates = {}
```

Never mix them.

- [ ] **6.2 Test no reroll**

If `generatedAmbient=true`, a second lookup never calls generator again even if objects is empty.

- [ ] **6.3 Player persistence identity semantics**

Same `persistentId` returns same state even if network ID changed.

- [ ] **6.4 Player placement**

Server forces:
- valid definition,
- `playerPlaceable=true`,
- source=`player_placed`,
- fresh `instanceId`.

Placement does not modify `generatedAmbient`.

- [ ] **6.5 Removal**

Return `(true, removedInstance)` or `(false, 'not_found')`.

- [ ] **6.6 Run and commit**

```bash
lua tests/lua/run.lua
git add server/registry.lua tests/lua/registry_test.lua
git commit -m "feat: add authoritative underbody registry"
```

---

# Task 7: Trusted ownership resolution

**Files**
- Create: `server/ownership.lua`
- Create skeleton: `server/api.lua`
- Extend: `tests/lua/registry_test.lua`

**Interfaces**

```lua
UVIM.Ownership.resolve(netId) -> table `{ kind = string, persistentId = string|nil }`
exports.uvim:SetVehicleIdentity(netId, kind, persistentId)
exports.uvim:ClearVehicleIdentity(netId)
```

- [ ] **7.1 Default to unknown**

```lua
{ kind = 'unknown', persistentId = nil }
```

Never default to NPC.

- [ ] **7.2 Implement server-side registration**

Validation:
- positive numeric `netId`,
- valid kind,
- `player` requires non-empty stable `persistentId`,
- `npc/unknown` discard persistentId.

- [ ] **7.3 Entity-lifetime cleanup**

Network-ID identity mapping is deleted when entity ends. Persistent state keyed by `persistentId` remains.

- [ ] **7.4 Do not trust client ownership claims**

No client event may set `kind` or `persistentId`.

- [ ] **7.5 Commit**

```bash
git add server/ownership.lua server/api.lua
git commit -m "feat: add trusted vehicle ownership resolution"
```

---

# Task 8: JSON persistence, backup recovery, TTL cleanup

**Files**
- Create: `server/persistence.lua`
- Create: `tests/lua/persistence_test.lua`
- Modify: `server/registry.lua`
- Create/Modify: `server/main.lua`

**Interfaces**

```lua
UVIM.Persistence.load()
UVIM.Persistence.markDirty()
UVIM.Persistence.flush(force)
UVIM.Persistence.cleanupExpired(now)
UVIM.Persistence.shutdown()
```

- [ ] **8.1 Write adapter-driven tests**

Internal adapter:

```lua
{
    read = function(path)
        return memory[path]
    end,
    write = function(path, content)
        memory[path] = content
        return true
    end
}
```

Test:
- valid primary,
- corrupt primary + valid backup,
- both invalid => empty schema,
- schema mismatch rejected,
- common TTL expires,
- generatedAmbient remains true,
- player_placed never expires.

- [ ] **8.2 Disk root format**

```json
{
  "schemaVersion": 1,
  "vehicles": {
    "garage_vehicle_18427": {
      "generatedAmbient": true,
      "generatedAt": 1788460000,
      "objects": []
    }
  }
}
```

Never persist network IDs/session tokens.

- [ ] **8.3 Backup-first flush**

1. encode current state,
2. preserve current valid primary as backup,
3. write new primary,
4. clear dirty only after success.

A failed write keeps dirty state true.

- [ ] **8.4 Debounce**

Mutations inside `Config.PersistenceDebounceMs` collapse into one write.

- [ ] **8.5 Resource stop**

Force flush on own resource stop.

- [ ] **8.6 Cleanup every 60s**

Remove expired common ambient only. Do not reset ambient generation.

- [ ] **8.7 Run/commit**

```bash
lua tests/lua/run.lua
git add server/persistence.lua server/registry.lua server/main.lua tests/lua/persistence_test.lua
git commit -m "feat: persist player underbody state safely"
```

---

# Task 9: Security, active sessions, removal tokens

**Files**
- Create: `server/security.lua`
- Modify: `server/api.lua`

**Interfaces**

```lua
UVIM.Security.allow(source, action, nowMs)
UVIM.Security.beginInspection(source, netId, sessionId, nowMs)
UVIM.Security.endInspection(source)
UVIM.Security.issueRemovalToken(source, context, instanceId, nowMs)
UVIM.Security.consumeRemovalToken(source, token, nowMs)
```

- [ ] **9.1 Rate limits**

```lua
local limits = {
    start_inspection = { windowMs = 3000, max = 3 },
    examine = { windowMs = 2000, max = 8 },
    place = { windowMs = 5000, max = 4 },
    remove = { windowMs = 5000, max = 4 }
}
```

Reject; do not auto-kick.

- [ ] **9.2 Active inspection**

```lua
activeInspections[source] = {
    sessionId = 'inspect_7f3a91c2',
    netId = 123,
    startedAt = nowMs
}
```

One per player.

- [ ] **9.3 One-time token payload**

```lua
{
    source = source,
    netId = netId,
    vehicleKey = vehicleKey,
    instanceId = instanceId,
    slot = slot,
    expiresAt = nowMs + Config.RemovalTokenTtlMs
}
```

Source/vehicle/object/expiry bound.

- [ ] **9.4 Invalidate related tokens on removal**

All tokens for removed object become invalid.

- [ ] **9.5 `playerDropped` cleanup**

Clear session, limits, tokens.

- [ ] **9.6 Commit**

```bash
git add server/security.lua server/api.lua
git commit -m "feat: secure inspection and removal requests"
```

---

# Task 10: Client inspection lifecycle and interruption cleanup

**Files**
- Create: `client/inspection.lua`
- Create: `client/animation.lua`
- Create: `client/nui.lua`
- Create: `client/main.lua`

**Interfaces**

Client exports are implemented with these exact signatures:

```lua
exports('StartInspection', function()
    return UVIM.Inspection.requestStart()
end)

exports('IsInspecting', function()
    return UVIM.Inspection.isActive()
end)
```

Internal client interfaces:

```lua
UVIM.Inspection.requestStart() -> boolean
UVIM.Inspection.start(vehicle, payload) -> boolean
UVIM.Inspection.stop(reason) -> nil
UVIM.Inspection.isActive() -> boolean
```

- [ ] **10.1 Explicit state machine**

```text
idle
requesting
animating
open
closing
```

Reject invalid transitions.

- [ ] **10.2 Local entry validation**

- alive,
- on foot,
- not ragdolled,
- idle,
- eligible vehicle within 3m,
- speed <= 0.25m/s.

- [ ] **10.3 Request server payload**

Client submits only network ID.

Server:
- verifies vehicle,
- coarse distance,
- ownership,
- state generation,
- active session,
- sanitized objects,
- archetype.

- [ ] **10.4 Animation wrapper**

Keep all animation/scenario details in `client/animation.lua`.

Requirements:
- starts one mechanic/inspection-style loop,
- can be cleanly cancelled,
- optional cosmetic prop from `Config.InspectionPropModel`,
- prop failure never blocks gameplay,
- prop is deleted on every exit.

The cosmetic prop is optional by design so code remains self-contained without requiring a custom streamed 3D asset.

- [ ] **10.5 NUI focus**

Open only after authoritative response:

```lua
SetNuiFocus(true, true)
SendNUIMessage({
    action = 'openInspection',
    sessionId = payload.sessionId,
    archetype = payload.archetype,
    deviceId = payload.deviceId,
    objects = payload.objects,
    zoomLevels = UVIM.Constants.ZoomLevels
})
```

Every close:

```lua
SetNuiFocus(false, false)
SendNUIMessage({ action = 'closeInspection' })
```

- [ ] **10.6 250ms active-only monitor**

Abort if:
- vehicle missing,
- speed > 0.5,
- distance > 4m,
- dead,
- ragdoll,
- in vehicle.

- [ ] **10.7 Idempotent cleanup**

Calling stop twice is harmless.

- [ ] **10.8 Manual tests**

ESC, drive-away, ragdoll, death, resource restart.

- [ ] **10.9 Commit**

```bash
git add client/inspection.lua client/animation.lua client/nui.lua client/main.lua
git commit -m "feat: add inspection session lifecycle"
```

---

# Task 11: Realistic inspection-camera NUI and local SVG assets

**Files**
- Create: `ui/index.html`
- Create: `ui/css/app.css`
- Create: `ui/js/render.js`
- Create all underbody/object SVG assets.

**Interface**

```js
mountInspection(payload)
unmountInspection()
renderObjects(objects)
showExamination(payload)
setZoomLabel(value)
setSignalGlitch(active)
```

- [ ] **11.1 DOM layers**

```text
#uvim-root
  #feed
    #underbody-stage
      #underbody-image
      #object-layer
    #lens-light
    #vignette
    #noise
    #chromatic-overlay
    #hud
      #device-id
      #rec
      #clock
      #signal
      #zoom
    #examine-prompt
    #examination-card
```

- [ ] **11.2 Author five distinct underbody SVGs**

`sedan.svg`
- wheels,
- engine/undertray,
- exhaust tunnel,
- tank,
- rear suspension.

`suv.svg`
- larger frame,
- driveshaft,
- differential,
- larger gaps.

`van.svg`
- long flat floor,
- elongated exhaust,
- large tank area.

`truck.svg`
- ladder frame,
- driveshaft,
- rear differential,
- heavy rear axle.

`sport.svg`
- aerodynamic undertray,
- tight tunnel,
- reduced exposed parts.

No remote/hotlinked art.

- [ ] **11.3 Author twelve object SVGs**

Subtle, no labels, no red outlines.

- [ ] **11.4 CSS camera treatment**

Required:
- nearly black background,
- dark stage,
- radial illumination,
- mild desaturation/contrast,
- subtle vignette,
- subtle noise,
- very light chromatic offset,
- restrained technical HUD.

- [ ] **11.5 Examination card**

Small, readable, non-dominant. Never category label.

- [ ] **11.6 Responsive checks**

1280×720, 1920×1080, 2560×1440, 3440×1440.

- [ ] **11.7 Commit**

```bash
git add ui
git commit -m "feat: build inspection camera interface"
```

---


# Task 12: Free-pan and zoom without pointer-lock

**Files**
- Create: `ui/js/pan.js`
- Create: `tests/nui/pan.test.mjs`
- Create/Modify: `ui/js/app.js`
- Modify: `ui/js/render.js`

**Interfaces**

```js
createPanController(options)
normalizedPointer(x, y, width, height)
velocityFromPointer(nx, ny, deadzone, maxSpeed)
clampPan(pan, bounds)
nextZoom(current, wheelDirection, levels)
```

- [ ] **12.1 Write Node tests**

Run:

```bash
node --test tests/nui/pan.test.mjs
```

Test:
- viewport center => zero velocity,
- pointer inside deadzone => zero velocity,
- pointer near edge => near max velocity,
- velocity sign correct,
- pan bounds clamp,
- wheel cycles 1.0 -> 1.5 -> 2.0,
- reverse cycles down.

- [ ] **12.2 Implement exact velocity curve**

```js
function axisVelocity(value, deadzone, maxSpeed) {
  const magnitude = Math.abs(value);
  if (magnitude <= deadzone) return 0;

  const t = (magnitude - deadzone) / (1 - deadzone);
  return Math.sign(value) * Math.pow(t, 1.6) * maxSpeed;
}
```

Defaults:
- deadzone: `0.15`
- max speed: approximately `420 CSS px/s` at 1x
- smooth acceleration/deceleration via frame-time-aware lerp.

- [ ] **12.3 Use pointer position as inspection-light location**

Hide normal cursor only while inspection is open.

`#lens-light` follows pointer position so there is still visible spatial feedback.

- [ ] **12.4 Pan via `requestAnimationFrame`**

The animation loop exists only while NUI is open.

Do not use a permanent `setInterval`.

- [ ] **12.5 Zoom**

Mouse wheel:
- prevent normal page scroll,
- move among `1.0`, `1.5`, `2.0`,
- recalculate stage bounds,
- clamp pan after zoom,
- never expose blank space outside the underbody stage.

- [ ] **12.6 Do not use Pointer Lock**

Do not call `requestPointerLock()`.

- [ ] **12.7 Run/commit**

```bash
node --test tests/nui/pan.test.mjs
git add ui/js/pan.js ui/js/app.js ui/js/render.js tests/nui/pan.test.mjs
git commit -m "feat: add free pan and zoom controls"
```

---

# Task 13: Manual discovery and examination

**Files**
- Create: `ui/js/discovery.js`
- Create: `tests/nui/discovery.test.mjs`
- Modify: `ui/js/app.js`
- Modify: `client/nui.lua`
- Modify: `server/api.lua`

**Interfaces**

```js
distance(a, b)
isDiscoverable(objectRect, lens, viewport, config)
advanceDiscovery(state, isClear, deltaMs, holdMs)
```

NUI callback:

```text
examineObject
```

- [ ] **13.1 Write discovery tests**

Cover:
- outside lens => no progress,
- inside lens => progress,
- 1200ms clear view => discovered,
- leaving clear condition resets to 0,
- discovered remains discovered for current panel session,
- mostly offscreen object cannot be discovered.

Reset-to-zero is the V1 rule; do not implement decay complexity.

- [ ] **13.2 Per-object local state**

```js
{
  [instanceId]: {
    elapsedMs: 0,
    discovered: false
  }
}
```

This is local current-session UI state only.

- [ ] **13.3 Use rendered positions**

Discovery must use actual post-transform DOM screen position, not raw normalized X/Y.

- [ ] **13.4 Subtle prompt**

Only when discovered and lens remains sufficiently near:

```text
[E] Examine
```

No item name.

- [ ] **13.5 NUI callback**

Browser request:

```js
fetch(`https://${GetParentResourceName()}/examineObject`, {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json; charset=UTF-8'
  },
  body: JSON.stringify({ instanceId })
})
```

`client/nui.lua` must always call its callback:

```lua
cb({ ok = true })
```

or a structured failure.

- [ ] **13.6 Server examination validation**

Server checks:
- rate limit,
- active inspection,
- source/session match,
- requested object exists in current vehicle context,
- object was part of current inspection state.

Return only configured examination content.

- [ ] **13.7 Removal authorization**

If object is removable:
- issue one short-lived token,
- return client-safe authorization data:
  - token,
  - slot,
  - expiry,
  - generic removable flag.

If critical:
- return examination only,
- no token.

- [ ] **13.8 Cache authorization client-side**

```lua
{
    token = 'rm_9c2e7f41a6d3',
    netId = 123,
    instanceId = 'uvim_7f3a91c2',
    slot = 'rear_left',
    expiresAt = 1788460060000
}
```

Removal interaction does not start until NUI closes.

- [ ] **13.9 Test/commit**

```bash
node --test tests/nui/discovery.test.mjs
git add ui/js/discovery.js ui/js/app.js client/nui.lua server/api.lua tests/nui
git commit -m "feat: add manual discovery and examination"
```

---

# Task 14: Trusted player object placement

**Files**
- Create: `client/placement.lua`
- Modify: `server/api.lua`
- Modify: `server/security.lua`
- Modify: `server/registry.lua`
- Create/Modify: `client/debug.lua`
- Create/Modify: `server/debug.lua`

**Public production interface**

```lua
exports('RequestPlacement', function(source, definitionId)
    -- returns: boolean ok, string|nil authorizationIdOrReason
end)
```

This is a **server export** intended to be called by a trusted inventory/gameplay resource after that resource has decided the player is allowed to place the item.

**Internal flow**

```text
trusted server resource
  ↓
exports.uvim:RequestPlacement(source, definitionId)
  ↓
UVIM creates short-lived placement authorization
  ↓
uvim:client:startAuthorizedPlacement(authId, definitionId)
  ↓
client finds vehicle + infers slot + animates
  ↓
uvim:server:commitPlacement(authId, netId, slot)
  ↓
server revalidates and consumes authorization
  ↓
player_placed instance created
```

- [ ] **14.1 Add placement authorization to `server/security.lua`**

Authorization payload:

```lua
{
    authorizationId = 'pl_4bd193fa',
    source = source,
    definitionId = 'magnetic_electronic_module',
    expiresAt = nowMs + 30000,
    consumed = false
}
```

Rules:
- 30-second default expiry.
- source-bound.
- definition-bound.
- one-time.
- server-created only.
- consumed only on successful placement commit.
- invalidated on `playerDropped`.

- [ ] **14.2 Implement server `RequestPlacement` export**

Validate:
- source is an active player,
- definition exists,
- `playerPlaceable=true`,
- rate limit permits request.

Create authorization and trigger:

```text
uvim:client:startAuthorizedPlacement
```

with only authorization ID and definition ID.

Return `(true, authorizationId)`.

On failure return `(false, reason)`.

- [ ] **14.3 Do not expose unrestricted production client placement export**

There must be no production client API that lets an arbitrary client select a definition and create it without server authorization.

Debug mode may request authorization through the debug server command.

- [ ] **14.4 Client target**

After authorized event:
- player alive/on foot,
- nearest eligible vehicle within 3m,
- speed <= 0.25m/s.

If no valid target, send cancellation result to server so authorization is invalidated.

- [ ] **14.5 Infer slot**

Use physical player position relative to vehicle. No placement-grid UI.

- [ ] **14.6 Placement animation**

2–3 seconds.

Abort for:
- vehicle movement,
- player moves away,
- death/ragdoll,
- entity disappears.

- [ ] **14.7 Commit request is minimal**

Client sends:

```lua
{
    authorizationId = 'pl_4bd193fa',
    netId = 123,
    slot = 'rear_left'
}
```

Client does **not** send definition ID during commit. Server reads definition ID from the authorization.

Server validates:
- authorization valid/not expired/not consumed,
- same source,
- target vehicle exists,
- coarse player distance,
- slot enum,
- definition still placeable,
- ownership context.

Then:
- create `player_placed` instance,
- persist if known player-owned,
- consume authorization,
- emit local server event:

```text
uvim:placementResult
```

arguments:

```text
source, authorizationId, definitionId, success=true, reason=nil
```

- [ ] **14.8 Failure result event**

On cancelled/failed placement, emit the same local server event with:

```text
success=false
reason=<stable_reason_code>
```

This lets an external inventory bridge implement refund behavior if it consumed an item before calling UVIM.

Stable reasons:
- `no_vehicle`
- `vehicle_moved`
- `player_invalid`
- `authorization_expired`
- `authorization_invalid`
- `definition_invalid`
- `too_far`
- `cancelled`

- [ ] **14.9 Debug placement uses same production path**

When debug is enabled:

```text
/uvim_place <definitionId>
```

server debug handler calls `RequestPlacement` internally. No bypass.

- [ ] **14.10 Manual test**

Test all nine inferred slots and:
- expired auth,
- replayed auth,
- wrong source,
- invalid definition,
- moving target,
- player disconnect,
- critical placement in debug/trusted flow.

- [ ] **14.11 Commit**

```bash
git add client/placement.lua client/debug.lua server/debug.lua server/api.lua server/security.lua server/registry.lua
git commit -m "feat: add authorized player underbody placement"
```

---

# Task 15: World-side Remove Object interaction

**Files**
- Create: `client/removal.lua`
- Modify: `server/api.lua`
- Modify: `server/security.lua`
- Modify: `server/registry.lua`

**Interfaces**

```lua
UVIM.Removal.arm(auth)
UVIM.Removal.cancel(reason)
```

Server operations:
- `beginRemove(token)`
- `finishRemove(token)`

- [ ] **15.1 Arm only after NUI closes**

No world remove prompt while inspection UI is still open.

- [ ] **15.2 Reachable interaction point**

Use model dimensions and logical slot.

Prompt range target: ~1.5m.

Default UX:

```text
[E] Remove Object
```

No visible 3D marker by default.

- [ ] **15.3 Cancel invalid context**

Cancel if:
- token expires,
- vehicle disappears,
- vehicle moves,
- player farther than 5m,
- player enters vehicle,
- server reports object removed.

- [ ] **15.4 Two-phase authoritative removal**

Flow:

```text
E pressed
  ↓
client -> beginRemove(token)
  ↓
server validates token/object/distance/tool
  ↓
server returns durationMs
  ↓
client plays generic animation/progress
  ↓
client -> finishRemove(token)
  ↓
server revalidates elapsed time/object/distance
  ↓
server removes + persists + invalidates tokens
```

Client never chooses duration.

- [ ] **15.5 Timing validation**

Server records begin timestamp.

At finish:
- reject if finish occurs materially before authorized duration,
- allow a small network tolerance,
- re-check player/vehicle/object.

Do not implement millisecond-perfect anti-cheat that causes false positives; use a practical tolerance such as ~250ms.

- [ ] **15.6 Critical behavior**

Critical:
- examination succeeds,
- no generic removal authorization,
- no remove prompt.

- [ ] **15.7 Concurrent inspectors**

Track active inspectors by vehicle.

When object removed:
- notify only players actively inspecting that vehicle,
- NUI removes object immediately,
- open examination card for that object closes cleanly,
- stale tokens fail.

- [ ] **15.8 Race test**

Two players discover same object.
A removes.
B cannot remove with stale token.

- [ ] **15.9 Commit**

```bash
git add client/removal.lua server/api.lua server/security.lua server/registry.lua
git commit -m "feat: add secure post-inspection removal"
```

---

# Task 16: Optional tool resolver

**Files**
- Modify: `config/shared.lua`
- Modify: `server/api.lua`
- Modify: `README.md`

**Contract**

```lua
Config.ToolCheck = {
    resource = nil,
    export = nil
}
```

Expected trusted external export:

```lua
Configured server export contract: `HasItem(source, toolName) -> boolean` on the resource named by `Config.ToolCheck.resource`.
```

- [ ] **16.1 Implement safe resolver**

Rules:
- `requiredTool=nil` => pass.
- required tool + no integration => fail `tool_check_unavailable`.
- resource not started => fail.
- export error => fail and debug-log.
- never trust client inventory.

- [ ] **16.2 Keep default standalone**

Built-in definitions may use `requiredTool=nil` so fresh installation works.

- [ ] **16.3 Document optional use**

Example server owner can set an object definition:

```lua
requiredTool = 'screwdriver'
```

only after configuring resolver.

- [ ] **16.4 Commit**

```bash
git add config/shared.lua server/api.lua README.md
git commit -m "feat: add optional server-side tool checks"
```

---

# Task 17: Reset/service APIs and cleanup semantics

**Files**
- Modify: `server/api.lua`
- Modify: `server/registry.lua`
- Modify: `server/persistence.lua`
- Extend: `tests/lua/registry_test.lua`
- Extend: `tests/lua/persistence_test.lua`

**Server exports**

```lua
ResetAmbient(persistentId)
ClearVehicleObjects(persistentId, mode)
ServiceVehicle(persistentId, options)
GetVehicleState(persistentId)
```

- [ ] **17.1 Exact clear modes**

```text
all
ambient_only
common_ambient_only
```

Reject missing/invalid mode.

- [ ] **17.2 Exact service behavior**

Options:

```lua
{
    removeCommonAmbient = true,
    resetAmbientGeneration = false
}
```

Default:
- remove common ambient clutter,
- preserve suspicious/illegal/critical,
- preserve player_placed,
- keep generatedAmbient=true.

Only explicit reset permits a future ambient roll.

- [ ] **17.3 Deep-copy query state**

`GetVehicleState` returns a copy, never the internal mutable table.

- [ ] **17.4 Regression tests**

Service must not accidentally delete:
- player tracker-like device,
- player contraband,
- player critical object.

- [ ] **17.5 Commit**

```bash
git add server/api.lua server/registry.lua server/persistence.lua tests/lua
git commit -m "feat: add vehicle service and reset APIs"
```

---

# Task 18: Debug tooling isolated from production

**Files**
- Modify: `client/debug.lua`
- Modify: `server/debug.lua`

**Commands when and only when `Config.Debug.enabled=true`**

```text
/uvim_inspect
/uvim_place <definitionId>
/uvim_dump
/uvim_reset
/uvim_forcekind npc|player|unknown [persistentId]
```

- [ ] **18.1 `/uvim_inspect`**

Uses same public path. No bypass.

- [ ] **18.2 Force kind**

Development-only trusted override for current target.

Must not execute when debug false.

- [ ] **18.3 Dump**

Print:
- kind,
- generatedAmbient,
- definition IDs,
- source,
- slot,
- expiry.

Never print removal tokens.

- [ ] **18.4 Reset**

Target current debug vehicle only.

- [ ] **18.5 Production verification**

Set debug false and confirm commands are absent/nonfunctional.

- [ ] **18.6 Commit**

```bash
git add client/debug.lua server/debug.lua
git commit -m "chore: add gated uvim development tools"
```

---

# Task 19: Callback, restart, stale-entity and duplicate-request hardening

**Files**
- Modify: `client/nui.lua`
- Modify: `client/inspection.lua`
- Modify: `client/placement.lua`
- Modify: `client/removal.lua`
- Modify: `server/api.lua`
- Modify: `server/main.lua`

- [ ] **19.1 Audit every NUI callback**

Every code path:

```lua
cb({ ok = true })
```

or:

```lua
cb({ ok = false, error = 'invalid_session' })
```

No early return without callback.

- [ ] **19.2 Client resource-stop cleanup**

On own resource stop:
- clear NUI focus,
- hide UI,
- stop animation,
- delete cosmetic prop,
- clear placement/removal/inspection state.

- [ ] **19.3 Server stop**

Force persistence flush.

- [ ] **19.4 Stale network IDs**

Before client use:
- `NetworkDoesEntityExistWithNetworkId`
- convert only when valid.

Abort gracefully otherwise.

- [ ] **19.5 Never persist by plate alone**

Plate may be UI/debug context but never trusted player persistence identity.

- [ ] **19.6 Idempotency**

Double press cannot:
- start two sessions,
- place twice,
- finish remove twice.

- [ ] **19.7 Commit**

```bash
git add client server
git commit -m "fix: harden uvim lifecycle and callbacks"
```

---

# Task 20: Performance pass

**Files**
- Modify only files proven necessary by profiling.
- Update `README.md` with performance notes.

- [ ] **20.1 Audit high-frequency loops**

Search:

```text
Wait(0)
Citizen.Wait(0)
setInterval
```

Every high-frequency loop must be session-scoped.

- [ ] **20.2 Idle rules**

No:
- world vehicle enumeration,
- continuous nearest vehicle scans,
- hidden NUI animation,
- idle interaction markers.

- [ ] **20.3 Server cleanup**

60s default only.

- [ ] **20.4 NUI lifecycle**

`requestAnimationFrame` starts on open, stops on close.

No listener duplication after repeated open/close.

- [ ] **20.5 FiveM profiler**

Profile:
- idle,
- UI open,
- 2x zoom pan,
- 20 sequential inspections,
- two players if possible.

Acceptance:
- negligible idle work,
- no thread/listener accumulation.

- [ ] **20.6 Commit fixes if any**

```bash
git commit -am "perf: eliminate uvim idle work"
```

---

# Task 21: Full test matrix

**Files**
- Create: `docs/UVIM_TEST_MATRIX.md`

- [ ] **21.1 Inspection entry**

- eligible sedan
- no vehicle
- too far
- moving
- motorcycle
- dead
- inside vehicle
- double start

- [ ] **21.2 Ownership**

- known NPC
- known player stable ID
- unknown
- unknown conservative
- player ID survives net ID change

- [ ] **21.3 Ambient**

- empty
- common
- suspicious
- illegal
- critical
- no reroll second inspection
- generated-empty still empty

- [ ] **21.4 Persistence**

- player survives `restart uvim`
- corrupt primary recovers backup
- common TTL expires
- expiry does not reroll
- player_placed survives restart
- NPC disappears with entity

- [ ] **21.5 NUI**

- five archetypes
- pan all directions
- all zooms
- 1280×720
- 1920×1080
- 2560×1440
- ultrawide
- ESC
- no label before examine
- no progress bar
- fast sweep not instant discover

- [ ] **21.6 Interruption**

- vehicle moves
- despawn
- player displaced
- ragdoll
- death
- resource restart

- [ ] **21.7 Placement**

Test all 9 slots plus:
- invalid definition
- non-placeable
- moving target
- duplicate request

- [ ] **21.8 Removal**

- common
- suspicious
- illegal
- critical rejected
- token expiry
- token replay
- move away
- vehicle moves
- concurrent removal
- stale token
- tool missing
- resolver unavailable

- [ ] **21.9 Automated suites**

```bash
lua tests/lua/run.lua
node --test tests/nui/*.test.mjs
```

All must pass.

- [ ] **21.10 Regression discipline**

For any logic defect:
1. add failing regression test when feasible,
2. reproduce,
3. minimal fix,
4. rerun targeted,
5. rerun neighboring cases.

- [ ] **21.11 Commit**

```bash
git add docs/UVIM_TEST_MATRIX.md .
git commit -m "test: complete uvim release matrix"
```

---

# Task 22: Documentation and integration examples

**Files**
- Complete: `README.md`

- [ ] **22.1 Installation**

Explain:
- resource copy,
- `ensure uvim`,
- no mandatory dependency,
- debug false.

- [ ] **22.2 Probability semantics**

Explicitly document:

```text
objectPresentChance is rolled first.
categoryWeights are evaluated only if an object is selected.
```

Warn that raising player/unknown critical values can produce unwanted random RP.

- [ ] **22.3 Ownership integration**

Player:

```lua
exports.uvim:SetVehicleIdentity(netId, 'player', tostring(databaseVehicleId))
```

NPC:

```lua
exports.uvim:SetVehicleIdentity(netId, 'npc')
```

Unknown: no call.

Explain why plate alone is not stable/trusted enough.

- [ ] **22.4 Inspection**

```lua
local started = exports.uvim:StartInspection()
```

- [ ] **22.5 Placement**

Trusted server integration:

```lua
local ok, authorizationIdOrReason = exports.uvim:RequestPlacement(
    source,
    'magnetic_electronic_module'
)
```

Explain:
- caller decides whether the player owns/is allowed to use the item,
- UVIM owns placement authorization and commit security,
- caller may listen to local server event `uvim:placementResult` to implement refund behavior after a failed placement.

- [ ] **22.6 Service/reset APIs**

Document all clear modes and preservation rules.

- [ ] **22.7 Scope boundary**

Include:

```text
UVIM detects, examines, places, persists, and generically removes under-vehicle objects.
It does not provide bomb disposal, live GPS tracking, evidence processing, dispatch, or crafting.
```

- [ ] **22.8 Commit**

```bash
git add README.md
git commit -m "docs: document uvim installation and APIs"
```

---

# Task 23: Release verification

- [ ] **23.1 Offline tests**

```bash
lua tests/lua/run.lua
node --test tests/nui/*.test.mjs
```

Expected:
- all PASS
- no hidden skipped failures.

- [ ] **23.2 FXServer start**

```text
refresh
ensure uvim
```

No dependency/Lua/NUI errors.

- [ ] **23.3 Restart stress**

Open/close at least 20 times, then:

```text
restart uvim
```

Verify:
- no stuck focus,
- no stuck ped,
- player persistent object remains,
- transient behavior remains correct.

- [ ] **23.4 Production config**

```lua
Config.Debug.enabled = false
```

Confirm debug tools unavailable.

- [ ] **23.5 Scope-creep search**

Search for accidental:
- dispatch,
- GPS tracking/blips,
- bomb minigame,
- evidence,
- XP,
- crafting,
- SQL dependency,
- world-enumeration idle loop.

Remove anything not approved.

- [ ] **23.6 Client-authority audit**

Server must not trust client:
- category
- source
- probability
- persistent ID
- TTL
- removability
- removal duration.

- [ ] **23.7 Final commit**

```bash
git add .
git commit -m "release: uvim 1.0.0"
```

---

# Required network event namespace

Use these semantic names consistently:

```text
uvim:server:requestInspection
uvim:server:endInspection
uvim:server:examineObject
uvim:server:commitPlacement
uvim:server:beginRemove
uvim:server:finishRemove

uvim:client:startAuthorizedPlacement
uvim:client:inspectionPayload
uvim:client:inspectionDenied
uvim:client:examinationResult
uvim:client:removalAuthorized
uvim:client:removalDenied
uvim:client:objectRemoved
```

If an internal callback abstraction is later used, keep these semantics in one mapping location rather than creating inconsistent names.

---

# Required public exports

## Client

```lua
exports('StartInspection', function()
    -- boolean: local flow accepted
end)

exports('IsInspecting', function()
    -- boolean
end)
```

## Server

```lua
exports('RequestPlacement', function(source, definitionId)
    -- returns: boolean ok, string|nil authorizationIdOrReason
end)

exports('SetVehicleIdentity', function(netId, kind, persistentId)
    -- returns: boolean ok, string|nil reason
end)

exports('ClearVehicleIdentity', function(netId)
    -- boolean
end)

exports('ResetAmbient', function(persistentId)
    -- returns: boolean ok, string|nil reason
end)

exports('ClearVehicleObjects', function(persistentId, mode)
    -- returns: boolean ok, string|nil reason
end)

exports('ServiceVehicle', function(persistentId, options)
    -- returns: boolean ok, string|nil reason
end)

exports('GetVehicleState', function(persistentId)
    -- deep copy or nil
end)
```

Never export internal mutable registry tables.

---

# Exact probability requirement

```lua
Config.Generation = {
    npc = {
        objectPresentChance = 0.18,
        categoryWeights = {
            common = 75.00,
            suspicious = 19.00,
            illegal = 5.00,
            critical = 1.00
        }
    },

    player = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    },

    unknown = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    }
}
```

`unknown` must never silently inherit NPC profile.

---

# Persistence invariants

The implementation must preserve every invariant:

1. `generatedAmbient` is independent from object count.
2. Removing ambient object does not reset `generatedAmbient`.
3. Expiring common clutter does not reset `generatedAmbient`.
4. Player placement does not set/clear `generatedAmbient`.
5. `player_placed` never gets automatic TTL.
6. Persistent state never uses network ID as primary key.
7. Unknown state never writes to disk.
8. NPC state never writes to disk.
9. Disk state includes schema version.
10. Corrupt primary attempts backup recovery.
11. Failed write keeps dirty state so a later retry is possible.
12. Resource restart does not re-roll known player state.
13. Persistent ID must come from trusted server integration.

---

# Removal security invariants

1. Examination of a removable object may issue a token.
2. Token binds one player + vehicle context + object.
3. Default expiry is 60 seconds.
4. `beginRemove` does not consume token.
5. `finishRemove` consumes it only after successful authoritative removal.
6. Replay fails.
7. Removing object invalidates all tokens for it.
8. Critical never gets generic token.
9. Server chooses duration.
10. Server checks distance at begin and finish.
11. Client progress completion alone never mutates state.
12. Tool ownership is checked server-side only.

---

# Exact object-state shape

Persistent/session object instance:

```lua
{
    instanceId = 'uvim_7f3a91c2',
    definitionId = 'magnetic_electronic_module',
    source = 'player_placed',
    slot = 'rear_left',
    x = 0.23,
    y = 0.79,
    rotation = -8,
    scale = 1.0,
    createdAt = 1788460000,
    expiresAt = nil
}
```

Vehicle state:

```lua
{
    generatedAmbient = true,
    generatedAt = 1788460000,
    objects = {
        -- instances
    }
}
```

Do not persist examination/discovery state.

---

# Exact sanitized NUI object payload

```lua
{
    instanceId = 'uvim_7f3a91c2',
    visualId = 'magnetic_electronic_module',
    x = 0.23,
    y = 0.79,
    rotation = -8,
    scale = 1.0,
    discoveryHoldMs = 1200
}
```

Forbidden in unexamined NUI payload:
- category
- source
- removable
- requiredTool
- weights
- persistentId
- TTL policy
- server vehicle key

---

# UX acceptance checklist

The implementation is not complete merely because logic works.

- [ ] dark low-light feed
- [ ] subtle lens illumination
- [ ] free pan
- [ ] smooth acceleration/deceleration
- [ ] 1x / 1.5x / 2x
- [ ] no normal mouse cursor while active
- [ ] visible lens/reticle provides pointer feedback
- [ ] subtle vignette
- [ ] subtle grain/noise
- [ ] restrained chromatic treatment
- [ ] small REC indicator
- [ ] small device ID
- [ ] timestamp
- [ ] small signal indicator
- [ ] no object glow
- [ ] no red outline
- [ ] no scan progress
- [ ] no threat score
- [ ] no object name before examination
- [ ] examination card readable but restrained
- [ ] short transition in/out
- [ ] no remote assets
- [ ] no front-end framework dependency

---

# Final Definition of Done

UVIM V1 is done only when:

- all offline tests pass,
- full FiveM test matrix passes,
- resource is standalone,
- unknown ownership is conservative,
- known player persistence survives restart,
- repeated inspection never re-rolls,
- player placement works,
- free pan/zoom works,
- discovery requires deliberate viewing,
- examination remains descriptive,
- removal occurs outside NUI and is secure,
- critical generic removal is impossible,
- NUI focus cleanup is reliable,
- resource restart cannot leave stuck state,
- idle performance is negligible,
- integrations are documented,
- debug is disabled by default,
- no out-of-scope subsystem was added.
