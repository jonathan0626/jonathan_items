local prefix = 'jonathan_items:'
local session, animation

local function close(cancel)
    local current = session
    if not current then return end
    session = nil
    if cancel and not current.result and not current.data.pending then
        TriggerServerEvent(prefix .. 'cancel', current.data.id)
    end
    if current.focused then SetNuiFocus(false, false) end
    SendNUIMessage({ action = 'close' })
end

local function show()
    SendNUIMessage({ action = 'show', data = session.data })
    if session.result then SendNUIMessage({ action = 'result', data = session.result }) end
end

local function stopAnimation()
    if animation and PlayerPedId() == animation.ped and IsPedUsingScenario(animation.ped, animation.name) then
        ClearPedTasks(animation.ped)
    end
    animation = nil
end

local function celebrate(name)
    if not name or name == '' then return end
    local ped = PlayerPedId()
    if IsEntityDead(ped) or IsPedInAnyVehicle(ped, false) or IsPedUsingAnyScenario(ped) then return end
    local current = { ped = ped, name = name }
    animation = current
    TaskStartScenarioInPlace(ped, name, 0, true)
    SetTimeout(3000, function()
        if animation == current then stopAnimation() end
    end)
end

RegisterNetEvent(prefix .. 'preview', function(data, ttl)
    if source ~= 65535 then return end
    close(true)
    local current = { data = data }
    session = current
    show()
    -- No invisible mouse lock if the browser or one of its assets fails.
    SetTimeout(5000, function()
        if session ~= current or current.focused then return end
        close(true)
        ESX.ShowNotification('禮包介面載入失敗，請稍後再試。')
    end)
    SetTimeout(ttl + 1000, function()
        if session == current and not current.result and not data.pending then close(true) end
    end)
end)

RegisterNetEvent(prefix .. 'result', function(result, action)
    if source ~= 65535 then return end
    if session and session.data.id == result.id then
        local current = session
        current.result = result
        current.data.pending = false
        SendNUIMessage({ action = 'result', data = result })
        SetTimeout(30000, function()
            if session == current then close(false) end
        end)
    else
        -- Covers notification-only mode and claims that complete after Esc.
        ESX.ShowNotification(result.message)
    end
    if result.ok then celebrate(action) end
end)

RegisterNetEvent(prefix .. 'expired', function(id)
    if source ~= 65535 or not session or session.data.id ~= id then return end
    close(false)
    ESX.ShowNotification('預覽已逾時，請重新開啟禮包。')
end)

RegisterNUICallback('ready', function(_, cb)
    if session then show() end
    cb({ ok = true })
end)

local function matches(data)
    return session ~= nil and type(data) == 'table' and data.id == session.data.id
end

RegisterNUICallback('rendered', function(data, cb)
    local ok = matches(data)
    if ok and not session.focused then
        session.focused = true
        SetNuiFocus(true, true)
    end
    cb({ ok = ok })
end)

RegisterNUICallback('claimPack', function(data, cb)
    if not matches(data) or not session.focused or session.data.pending or session.result then
        return cb({ ok = false })
    end
    local current = session
    current.data.pending = true
    TriggerServerEvent(prefix .. 'claim', current.data.id)
    cb({ ok = true })
    SetTimeout(15000, function()
        if session ~= current or current.result then return end
        close(false)
        ESX.ShowNotification('仍在確認領取結果，請稍後查看背包。')
    end)
end)

RegisterNUICallback('closePack', function(data, cb)
    local ok = matches(data)
    if ok then close(true) end
    cb({ ok = ok })
end)

local function cleanup()
    close(true)
    stopAnimation()
end

AddEventHandler('esx:onPlayerLogout', cleanup)
AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then cleanup() end
end)
