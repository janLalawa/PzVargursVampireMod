local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local SunExposure = require("VargursVampires/Mechanics/Sun/SunExposure")

local HealthRegeneration = {}
-- Legacy ModData key: client transmitModData overwrites it for now!
local BASELINE_KEY = "vargursVampiresHealthRegenerationBaseline"
HealthRegeneration.baselineKey = BASELINE_KEY

local baselines = setmetatable({}, { __mode = "k" })

local function readRates(bodyDamage)
    return {
        standard = bodyDamage:getStandardHealthAddition(),
        reduced = bodyDamage:getReducedHealthAddition(),
        severelyReduced = bodyDamage:getSeverlyReducedHealthAddition(),
        sleeping = bodyDamage:getSleepingHealthAddition(),
    }
end

local function isValidRates(rates)
    return type(rates) == "table"
        and type(rates.standard) == "number"
        and type(rates.reduced) == "number"
        and type(rates.severelyReduced) == "number"
        and type(rates.sleeping) == "number"
end

local function applyRates(bodyDamage, rates, multiplier)
    bodyDamage:setStandardHealthAddition(rates.standard * multiplier)
    bodyDamage:setReducedHealthAddition(rates.reduced * multiplier)
    bodyDamage:setSeverlyReducedHealthAddition(rates.severelyReduced * multiplier)
    bodyDamage:setSleepingHealthAddition(rates.sleeping * multiplier)
end

---@param player IsoPlayer|nil
---@param exposure? PlayerSunModel
function HealthRegeneration.updatePlayer(player, exposure)
    if not player then
        return
    end

    local modData = player:getModData()
    if modData[BASELINE_KEY] ~= nil then
        modData[BASELINE_KEY] = nil
    end
    local baseline = baselines[player]
    local bodyDamage = player:getBodyDamage()
    local config = Config.get()
    local shouldApply = config.enabled and not player:isDead() and State.isVampire(player)

    if shouldApply then
        if not isValidRates(baseline) then
            baseline = readRates(bodyDamage)
            baselines[player] = baseline
        end
        local multiplier = config.vampireHealthRegenMultiplier
        if config.sunDamageEnabled and config.sunDamagePerMinute > 0.0 then
            local totalWeightedUV = exposure and exposure.totalWeightedUV or SunExposure.totalWeightedUV(player)
            if totalWeightedUV > 0.0 then
                multiplier = 0.0
            end
        end
        applyRates(bodyDamage, baseline, multiplier)
    elseif baseline ~= nil then
        if isValidRates(baseline) then
            applyRates(bodyDamage, baseline, 1.0)
        end
        baselines[player] = nil
    end
end

---@param player IsoPlayer
---@return boolean
function HealthRegeneration.hasBaseline(player)
    return baselines[player] ~= nil
end

return HealthRegeneration
