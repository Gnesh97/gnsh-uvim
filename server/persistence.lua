UVIM = UVIM or {}
UVIM.Persistence = {}

local PRIMARY_FILE = "data/player_vehicle_state.json"
local BACKUP_FILE = "data/player_vehicle_state.backup.json"

local dirty = false
local lastDirtyTime = 0

local function defaultRead(path)
    if LoadResourceFile and GetCurrentResourceName then
        return LoadResourceFile(GetCurrentResourceName(), path)
    end
    local f = io.open(path, "r")
    if not f then return nil end
    local content = f:read("*a")
    f:close()
    return content
end

local function defaultWrite(path, content)
    if SaveResourceFile and GetCurrentResourceName then
        return SaveResourceFile(GetCurrentResourceName(), path, content, -1)
    end
    local f = io.open(path, "w")
    if not f then return false end
    f:write(content)
    f:close()
    return true
end

local adapter = {
    read = defaultRead,
    write = defaultWrite
}

function UVIM.Persistence.setAdapter(customAdapter)
    if customAdapter then
        adapter = customAdapter
    else
        adapter = { read = defaultRead, write = defaultWrite }
    end
end

local function parseVehiclesPayload(raw)
    if not raw or raw == "" then return nil end
    local decoded = json.decode(raw)
    if not decoded or type(decoded) ~= "table" then return nil end
    if decoded.schemaVersion ~= UVIM.Constants.SchemaVersion then return nil end
    if type(decoded.vehicles) ~= "table" then return nil end
    return decoded.vehicles
end

function UVIM.Persistence.load()
    local primaryRaw = adapter.read(PRIMARY_FILE)
    local vehicles = parseVehiclesPayload(primaryRaw)

    if not vehicles then
        -- Primary failed/corrupted, attempt backup
        local backupRaw = adapter.read(BACKUP_FILE)
        vehicles = parseVehiclesPayload(backupRaw)
    end

    if not vehicles then
        -- Both invalid, initialize empty schema
        vehicles = {}
    end

    UVIM.Registry.loadPersistentData(vehicles)
    dirty = false
    return true
end

function UVIM.Persistence.markDirty()
    dirty = true
    lastDirtyTime = os.time()
end

function UVIM.Persistence.isDirty()
    return dirty
end

function UVIM.Persistence.flush(force)
    if not dirty and not force then
        return true
    end

    local vehicles = UVIM.Registry.dumpPersistentData()
    local payload = {
        schemaVersion = UVIM.Constants.SchemaVersion,
        vehicles = vehicles
    }

    local encoded = json.encode(payload)
    if not encoded or encoded == "" then
        return false
    end

    -- Backup-first flush: preserve current primary as backup
    local currentPrimary = adapter.read(PRIMARY_FILE)
    if currentPrimary and parseVehiclesPayload(currentPrimary) then
        adapter.write(BACKUP_FILE, currentPrimary)
    end

    local ok = adapter.write(PRIMARY_FILE, encoded)
    if ok then
        dirty = false
        return true
    end

    return false
end

function UVIM.Persistence.cleanupExpired(now)
    local n = now or os.time()
    local store = UVIM.Registry.getRawPersistentStore()
    local changed = false

    for _, vehicleState in pairs(store) do
        local objects = vehicleState.objects or {}
        local kept = {}
        for _, obj in ipairs(objects) do
            local isExpired = (obj.source ~= 'player_placed') and (obj.expiresAt and obj.expiresAt <= n)
            if isExpired then
                changed = true
            else
                table.insert(kept, obj)
            end
        end
        vehicleState.objects = kept
    end

    if changed then
        UVIM.Persistence.markDirty()
    end
end

function UVIM.Persistence.shutdown()
    UVIM.Persistence.flush(true)
end
