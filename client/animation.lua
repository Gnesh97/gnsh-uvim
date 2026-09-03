UVIM = UVIM or {}
UVIM.Animation = {}

local propEntity = nil
local isAnimating = false

local ANIM_DICT = "amb@medic@standing@kneel@base"
local ANIM_NAME = "base"

function UVIM.Animation.startInspection(ped)
    local p = ped or PlayerPedId()
    RequestAnimDict(ANIM_DICT)
    local timeout = 1000
    while not HasAnimDictLoaded(ANIM_DICT) and timeout > 0 do
        Wait(50)
        timeout = timeout - 50
    end

    if HasAnimDictLoaded(ANIM_DICT) then
        TaskPlayAnim(p, ANIM_DICT, ANIM_NAME, 8.0, -8.0, -1, 1, 0, false, false, false)
        isAnimating = true
    else
        TaskStartScenarioInPlace(p, "CODE_HUMAN_MEDIC_KNEEL", 0, true)
        isAnimating = true
    end

    local propModel = Config.InspectionPropModel
    if propModel and type(propModel) == "string" then
        local modelHash = GetHashKey(propModel)
        RequestModel(modelHash)
        if HasModelLoaded(modelHash) then
            local pCoords = GetEntityCoords(p)
            propEntity = CreateObject(modelHash, pCoords.x, pCoords.y, pCoords.z, true, true, false)
            AttachEntityToEntity(propEntity, p, GetPedBoneIndex(p, 57005), 0.12, 0.05, -0.02, 80.0, 160.0, 0.0, true, true, false, true, 1, true)
        end
    end
end

function UVIM.Animation.stopInspection(ped)
    local p = ped or PlayerPedId()
    if isAnimating then
        ClearPedTasks(p)
        isAnimating = false
    end

    if propEntity and DoesEntityExist(propEntity) then
        DeleteEntity(propEntity)
        propEntity = nil
    end
end

function UVIM.Animation.playRemovalProgress(durationMs, onComplete, onCancel)
    local p = PlayerPedId()
    TaskStartScenarioInPlace(p, "PROP_HUMAN_BUM_BIN", 0, true)

    CreateThread(function()
        local elapsed = 0
        local interval = 100
        local cancelled = false

        while elapsed < durationMs do
            Wait(interval)
            elapsed = elapsed + interval

            if IsEntityDead(p) or IsPedRagdoll(p) then
                cancelled = true
                break
            end
        end

        ClearPedTasks(p)
        if cancelled then
            if onCancel then onCancel('interrupted') end
        else
            if onComplete then onComplete() end
        end
    end)
end
