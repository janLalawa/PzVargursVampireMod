local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local PositionPolicy = require("VargursVampires/Mechanics/Sun/Protection/Position/PositionPolicy")
local TimeOfDayPolicy = require("VargursVampires/Mechanics/Sun/Protection/TimeOfDayPolicy")

local SunEndurance = {}
local VAMPIRE_RECOVERY_REDUCTION = 0.75
local DHAMPIR_RECOVERY_REDUCTION = 0.50
local samples = setmetatable({}, { __mode = "k" })

function SunEndurance.capture(player)
    local config = Config.get()
    if not config.enabled or config.uninstall or player:isDead() or player:isGodMod() or player:isAsleep() then
        samples[player] = nil
        return
    end

    local reduction = State.isVampire(player) and VAMPIRE_RECOVERY_REDUCTION
        or State.isDhampir(player) and DHAMPIR_RECOVERY_REDUCTION or nil
    if reduction then
        samples[player] = { endurance = player:getStats():get(CharacterStat.ENDURANCE), reduction = reduction }
    else
        samples[player] = nil
    end
end

function SunEndurance.preserveChange(player, change)
    local sample = samples[player]
    if sample then sample.endurance = sample.endurance + change end
end

function SunEndurance.apply(player)
    local sample = samples[player]
    samples[player] = nil
    if not sample or player:isDead() or player:isGodMod() or player:isAsleep() then return false end

    local stats = player:getStats()
    local stat = CharacterStat.ENDURANCE
    local current = stats:get(stat)
    local gain = current - sample.endurance
    if gain <= 0 or player:getVehicle() then return false end

    local square = player:getCurrentSquare()
    if not square or not square:isOutside() or TimeOfDayPolicy.multiplier() <= 0
        or PositionPolicy.multiplier(player) < 1 then
        return false
    end

    stats:set(stat, math.max(0, current - gain * sample.reduction))
    return true
end

return SunEndurance