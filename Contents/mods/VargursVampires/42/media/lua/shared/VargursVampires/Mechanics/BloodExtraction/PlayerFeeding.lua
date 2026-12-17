local Config = require("VargursVampires/Infrastructure/Config")
local Effects = require("VargursVampires/Mechanics/Consumption/Effects")
local Health = require("VargursVampires/PlayerState/Health")
local LiveBlood = require("VargursVampires/Mechanics/BloodExtraction/LiveBlood")
local State = require("VargursVampires/PlayerState/State")
local SustenanceValues = require("VargursVampires/Mechanics/Consumption/Liquid/SustenanceValues")

local PlayerFeeding = {
    durationSeconds = 20,
    drainIntervalSeconds = 0.1,
    sustenanceMultiplier = 3,
}

function PlayerFeeding.canFeed(attacker, victim)
    local config = Config.get()
    if not config.enabled or not config.playerFeedingEnabled or not attacker or not victim or attacker == victim
        or attacker:isDead() or victim:isDead() or victim:isGodMod() or attacker:getVehicle() or victim:getVehicle()
        or not State.canFeedOnBlood(attacker) or victim:getBodyDamage():getOverallBodyHealth() <= 0 then
        return false
    end

    if isServer() or isClient() then
        local options = getServerOptions()
        local attackerFaction = Faction.getPlayerFaction(attacker)
        if not options:getBoolean("PVP")
            or (options:getBoolean("SafetySystem") and attacker:getSafety():isEnabled() and victim:getSafety():isEnabled())
            or (attackerFaction and attackerFaction == Faction.getPlayerFaction(victim)
                and not attacker:isFactionPvp() and not victim:isFactionPvp())
            or NonPvpZone.isInNonPvpZone(attacker) or NonPvpZone.isInNonPvpZone(victim) then
            return false
        end
    end

    local from, to = attacker:getSquare(), victim:getSquare()
    local deltaX, deltaY = attacker:getX() - victim:getX(), attacker:getY() - victim:getY()
    return from ~= nil and to ~= nil and attacker:getZ() == victim:getZ()
        and deltaX * deltaX + deltaY * deltaY <= 2.25 and from:canReachTo(to)
end

function PlayerFeeding.bite(victim)
    if isClient() then return end

    local arm = victim:getBodyDamage():getBodyPart(BodyPartType.ForeArm_L)
    arm:SetBitten(true, false)
    arm:setBiteTime(math.max(arm:getBiteTime(), Config.get().playerBiteWoundDuration))
    arm:setBleedingTime(math.max(arm:getBleedingTime(), 1))
    Health.queueSync(victim)
    Health.syncDamage(victim)
end

function PlayerFeeding.drain(attacker, victim, seconds)
    if isClient() or seconds <= 0 then return end

    local damage = victim:getBodyDamage()
    local before = damage:getOverallBodyHealth()
    local requested = math.min(before, Config.get().playerFeedingMaxDamage * seconds / PlayerFeeding.durationSeconds)
    if requested <= 0 then return end

    damage:ReduceGeneralHealth(requested)
    damage:calculateOverallHealth()
    local taken = math.min(requested, math.max(0, before - damage:getOverallBodyHealth()))
    Health.queueSync(victim)
    if taken <= 0 then return end

    local effects = {}
    local volume = taken / LiveBlood.healthCost * PlayerFeeding.sustenanceMultiplier
    for fluidType, share in pairs(LiveBlood.composition(victim)) do
        Effects.accumulate(effects, SustenanceValues.vampire[fluidType], volume * share)
    end
    Effects.apply(attacker, effects)
end

return PlayerFeeding