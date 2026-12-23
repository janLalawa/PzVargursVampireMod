local Config = require("VargursVampires/Infrastructure/Config")
local Constants = require("VargursVampires/Infrastructure/Constants")

local TimeOfDayPolicy = {}
local MIN_NORMALIZED_VALUE = 0.0
local MAX_NORMALIZED_VALUE = 1.0
local MIDPOINT_DIVISOR = 2.0
local HALF_CYCLE_RADIANS = math.pi / MIDPOINT_DIVISOR

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(maximum, value))
end

local function phaseAtHour(hour, dawn, noon, dusk)
    local morningProgress = clamp((hour - dawn) / (noon - dawn), MIN_NORMALIZED_VALUE, MAX_NORMALIZED_VALUE)
    local eveningProgress = clamp((hour - noon) / (dusk - noon), MIN_NORMALIZED_VALUE, MAX_NORMALIZED_VALUE)
    return (morningProgress + eveningProgress) * HALF_CYCLE_RADIANS
end

local function applyDaylightCurve(intensity)
    local exponent = Config.get().sunDaylightCurveExponent
    return clamp(intensity, MIN_NORMALIZED_VALUE, MAX_NORMALIZED_VALUE) ^ exponent
end

local function noonIntensityBonus(hour, noon)
    local config = Config.get()
    local normalizedOffset = (hour - noon) / config.sunNoonIntensityWidthHours
    local gaussianWeight = math.exp(-(normalizedOffset ^ 2))
    return config.sunNoonIntensityBonus * gaussianWeight
end

local function daylightIntensity(hour, dawn, noon, dusk, currentDaylightStrength)
    if dawn == 0 and noon == 0 and dusk == 0 then
        return MIN_NORMALIZED_VALUE
    end

    if dawn >= dusk then
        return clamp(applyDaylightCurve(currentDaylightStrength), MIN_NORMALIZED_VALUE, Constants.MAX_SUN_EXPOSURE_MULTIPLIER)
    end

    if hour <= dawn or hour >= dusk then
        return MIN_NORMALIZED_VALUE
    end

    noon = (noon > dawn and noon < dusk and noon) or (dawn + dusk) / MIDPOINT_DIVISOR
    local baseIntensity = applyDaylightCurve(math.sin(phaseAtHour(hour, dawn, noon, dusk)))
    local intensityWithNoonBonus = baseIntensity + noonIntensityBonus(hour, noon)

    return clamp(intensityWithNoonBonus, MIN_NORMALIZED_VALUE, Constants.MAX_SUN_EXPOSURE_MULTIPLIER)
end

function TimeOfDayPolicy.capture(includeDebug)
    local climateManager = getClimateManager()
    local gameTime = getGameTime()
    local hour = gameTime:getTimeOfDay()
    local season = climateManager:getSeason()
    local dawn = season:getDawn()
    local noon = season:getDayHighNoon()
    local dusk = season:getDusk()
    local currentDaylightStrength = climateManager:getDayLightStrength()
    local intensity = daylightIntensity(hour, dawn, noon, dusk, currentDaylightStrength)
    if not includeDebug then
        return intensity
    end

    return intensity, {
        timeOfDay = hour,
        dawn = dawn,
        noon = noon,
        dusk = dusk,
        gameDaylightStrength = currentDaylightStrength,
        ambientLight = climateManager:getAmbient(),
        isDay = gameTime:isDay(),
        isNight = gameTime:isNight(),
    }
end

function TimeOfDayPolicy.multiplier()
    return TimeOfDayPolicy.capture(false)
end

return TimeOfDayPolicy
