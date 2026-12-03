local HeatTolerancePolicy = {}

local START_TEMPERATURE = 37.3
local LIGHT_INSULATION = 0.5
local FULL_RELIEF_INSULATION = 2.0
local MAX_COOLING_PER_GAME_MINUTE = 0.06
local MIN_TEMPERATURE_WRITE = 0.003

function HeatTolerancePolicy.canCool(temperature)
    return temperature - START_TEMPERATURE >= MIN_TEMPERATURE_WRITE
end

function HeatTolerancePolicy.cooling(temperature, insulation, elapsedMinutes, pendingCooling)
    if not HeatTolerancePolicy.canCool(temperature) or insulation <= LIGHT_INSULATION then
        return 0.0, 0.0
    end

    local insulationFactor = math.min(1.0, (insulation - LIGHT_INSULATION) / (FULL_RELIEF_INSULATION - LIGHT_INSULATION))
    local availableCooling = math.min(temperature - START_TEMPERATURE,
        pendingCooling + MAX_COOLING_PER_GAME_MINUTE * insulationFactor * math.max(0.0, elapsedMinutes))
    if availableCooling < MIN_TEMPERATURE_WRITE then
        return 0.0, availableCooling
    end
    return availableCooling, 0.0
end

return HeatTolerancePolicy