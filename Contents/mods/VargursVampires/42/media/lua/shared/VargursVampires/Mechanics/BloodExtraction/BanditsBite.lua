local Hold = require("VargursVampires/Mechanics/BloodExtraction/BanditsHold")

local BanditsBite = { prefix = "bandits:" }
local HEALTH_UNITS_PER_POINT = 0.01
local targets = setmetatable({}, { __mode = "v" })

function BanditsBite.targetId(target)
    if isClient() or isServer() or not (Bandit and BanditBrain and BanditBrain.Get and BanditUtils
        and BanditUtils.GetZombieID and ZombieActions and ZombieActions.Idle and ZombieActions.Shoot)
        or not target:getVariableBoolean("Bandit") then return end
    local brain = BanditBrain.Get(target)
    if not brain then return end
    local id = BanditUtils.GetZombieID(target)
    if type(id) ~= "number" or brain.id ~= id then return end
    local targetId = BanditsBite.prefix .. tostring(id)
    targets[targetId] = target
    return targetId
end

function BanditsBite.resolve(targetId)
    local target = targets[targetId]
    if target and target:getSquare() and BanditsBite.targetId(target) == targetId then return target end
end

function BanditsBite.displayName(target)
    local brain = BanditBrain.Get(target)
    return brain and brain.fullname
end

function BanditsBite.hold(bite, now)
    bite.banditsHold = Hold.begin(bite.target, bite.holdUntil - now)
    return bite.banditsHold ~= nil
end

function BanditsBite.holds(bite)
    return Hold.pauseUpdate(bite.target)
end

function BanditsBite.release(bite)
    Hold.release(bite.target, bite.banditsHold)
end

function BanditsBite.drain(player, bite, amount)
    local target = bite.target
    local before = target:getHealth()
    if before <= 0 then return 0, true end
    local remaining = math.max(0, before - amount * HEALTH_UNITS_PER_POINT)
    target:setAttackedBy(player)
    if not bite.reportedHit then
        bite.reportedHit = true
        if BanditPlayer and BanditPlayer.CheckFriendlyFire then BanditPlayer.CheckFriendlyFire(target, player) end
    end
    if remaining == 0 then
        BanditsBite.release(bite)
        target:Kill(player)
        return (before - math.max(0, target:getHealth())) / HEALTH_UNITS_PER_POINT, target:isDead()
    end
    target:setHealth(remaining)
    return (before - target:getHealth()) / HEALTH_UNITS_PER_POINT, false
end

return BanditsBite