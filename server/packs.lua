-- Validate the whole catalogue before registering a single usable item.
local function id(value)
    return type(value) == 'string' and value:match('^[%w_%.%-]+$')
end

local function positive(value)
    return type(value) == 'number' and math.tointeger(value) and value > 0 and value <= 0x7fffffff
end

local function catalogue(name, pack)
    assert(id(name), 'Invalid pack item ID')
    assert(pack.type == 'all' or pack.type == 'random' or pack.type == 'vehicle', name .. ': invalid type')
    pack.packLabel = pack.packLabel or name
    assert(type(pack.packLabel) == 'string', name .. ': invalid label')
    for _, key in ipairs({ 'description', 'notification', 'action' }) do
        assert(pack[key] == nil or type(pack[key]) == 'string', name .. ': invalid ' .. key)
    end
    if pack.type == 'vehicle' then
        local car = pack.vehicles
        assert(car and id(car.name), name .. ': missing vehicle model')
        assert(car.label == nil or type(car.label) == 'string', name .. ': invalid vehicle label')
        return { { item = car.name, label = car.label or car.name, count = 1 } }
    end

    local seen, total = {}, 0
    assert(type(pack.items) == 'table' and #pack.items > 0, name .. ': empty pack')
    for index in pairs(pack.items) do
        assert(positive(index) and index <= #pack.items, name .. ': use a dense item list')
    end
    for i = 1, #pack.items do
        local row = pack.items[i]
        assert(row and id(row.item) and row.item ~= name and not seen[row.item],
            name .. ': invalid, recursive or duplicate reward at index ' .. i)
        seen[row.item] = true
        row.label = row.label or row.item
        assert(type(row.label) == 'string' and positive(row.count), name .. ': invalid label or quantity')
        if pack.type == 'random' then
            if row.chance == nil then row.chance = 1 end
            assert(positive(row.chance), name .. ': expected a positive integer weight')
            total = total + row.chance
            assert(positive(total), name .. ': total weight too large')
        end
    end
    pack.totalWeight = total
    return pack.items
end

assert(positive(Config.PreviewSeconds) and Config.PreviewSeconds <= 3600, 'Invalid preview timeout')
assert(type(Config.UseNUI) == 'boolean', 'UseNUI must be true or false')
for name, pack in pairs(Config.ComboPacks) do
    pack.preview = catalogue(name, pack)
end

function DrawPackReward(pack)
    local roll = math.random(pack.totalWeight)
    for _, row in ipairs(pack.items) do
        roll = roll - row.chance
        if roll <= 0 then return row end
    end
end
