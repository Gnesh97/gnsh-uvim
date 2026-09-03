UVIM = UVIM or {}
UVIM.Vehicle = {}

function UVIM.Vehicle.isEligible(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return false, 'invalid_entity'
    end

    if not IsEntityAVehicle(vehicle) then
        return false, 'not_a_vehicle'
    end

    if IsEntityDead(vehicle) then
        return false, 'vehicle_dead'
    end

    local model = GetEntityModel(vehicle)
    if Config.VehicleModelOverrides and Config.VehicleModelOverrides[model] ~= nil then
        local override = Config.VehicleModelOverrides[model]
        if override == false then
            return false, 'unsupported_model'
        end
        return true
    end

    local class = GetVehicleClass(vehicle)
    if Config.VehicleClassArchetypes and Config.VehicleClassArchetypes[class] then
        return true
    end

    return false, 'unsupported_class'
end

function UVIM.Vehicle.getArchetype(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return 'sedan'
    end

    local model = GetEntityModel(vehicle)
    if Config.VehicleModelOverrides and type(Config.VehicleModelOverrides[model]) == 'string' then
        return Config.VehicleModelOverrides[model]
    end

    local class = GetVehicleClass(vehicle)
    if Config.VehicleClassArchetypes and Config.VehicleClassArchetypes[class] then
        return Config.VehicleClassArchetypes[class]
    end

    return 'sedan'
end

function UVIM.Vehicle.findNearestEligible(maxDistance)
    local maxDist = maxDistance or Config.StartDistance or 3.0
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)

    -- Use GetClosestVehicle to avoid iterating all vehicles in world
    local closest = GetClosestVehicle(coords.x, coords.y, coords.z, maxDist, 0, 71)
    if closest and closest ~= 0 and UVIM.Vehicle.isEligible(closest) then
        local vehCoords = GetEntityCoords(closest)
        local dist = #(coords - vehCoords)
        if dist <= maxDist then
            return closest
        end
    end

    -- Fallback check for nearby raycast / forward check if GetClosestVehicle missed
    local forward = GetEntityForwardVector(ped)
    local targetCoords = coords + forward * maxDist
    local ray = StartShapeTestCapsule(coords.x, coords.y, coords.z, targetCoords.x, targetCoords.y, targetCoords.z, 1.0, 2, ped, 7)
    local _, hit, _, _, entityHit = GetShapeTestResult(ray)
    if hit == 1 and entityHit ~= 0 and UVIM.Vehicle.isEligible(entityHit) then
        return entityHit
    end

    return 0
end

function UVIM.Vehicle.getPlacementSlot(vehicle, pedCoords)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return 'mid_center'
    end

    local pCoords = pedCoords or GetEntityCoords(PlayerPedId())
    local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, pCoords.x, pCoords.y, pCoords.z)
    local minDim, maxDim = GetModelDimensions(GetEntityModel(vehicle))

    local halfWidth = math.max(math.abs(minDim.x), math.abs(maxDim.x))
    local halfLength = math.max(math.abs(minDim.y), math.abs(maxDim.y))

    local nx = offset.x / (halfWidth > 0 and halfWidth or 1.0)
    local ny = offset.y / (halfLength > 0 and halfLength or 1.0)

    return UVIM.Slots.fromNormalizedLocal(nx, ny)
end

function UVIM.Vehicle.getRemovalPoint(vehicle, slot, preferredSide)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return GetEntityCoords(PlayerPedId())
    end

    local minDim, maxDim = GetModelDimensions(GetEntityModel(vehicle))
    local pedCoords = GetEntityCoords(PlayerPedId())
    local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, pedCoords.x, pedCoords.y, pedCoords.z)

    local side = 'left'
    if slot:find('right') then
        side = 'right'
    elseif slot:find('left') then
        side = 'left'
    else
        -- center slot: choose side nearest player or preferredSide
        if preferredSide then
            side = preferredSide
        elseif offset.x >= 0 then
            side = 'right'
        else
            side = 'left'
        end
    end

    local localX = (side == 'right') and (maxDim.x + 0.45) or (minDim.x - 0.45)

    local localY = 0.0
    if slot:find('front') then
        localY = maxDim.y * 0.55
    elseif slot:find('rear') then
        localY = minDim.y * 0.55
    else
        localY = 0.0
    end

    return GetOffsetFromEntityInWorldCoords(vehicle, localX, localY, 0.0)
end
