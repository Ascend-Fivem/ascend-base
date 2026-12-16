CreateThread(function()
    while true do
        local sleep = 1000
        if LocalPlayer.state.isLoggedIn then
            sleep = (1000 * 60) * Ascend.Config.UpdateInterval
            TriggerServerEvent('Ascend:UpdatePlayer')
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn then
            if (Ascend.PlayerData.metadata['hunger'] <= 0 or Ascend.PlayerData.metadata['thirst'] <= 0) and not (Ascend.PlayerData.metadata['isdead'] or Ascend.PlayerData.metadata['inlaststand']) then
                local ped = PlayerPedId()
                local currentHealth = GetEntityHealth(ped)
                local decreaseThreshold = math.random(5, 10)
                SetEntityHealth(ped, currentHealth - decreaseThreshold)
            end
        end
        Wait(Ascend.Config.StatusInterval)
    end
end)
