local defaults = {
    enabled = true,
    playerFeedingEnabled = true,
    playerFeedingMaxDamage = 49,
    playerBiteWoundDuration = 5,
    difficultyPreset = 1,
    uninstall = 0,
    bloodLoot = 0.6,
    vampireHealthRegenMultiplier = 3,
    fallDamageReductionEnabled = true,
    vampireSprintSpeedBoost = true,
    darkvisionEnabled = true,
    darkvisionRange = 12,
    darkvisionDarknessThreshold = 0.25,
    darkvisionObjectBrightness = 0.55,
    darkvisionWallBrightness = 0.18,
    darkvisionMaxObjectsLit = 150,
    sunDamageEnabled = true,
    sunBurnRandomChance = 0.01,
    sunAttenuationClouds = 0.3,
    sunAttenuationPrecipitation = 0.7,
    sunAttenuationFog = 0.6,
    sunAttenuationVehicle = 0.85,
    sunEnvironmentalUVMultiplier = 1,
    sunDaylightCurveExponent = 1.2,
    sunNoonIntensityBonus = 0.4,
    sunNoonIntensityWidthHours = 0.6,
    sunDamagePerMinute = 25,
}

---@type table<integer, table<string, number>?>
local difficultyPresets = {
    [2] = { -- Forgiving
        sunDamagePerMinute = 5.0,
        sunEnvironmentalUVMultiplier = 0.8,
        sunBurnRandomChance = 0.005,
    },
    [3] = { -- Standard
        sunDamagePerMinute = 18.0,
        sunEnvironmentalUVMultiplier = 1.0,
        sunBurnRandomChance = 0.01,
    },
    [4] = { -- Hard
        sunDamagePerMinute = 25.0,
        sunEnvironmentalUVMultiplier = 1.2,
        sunBurnRandomChance = 0.02,
    },
    [5] = { -- Brutal
        sunDamagePerMinute = 50.0,
        sunEnvironmentalUVMultiplier = 1.5,
        sunBurnRandomChance = 0.05,
    },
    [6] = { -- Actually Too Hard You Will Die
        sunDamagePerMinute = 150.0,
        sunEnvironmentalUVMultiplier = 3.0,
        sunBurnRandomChance = 0.1,
    },
}

local bounds = {
    playerFeedingMaxDamage = { 0.0, 100.0 },
    playerBiteWoundDuration = { 0.1, 150.0 },
    uninstall = { 0, 1 },
    bloodLoot = { 0.0, 4.0 },
    vampireHealthRegenMultiplier = { 0.0, 10.0 },
    darkvisionRange = { 1, 25 },
    darkvisionDarknessThreshold = { 0.0, 1.0 },
    darkvisionObjectBrightness = { 0.0, 1.0 },
    darkvisionWallBrightness = { 0.0, 1.0 },
    darkvisionMaxObjectsLit = { 0, 500 },
    sunBurnRandomChance = { 0.0, 1.0 },
    sunAttenuationClouds = { 0.0, 1.0 },
    sunAttenuationPrecipitation = { 0.0, 1.0 },
    sunAttenuationFog = { 0.0, 1.0 },
    sunAttenuationVehicle = { 0.0, 1.0 },
    sunEnvironmentalUVMultiplier = { 0.0, 3.0 },
    sunDaylightCurveExponent = { 0.1, 3.0 },
    sunNoonIntensityBonus = { 0.0, 1.0 },
    sunNoonIntensityWidthHours = { 0.1, 3.0 },
    sunDamagePerMinute = { 0.0, 150.0 },
}

local Config = {}
---@type table|nil
local normalizedConfigCache

local function sandboxValues()
    if type(SandboxVars) ~= "table" then
        return {}
    end
    local values = SandboxVars.VargursVampires
    return type(values) == "table" and values or {}
end

local function booleanValue(values, name, sandboxName)
    local value = values[sandboxName]
    if type(value) == "boolean" then
        return value
    end
    return defaults[name]
end

local function numberValue(values, name, sandboxName)
    local value = values[sandboxName]
    local default = defaults[name]
    if type(default) ~= "number" then
        error("Numeric config default missing for " .. name)
    end
    if type(value) ~= "number" or value ~= value then
        value = default
    end
    local range = bounds[name]
    return math.max(range[1], math.min(range[2], value))
end

local function difficultyValue(values)
    local selectedPreset = values.DifficultyPreset
    if difficultyPresets[selectedPreset] then
        return selectedPreset
    end
    return defaults.difficultyPreset
end

function Config.get()
    if normalizedConfigCache then
        return normalizedConfigCache
    end

    local values = sandboxValues()
    local uninstall = numberValue(values, "uninstall", "Uninstall") >= 1
    normalizedConfigCache = {
        enabled = booleanValue(values, "enabled", "Enabled") and not uninstall,
        playerFeedingEnabled = booleanValue(values, "playerFeedingEnabled", "PlayerFeedingEnabled"),
        playerFeedingMaxDamage = numberValue(values, "playerFeedingMaxDamage", "PlayerFeedingMaxDamage"),
        playerBiteWoundDuration = numberValue(values, "playerBiteWoundDuration", "PlayerBiteWoundDuration"),
        difficultyPreset = difficultyValue(values),
        uninstall = uninstall,
        bloodLoot = uninstall and 0.0 or numberValue(values, "bloodLoot", "BloodLoot"),
        vampireHealthRegenMultiplier = numberValue(values, "vampireHealthRegenMultiplier", "VampireHealthRegenMultiplier"),
        fallDamageReductionEnabled = booleanValue(values, "fallDamageReductionEnabled", "FallDamageReductionEnabled"),
        vampireSprintSpeedBoost = booleanValue(values, "vampireSprintSpeedBoost", "VampireSprintSpeedBoost"),
        darkvisionEnabled = booleanValue(values, "darkvisionEnabled", "DarkvisionEnabled"),
        darkvisionRange = math.floor(numberValue(values, "darkvisionRange", "DarkvisionRange")),
        darkvisionDarknessThreshold = numberValue(values, "darkvisionDarknessThreshold", "DarkvisionDarknessThreshold"),
        darkvisionObjectBrightness = numberValue(values, "darkvisionObjectBrightness", "DarkvisionObjectBrightness"),
        darkvisionWallBrightness = numberValue(values, "darkvisionWallBrightness", "DarkvisionWallBrightness"),
        darkvisionMaxObjectsLit = math.floor(numberValue(values, "darkvisionMaxObjectsLit", "DarkvisionMaxObjectsLit")),
        sunDamageEnabled = booleanValue(values, "sunDamageEnabled", "SunDamageEnabled"),
        sunBurnRandomChance = numberValue(values, "sunBurnRandomChance", "SunBurnRandomChance"),
        sunAttenuationClouds = numberValue(values, "sunAttenuationClouds", "SunAttenuationClouds"),
        sunAttenuationPrecipitation = numberValue(values, "sunAttenuationPrecipitation", "SunAttenuationPrecipitation"),
        sunAttenuationFog = numberValue(values, "sunAttenuationFog", "SunAttenuationFog"),
        sunAttenuationVehicle = numberValue(values, "sunAttenuationVehicle", "SunAttenuationVehicle"),
        sunEnvironmentalUVMultiplier = numberValue(values, "sunEnvironmentalUVMultiplier", "SunEnvironmentalUVMultiplier"),
        sunDaylightCurveExponent = numberValue(values, "sunDaylightCurveExponent", "SunDaylightCurveExponent"),
        sunNoonIntensityBonus = numberValue(values, "sunNoonIntensityBonus", "SunNoonIntensityBonus"),
        sunNoonIntensityWidthHours = numberValue(values, "sunNoonIntensityWidthHours", "SunNoonIntensityWidthHours"),
        sunDamagePerMinute = numberValue(values, "sunDamagePerMinute", "SunDamagePerMinute"),
    }
    local preset = difficultyPresets[normalizedConfigCache.difficultyPreset]
    if preset then
        for field, value in pairs(preset) do
            normalizedConfigCache[field] = value
        end
    end
    return normalizedConfigCache
end

-- Needed to reload sandbox settings early enough for uninstall script :)
if Events and Events.OnGameTimeLoaded then
    Events.OnGameTimeLoaded.Add(function()
        normalizedConfigCache = nil
    end)
end

return Config
