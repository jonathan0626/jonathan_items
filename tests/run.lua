-- Run from the resource root with Lua 5.4. No FiveM server or database needed.
local passed = 0
local function check(condition, label)
    assert(condition, label)
    passed = passed + 1
end

local now = 0
local events, timers, usable, clients = {}, {}, {}, {}
function GetGameTimer() return now & 0xffffffff end
function RegisterNetEvent(name, callback) events[name] = callback end
AddEventHandler = RegisterNetEvent
function SetTimeout(ms, callback) timers[#timers + 1] = { due = now + ms, callback = callback } end
local function advance(ms)
    now = now + ms
    for i = #timers, 1, -1 do
        if timers[i].due <= now then table.remove(timers, i).callback() end
    end
end
local function send(src, event, ...)
    source = src
    events['jonathan_items:' .. event](...)
end
function TriggerClientEvent(event, src, data, action)
    clients[src] = { event = event, data = data, action = action }
end
local players = {}
ESX = {
    RegisterUsableItem = function(item, fn) usable[item] = fn end,
    GetPlayerFromId = function(src)
        local player = players[src]
        -- Exported objects can cross a serialization boundary.
        if player then return setmetatable({}, { __index = player }) end
    end,
}

dofile('config.lua')
local packs = Config.ComboPacks
check(#packs.newbie_pack.items == 11 and #packs.house_pack.items == 23, 'starter and building contents')
check(#packs.old_pack.items == 6 and packs.love_pack_a.items[1].count == 3000
    and packs.love_pack_b.items[2].count == 3, 'returning and seasonal contents')

packs.sample = { type = 'all', items = {
    { item = 'apple', count = 2 }, { item = 'bread', count = 3 },
}, action = 'WORLD_HUMAN_CHEERING' }
packs.draw = { type = 'random', items = {
    { item = 'apple', count = 1 }, { item = 'bread', count = 3, chance = 2 },
} }
packs.car = { type = 'vehicle', vehicles = { name = 'adder', label = 'Test car' } }
for _, invalid in ipairs({
    { type = 'unknown' },
    { type = 'random', items = {} },
    { type = 'all', items = { { item = 'bad', count = 1 } } },
    { type = 'all', items = { { item = 'x', count = 0 } } },
    { type = 'all', items = { { item = 'x', count = 1 }, { item = 'x', count = 1 } } },
    { type = 'random', items = { { item = 'x', count = 1, chance = -1 } } },
    { type = 'vehicle', vehicles = {} },
}) do
    packs.bad = invalid
    check(not pcall(dofile, 'server/packs.lua'), 'reject invalid pack definition')
end
packs.bad = nil
dofile('server/packs.lua')
dofile('server/inventory.lua')
dofile('server/main.lua')
check(usable.newbie_pack and usable.house_pack and usable.love_pack_a and usable.old_pack
    and usable.love_pack_b, 'all original packs registered')
check(not events['jonathan_items:registerVehicle'] and not events['jonathan_items:rollRandom'],
    'no client-supplied vehicle grant or separate roll')

local function player(src)
    local p = {
        identifier = 'character-' .. src, capacity = 100,
        bag = { sample = 2, draw = 1, car = 1, apple = 2, bread = 0 },
    }
    p.getInventoryItem = function(name)
        if p.bag[name] then return { count = p.bag[name] } end
    end
    p.canCarryItem = function(name, amount)
        local weight = amount
        for _, count in pairs(p.bag) do weight = weight + count end
        return weight <= p.capacity and p.bag[name] ~= nil
    end
    p.addInventoryItem = function(name, amount) p.bag[name] = p.bag[name] + amount end
    p.removeInventoryItem = function(name, amount) p.bag[name] = p.bag[name] - amount end
    players[src] = p
    return p
end

local function preview(name, src)
    src = src or 1
    advance(500)
    clients[src] = nil
    usable[name](src)
    local frame = clients[src]
    assert(frame and frame.event == 'jonathan_items:preview' and frame.data.packName == name)
    return frame.data.id
end

local function result(ok, src)
    local frame = clients[src or 1]
    assert(frame.event == 'jonathan_items:result' and frame.data.ok == ok)
    return frame.data
end

local p = player(1)
local id = preview('sample')
check(p.bag.sample == 2 and #clients[1].data.items == 2, 'preview consumes nothing')
usable.sample(1)
send(1, 'claim', id + 1)
send(2, 'claim', id)
check(clients[1].data.id == id and p.bag.sample == 2 and not clients[2], 'ignore stale or foreign requests')
send(1, 'cancel', id)
send(1, 'claim', id)
check(p.bag.sample == 2 and p.bag.apple == 2, 'cancel leaves pack untouched')
id = preview('sample')
send(1, 'claim', id, { item = 'override', count = 99 })
send(1, 'claim', id)
check(#result(true).items == 2 and p.bag.sample == 1 and p.bag.apple == 4
    and p.bag.bread == 3 and not p.bag.override, 'claim exactly once from server catalogue')

id = preview('sample')
p.bag.sample = 0
send(1, 'claim', id)
check(result(false) and p.bag.apple == 4, 'ownership rechecked at claim')
advance(500)
clients[1] = nil
usable.sample(1)
check(not clients[1], 'missing pack cannot open')

p = player(1)
p.capacity = 8
id = preview('sample')
send(1, 'claim', id)
check(result(false) and p.bag.sample == 2 and p.bag.apple == 2 and p.bag.bread == 0,
    'combined capacity rolls back earlier items')
p.capacity = 10
id = preview('sample')
send(1, 'claim', id)
check(result(true) and p.bag.apple == 4, 'withdrawal frees weight before capacity checks')

p = player(1)
local originalPrint = print
local errors = {}
print = function(line) errors[#errors + 1] = line end
p.addInventoryItem = function(name, amount)
    p.bag[name] = p.bag[name] + amount
    if name == 'bread' then error('bridge failure after write') end
end
id = preview('sample')
send(1, 'claim', id)
check(result(false) and #errors == 1 and p.bag.apple == 2 and p.bag.bread == 0
    and p.bag.sample == 2, 'compensate a partial write')
p.removeInventoryItem = function() end
send(1, 'claim', preview('sample'))
check(result(false) and p.bag.sample == 2 and p.bag.apple == 2, 'detect silent removal failure')
print = originalPrint

p = player(1)
local random, roll, calls = math.random, 1, 0
math.random = function(weight)
    calls = calls + 1
    assert(weight == 3)
    return roll
end
id = preview('draw')
send(1, 'cancel', id)
p.capacity = 6
send(1, 'claim', preview('draw'))
check(result(false) and calls == 0 and p.bag.draw == 1, 'no roll until every outcome fits')
p.capacity = 100
for value = 1, 3 do
    roll, p.bag.draw = value, 1
    id = preview('draw')
    send(1, 'claim', id)
    send(1, 'claim', id)
    check(result(true).items[1].item == (value == 1 and 'apple' or 'bread') and calls == value
        and p.bag.draw == 0, 'one weighted outcome per claim')
end
math.random = random

now = 0xffffffff - 1000
id = preview('sample')
advance(Config.PreviewSeconds * 1000)
send(1, 'claim', id)
check(clients[1].event == 'jonathan_items:expired' and p.bag.sample == 2, 'expiry across timer wrap')
id = preview('sample')
p.identifier = 'other'
send(1, 'claim', id)
check(p.bag.sample == 2, 'character changed')
id = preview('sample')
source = 1
events.playerDropped()
p = player(1)
send(1, 'claim', id)
check(p.bag.sample == 2, 'disconnected session cannot transfer to a reused source')
Config.UseNUI = false
advance(500)
usable.sample(1)
check(result(true) and p.bag.sample == 1 and p.bag.apple == 4, 'notification mode delivers items')
for _, name in ipairs({ 'newbie_pack', 'house_pack', 'love_pack_a', 'love_pack_b', 'old_pack' }) do
    local recipient = player(2)
    recipient.capacity, recipient.bag = 100000, { [name] = 1 }
    for _, row in ipairs(packs[name].items) do recipient.bag[row.item] = 0 end
    advance(500)
    usable[name](2)
    local received = result(true, 2).items
    check(#received == #packs[name].items and recipient.bag[name] == 0, 'consume one ' .. name)
    for _, row in ipairs(packs[name].items) do
        check(recipient.bag[row.item] == row.count, 'deliver ' .. row.item .. ' in ' .. name)
    end
end
Config.UseNUI = true

local mysql, writes, affected = 'stopped', 0, 1
function GetResourceState(name) assert(name == 'oxmysql') return mysql end
function joaat(name) assert(name == 'adder') return 42 end
json = { encode = function(data) assert(data.model == 42) return data.plate end }
exports = { oxmysql = { update_async = function(_, query, args)
    writes = writes + 1
    assert(query:match('^INSERT INTO owned_vehicles'))
    assert(args[1] == p.identifier and args[2]:match('^JP%d%d%d%d%d%d$') and args[3] == args[2])
    send(1, 'cancel', id)
    send(1, 'claim', id)
    return affected
end } }
id = preview('car')
send(1, 'claim', id)
check(result(false) and p.bag.car == 1 and writes == 0, 'garage dependency optional')
mysql, affected = 'started', 0
id = preview('car')
send(1, 'claim', id)
check(result(false) and p.bag.car == 1 and writes == 1, 'failed registration refunds pack')
affected = 1
id = preview('car')
send(1, 'claim', id, { plate = 'unsafe', model = 1 })
check(result(true).items[1].item == 'adder' and p.bag.car == 0 and writes == 2,
    'garage uses server values and ignores concurrent requests')

events, timers = {}, {}
assert(loadfile('tests/client.lua'))(check, events, send, advance)
print(('%d item pack checks passed'):format(passed))
