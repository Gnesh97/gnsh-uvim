CreateThread(function()
    UVIM.Persistence.load()
    print("[UVIM] Server-authoritative persistence loaded.")

    while true do
        Wait(Config.CleanupIntervalMs or 60000)

        local now = os.time()
        UVIM.Persistence.cleanupExpired(now)

        if UVIM.Persistence.isDirty() then
            UVIM.Persistence.flush(false)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        UVIM.Persistence.shutdown()
        print("[UVIM] Persistence flushed on resource stop.")
    end
end)
