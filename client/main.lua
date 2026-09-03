exports('StartInspection', function()
    return UVIM.Inspection.requestStart()
end)

exports('IsInspecting', function()
    return UVIM.Inspection.isActive()
end)

exports('StartRemoval', function()
    return UVIM.Removal.startRemoval()
end)
