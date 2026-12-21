-- All inventory mutations use the synchronous ESX item interface.
local full = '背包空間不足，請整理後再試。'
local unavailable = '目前無法領取，請聯絡管理員。'

local function count(player, item)
    local row = player.getInventoryItem(item)
    assert(row and type(row.count) == 'number', 'Unknown inventory item: ' .. item)
    return row.count
end

-- A successful SQL UPDATE call for this INSERT returns one affected row.
-- A unique index on plate is required. No client vehicle properties are used.
local function registerCar(session)
    local plate = ('JP%06d'):format(math.random(0, 999999))
    local props = { model = joaat(session.pack.vehicles.name), plate = plate }
    local affected = exports.oxmysql:update_async(
        'INSERT INTO owned_vehicles (owner, plate, vehicle, stored) VALUES (?, ?, ?, 1)',
        { session.identifier, plate, json.encode(props) }
    )
    if affected ~= 1 then return false, unavailable end
    return true, ('車輛已入庫，車牌 %s。'):format(plate), session.pack.preview
end

-- Record the pre-write count even if the bridge throws after a partial write.
local function change(player, journal, item, delta)
    local before = count(player, item)
    journal[#journal + 1] = { item = item, before = before }
    if delta < 0 then
        player.removeInventoryItem(item, -delta)
    else
        player.addInventoryItem(item, delta)
    end
    assert(count(player, item) == before + delta, 'Inventory write failed: ' .. item)
end

local function deliver(session, journal)
    local player, pack = session.player, session.pack
    if count(player, session.name) < 1 then return false, '背包裡已沒有這份禮包。' end
    if pack.type == 'vehicle' and GetResourceState('oxmysql') ~= 'started' then
        return false, '車庫暫時無法使用，請稍後再試。'
    end
    change(player, journal, session.name, -1)
    if pack.type == 'vehicle' then
        session.withdrawn = true
        return registerCar(session)
    end

    local rewards = pack.items
    if pack.type == 'random' then
        -- Ensure every possible outcome fits before drawing. A player cannot
        -- force rerolls by selectively filling slots or reaching item limits.
        for _, row in ipairs(pack.items) do
            if not player.canCarryItem(row.item, row.count) then return false, full end
        end
        rewards = { DrawPackReward(pack) }
    end
    for _, row in ipairs(rewards) do
        -- Check capacity again after each addition for multi-item packs.
        if not player.canCarryItem(row.item, row.count) then return false, full end
        change(player, journal, row.item, row.count)
    end
    return true, pack.notification or '獎勵已放入背包。', rewards
end

local function rollback(session, journal)
    local player = ESX.GetPlayerFromId(session.src)
    assert(player and player.identifier == session.identifier,
        'Character changed while delivery was pending')
    for i = #journal, 1, -1 do
        local entry = journal[i]
        local name = entry.item
        if name == session.name then
            -- Only the garage write may yield. Refund one consumed pack even
            -- if the player moved other copies while the database responded.
            local current = count(player, name)
            if session.pack.type == 'vehicle' and session.withdrawn then
                player.addInventoryItem(name, 1)
                assert(count(player, name) == current + 1, 'Refund failed')
            elseif current < entry.before then
                player.addInventoryItem(name, entry.before - current)
                assert(count(player, name) == entry.before, 'Refund failed')
            end
        else
            local added = count(player, name) - entry.before
            if added > 0 then player.removeInventoryItem(name, added) end
            assert(count(player, name) == entry.before, 'Rollback failed: ' .. name)
        end
    end
end

function DeliverPack(session)
    local journal = {}
    local ok, delivered, message, items = pcall(deliver, session, journal)
    if ok and delivered then return true, message, items end
    if not ok then
        print(('[jonathan_items] Failed to deliver %s: %s'):format(session.name, delivered))
        message = unavailable
    end
    if #journal > 0 then
        local restored, reason = pcall(rollback, session, journal)
        if not restored then
            print(('[jonathan_items] Manual review required for %s (%s): %s')
                :format(session.identifier, session.name, reason))
            return false, '領取異常，請聯絡管理員核對背包。'
        end
    end
    return false, message
end
