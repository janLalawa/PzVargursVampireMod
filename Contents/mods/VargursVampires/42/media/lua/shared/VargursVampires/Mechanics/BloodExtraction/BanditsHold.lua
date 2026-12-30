local BanditsHold = {}
local active = setmetatable({}, { __mode = "k" })
local MAX_HOLD_MS = 10000
local wrapped = setmetatable({}, { __mode = "k" })
local phases = { "onStart", "onWorking", "onComplete" }

local function canHold(target)
    return target and instanceof(target, "IsoZombie") and target:isAlive()
        and target:getVariableBoolean("Bandit") and target:getModData().brain ~= nil
        and not target:getVehicle()
end

function BanditsHold.release(target, hold)
    if not hold or active[target] ~= hold then return false end
    active[target] = nil
    if target:isAlive() and target:getVariableBoolean("Bandit") then
        target:setUseless(hold.wasUseless)
    end
    return true
end

function BanditsHold.pauseUpdate(target)
    local hold = active[target]
    if not hold then return false end
    if getTimestampMs() >= hold.expiresAt or not canHold(target) then
        BanditsHold.release(target, hold)
        return false
    end

    local path = target:getPathFindBehavior2()
    path:cancel()
    target:setPath2(nil)
    target:setVariable("bPathfind", false)
    target:setVariable("bMoving", false)
    target:setTarget(nil)
    target:setUseless(true)
    local idle = ZombieIdleState.instance()
    if target:getCurrentState() ~= idle then target:changeState(idle) end
    return true
end

local function gate(callback)
    return function(target, ...)
        if BanditsHold.pauseUpdate(target) then return false end
        return callback(target, ...)
    end
end

local function guardActions(actions)
    for _, action in pairs(actions) do
        if type(action) == "table" then
            local guards = wrapped[action] or {}
            wrapped[action] = guards
            for _, phase in ipairs(phases) do
                local callback = action[phase]
                if type(callback) == "function" and guards[phase] ~= callback then
                    guards[phase] = gate(callback)
                    action[phase] = guards[phase]
                end
            end
        end
    end
end

function BanditsHold.begin(target, durationMs)
    if not canHold(target) or type(durationMs) ~= "number"
        or not (durationMs > 0 and durationMs <= MAX_HOLD_MS) then return end
    if not (ZombieActions and ZombieActions.Idle and ZombieActions.Shoot) then return end
    local previous = active[target]
    if previous then
        if getTimestampMs() < previous.expiresAt then return end
        BanditsHold.release(target, previous)
    end
    local hold = { expiresAt = getTimestampMs() + durationMs, wasUseless = target:isUseless() }
    guardActions(ZombieActions)
    active[target] = hold
    BanditsHold.pauseUpdate(target)
    return hold
end

return BanditsHold