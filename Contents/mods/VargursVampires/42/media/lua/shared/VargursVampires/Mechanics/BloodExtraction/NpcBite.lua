local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local ALifeBite = require("VargursVampires/Mechanics/BloodExtraction/ALifeBite")
local BtfBite = require("VargursVampires/Mechanics/BloodExtraction/BtfBite")
local BanditsBite = require("VargursVampires/Mechanics/BloodExtraction/BanditsBite")

local DURATION_MS = 10000
local RELEASE_MS = 900
local NpcBite = { contactMs = 470, holdMs = DURATION_MS - RELEASE_MS, durationMs = DURATION_MS }
local adaptersByPrefix = { [ALifeBite.prefix] = ALifeBite, [BanditsBite.prefix] = BanditsBite }

function NpcBite.adapterForId(targetId)
    return adaptersByPrefix[targetId:match("^[^:]+:") or ""] or BtfBite
end

function NpcBite.targetId(target)
    if not target or not instanceof(target, "IsoZombie") then return end
    return BtfBite.targetId(target) or ALifeBite.targetId(target) or BanditsBite.targetId(target)
end

function NpcBite.displayName(target)
    local targetId = NpcBite.targetId(target)
    local adapter = targetId and NpcBite.adapterForId(targetId)
    local name = adapter and adapter.displayName and adapter.displayName(target)
    if name then return name end
    local descriptor = target:getDescriptor()
    if descriptor then return descriptor:getForename() .. " " .. descriptor:getSurname() end
    return target:getDisplayName()
end

function NpcBite.canStart(player)
    local config = Config.get()
    return config.enabled and config.playerFeedingEnabled and config.playerFeedingMaxDamage > 0
        and player ~= nil and not player:isDead() and not player:getVehicle() and State.canFeedOnBlood(player)
end

function NpcBite.canBite(player, target)
    if not NpcBite.canStart(player) or not NpcBite.targetId(target) or target:isDead() or target:getVehicle() then
        return false
    end

    local from, to = player:getSquare(), target:getSquare()
    local deltaX, deltaY = player:getX() - target:getX(), player:getY() - target:getY()
    return from ~= nil and to ~= nil and player:getZ() == target:getZ()
        and deltaX * deltaX + deltaY * deltaY <= 2.25 and from:canReachTo(to)
end

return NpcBite