local check, events, send, advance = ...
local callbacks, focused, frame, request, notice = {}, false
local scenario
function RegisterNUICallback(name, fn) callbacks[name] = fn end
function SetNuiFocus(value, mouse) assert(value == mouse) focused = value end
function SendNUIMessage(data) frame = data end
function TriggerServerEvent(name, id) request = { name = name, id = id } end
function ESX.ShowNotification(message) notice = message end
function PlayerPedId() return 1 end
function IsEntityDead() return false end
function IsPedInAnyVehicle() return false end
function IsPedUsingAnyScenario() return scenario ~= nil end
function IsPedUsingScenario(_, name) return scenario == name end
function TaskStartScenarioInPlace(_, name) scenario = name end
function ClearPedTasks() scenario = nil end
function GetCurrentResourceName() return 'jonathan_items' end

dofile('client/main.lua')
local function call(name, id)
    local answer
    callbacks[name]({ id = id }, function(data)
        assert(answer == nil and type(data.ok) == 'boolean')
        answer = data.ok
    end)
    assert(answer ~= nil)
    return answer
end

local function show(id)
    request, notice = nil, nil
    send(65535, 'preview', { id = id, pending = false }, 120000)
    assert(frame.action == 'show' and not focused)
end

send(0, 'preview', { id = 1 }, 100)
check(not frame and call('ready'), 'ignore local preview events')
show(1)
check(not call('rendered', 2) and not call('claimPack', 1) and not focused, 'require matching rendered frame')
advance(5000)
check(not focused and frame.action == 'close' and request.name == 'jonathan_items:cancel',
    'missing browser never captures focus')
show(2)
check(call('rendered', 2) and focused, 'focus after render')
check(not call('closePack', 1) and focused, 'stale close ignored')
check(call('closePack', 2) and not focused and request.name == 'jonathan_items:cancel',
    'close before confirmation cancels preview')

show(3)
call('rendered', 3)
check(call('claimPack', 3) and not call('claimPack', 3)
    and request.name == 'jonathan_items:claim', 'duplicate claim blocked')
check(call('ready') and frame.data.pending, 'reload preserves pending state')
check(call('closePack', 3) and not focused and request.name == 'jonathan_items:claim',
    'close during pending request does not cancel delivery')
send(65535, 'result', { id = 3, ok = true, message = 'done' }, 'cheer')
check(notice == 'done' and scenario == 'cheer', 'notify after Esc')
advance(3000)
check(not scenario, 'celebration ends')

show(4)
call('rendered', 4)
call('claimPack', 4)
send(65535, 'result', { id = 4, ok = false, message = 'full' })
check(call('ready') and frame.action == 'result' and not frame.data.ok and not call('claimPack', 4),
    'result is terminal and survives reload')
advance(30000)
check(not focused and frame.action == 'close', 'result releases focus automatically')
show(5)
call('rendered', 5)
call('claimPack', 5)
advance(15000)
check(not focused and notice, 'lost response releases controls')
send(65535, 'result', { id = 5, ok = false, message = 'late failure' })
check(notice == 'late failure', 'late failure still reaches player')
show(6)
call('rendered', 6)
send(65535, 'expired', 6)
check(not focused and not request and notice, 'server timeout releases controls')
show(7)
call('rendered', 7)
events['esx:onPlayerLogout']()
check(not focused and request.name == 'jonathan_items:cancel', 'logout cancels preview')
show(8)
call('rendered', 8)
events.onResourceStop('other')
check(focused, 'unrelated resource stop ignored')
events.onResourceStop(GetCurrentResourceName())
check(not focused and frame.action == 'close', 'resource stop releases focus')
