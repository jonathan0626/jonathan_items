local prefix = 'jonathan_items:'
local previews, lastUse = {}, {}
local nextId = GetGameTimer() & 0x7fffffff
local ttl = Config.PreviewSeconds * 1000

local function currentPlayer(session)
    local player = ESX.GetPlayerFromId(session.src)
    -- Cross-resource exports can return a fresh Lua table for the same character.
    if player and player.identifier == session.identifier then return player end
end

local function expire(src, id)
    local session = previews[src]
    if not session or session.id ~= id or session.busy then return end
    previews[src] = nil
    TriggerClientEvent(prefix .. 'expired', src, id)
end

local function claim(src, id)
    local session = previews[src]
    if not session or session.id ~= id or session.busy then return end
    session.player = currentPlayer(session)
    if not session.player or ((GetGameTimer() - session.opened) & 0xffffffff) >= ttl then
        return expire(src, id)
    end
    -- Lock before any inventory callbacks or SQL yields. Every result is
    -- terminal, including a refusal or a compensated inventory failure.
    session.busy = true
    local ok, message, items = DeliverPack(session)
    if previews[src] ~= session then return end
    previews[src] = nil
    if not currentPlayer(session) then return end
    if ok and #items == 1 and session.pack.type ~= 'vehicle' then
        message = ('已獲得 %s × %d。'):format(items[1].label, items[1].count)
    end
    TriggerClientEvent(prefix .. 'result', src, {
        id = id, ok = ok, message = message, items = items or {},
    }, ok and session.pack.action or nil)
end

local function open(src, name, pack)
    local now = GetGameTimer()
    if previews[src] or (lastUse[src] and ((now - lastUse[src]) & 0xffffffff) < 500) then return end
    lastUse[src] = now
    local player = ESX.GetPlayerFromId(src)
    if not player or not player.identifier then return end
    local ok, item = pcall(player.getInventoryItem, name)
    if not ok or not item or type(item.count) ~= 'number' or item.count < 1 then return end

    nextId = (nextId % 0x7fffffff) + 1
    local id = nextId
    previews[src] = {
        src = src, id = id, name = name, pack = pack,
        identifier = player.identifier, opened = now,
    }
    if not Config.UseNUI then return claim(src, id) end
    TriggerClientEvent(prefix .. 'preview', src, {
        id = id, packName = name, packLabel = pack.packLabel, description = pack.description or '',
        packType = pack.type, items = pack.preview, pending = false,
    }, ttl)
    SetTimeout(ttl, function() expire(src, id) end)
end

for name, pack in pairs(Config.ComboPacks) do
    ESX.RegisterUsableItem(name, function(src) open(src, name, pack) end)
end

RegisterNetEvent(prefix .. 'claim', function(id)
    claim(source, id)
end)

RegisterNetEvent(prefix .. 'cancel', function(id)
    local session = previews[source]
    if session and session.id == id and not session.busy then previews[source] = nil end
end)

AddEventHandler('playerDropped', function()
    previews[source], lastUse[source] = nil, nil
end)

AddEventHandler('esx:playerLogout', function(src)
    previews[src], lastUse[src] = nil, nil
end)
