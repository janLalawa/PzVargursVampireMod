local Constants = require("VargursVampires/Infrastructure/Constants")
local Effects = require("VargursVampires/Mechanics/Consumption/Effects")
local LiveBlood = require("VargursVampires/Mechanics/BloodExtraction/LiveBlood")
local NpcBite = require("VargursVampires/Mechanics/BloodExtraction/NpcBite")
local SustenanceValues = require("VargursVampires/Mechanics/Consumption/Liquid/SustenanceValues")

local Session = {}
local active = {}
local DRAIN_INTERVAL_MS = 1000
local DAMAGE_PER_TICK = 13
local SWALLOW_INTERVAL_MS = 3000

local function playFeedingSound(player, bite, sound)
    if isServer() then
        sendServerCommand(player, Constants.MOD_ID, Constants.COMMAND_NPC_BITE_SOUND, {
            requestId = bite.requestId, sound = sound,
        })
    else
        local soundManager = getSoundManager()
        if soundManager then soundManager:playUISound(sound) end
    end
end

function Session.stop(player, requestId)
    local bite = active[player]
    if not bite or bite.requestId ~= requestId then return end
    active[player] = nil
    bite.adapter.release(bite)
end

function Session.start(player, targetId, requestId)
    if isClient() or active[player] or type(targetId) ~= "string" then return end
    local adapter = NpcBite.adapterForId(targetId)
    local target = adapter.resolve(targetId)
    if not NpcBite.canBite(player, target) then return end
    local now = getTimestampMs()
    local bite = {
        adapter = adapter, requestId = requestId, target = target, targetId = targetId,
        holdUntil = now + NpcBite.holdMs, contactAt = now + NpcBite.contactMs,
        nextDrainAt = now + DRAIN_INTERVAL_MS,
    }
    if adapter.hold(bite, now) then active[player] = bite end
end

local function validHold(bite)
    return bite.adapter.holds(bite) and bite.adapter.resolve(bite.targetId) == bite.target
end

function Session.update()
    local now = getTimestampMs()
    for player, bite in pairs(active) do
        if now >= bite.holdUntil or not validHold(bite)
            or (isServer() and getPlayerByOnlineID(player:getOnlineID()) ~= player)
            or not NpcBite.canBite(player, bite.target) then
            Session.stop(player, bite.requestId)
        else
            if not bite.nextSwallowAt and now >= bite.contactAt then
                playFeedingSound(player, bite, "ZombieBite")
                bite.nextSwallowAt = now + SWALLOW_INTERVAL_MS
            end
            local dead = false
            if now >= bite.nextDrainAt then
                bite.nextDrainAt = now - (now - bite.nextDrainAt) % DRAIN_INTERVAL_MS + DRAIN_INTERVAL_MS
                local taken
                taken, dead = bite.adapter.drain(player, bite, DAMAGE_PER_TICK, now)
                if taken > 0 then
                    local effects = {}
                    Effects.accumulate(effects, SustenanceValues.vampire.VargursHumanBlood, taken / LiveBlood.healthCost)
                    Effects.apply(player, effects)
                end
            end
            if dead then
                Session.stop(player, bite.requestId)
            elseif bite.nextSwallowAt and now >= bite.nextSwallowAt then
                playFeedingSound(player, bite, "Swallowing")
                bite.nextSwallowAt = now + SWALLOW_INTERVAL_MS
            end
        end
    end
end

return Session