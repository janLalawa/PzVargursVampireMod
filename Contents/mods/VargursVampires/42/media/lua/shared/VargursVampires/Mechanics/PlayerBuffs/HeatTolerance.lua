local Config = require("VargursVampires/Infrastructure/Config")
local HeatTolerancePolicy = require("VargursVampires/Mechanics/PlayerBuffs/HeatTolerancePolicy")
local State = require("VargursVampires/PlayerState/State")

local HeatTolerance = {}
local pendingCooling = setmetatable({}, { __mode = "k" })

local function effectiveInsulation(thermoregulator)
    local insulation, surface = 0.0, 0.0
    for index = 0, thermoregulator:getNodeSize() - 1 do
        local node = thermoregulator:getNode(index)
        local nodeSurface = node:getSkinSurface()
        insulation = insulation + node:getInsulation() * nodeSurface
        surface = surface + nodeSurface
    end
    return surface > 0.0 and insulation / surface or 0.0
end

function HeatTolerance.updatePlayer(player, elapsedMinutes)
    if not player or isClient() then
        return
    end
    if not Config.get().enabled or player:isDead() or not State.isVampire(player) then
        pendingCooling[player] = nil
        return
    end
    if elapsedMinutes <= 0.0 then
        return
    end

    local stats = player:getStats()
    local temperature = stats:get(CharacterStat.TEMPERATURE)
    if not HeatTolerancePolicy.canCool(temperature) or stats:get(CharacterStat.SICKNESS) > 0.0 then
        pendingCooling[player] = nil
        return
    end

    local thermoregulator = player:getBodyDamage():getThermoregulator()
    if not thermoregulator then
        pendingCooling[player] = nil
        return
    end

    local relief, remaining = HeatTolerancePolicy.cooling(temperature, effectiveInsulation(thermoregulator),
        elapsedMinutes, pendingCooling[player] or 0.0)
    pendingCooling[player] = remaining > 0.0 and remaining or nil
    if relief > 0.0 then
        stats:set(CharacterStat.TEMPERATURE, temperature - relief)
    end
end

return HeatTolerance