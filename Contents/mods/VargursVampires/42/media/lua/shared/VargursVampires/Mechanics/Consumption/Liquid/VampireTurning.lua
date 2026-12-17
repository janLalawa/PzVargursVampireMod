local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local VampireTrait = require("VargursVampires/PlayerState/VampireTrait")

local VampireTurning = {}
local TURNING_DOSE = 0.4
local VOLUME_EPSILON = 0.000001
local doseByAction = setmetatable({}, { __mode = "k" })

---@param action ISDrinkFluidAction
---@param consumed table<string, number>
function VampireTurning.observeDrink(action, consumed)
    local amount = consumed.VargursVampireBlood
    if not amount or State.canFeedOnBlood(action.character) then
        return
    end

    local config = Config.get()
    if not config.enabled or config.uninstall then
        doseByAction[action] = nil
        return
    end

    local dose = (doseByAction[action] or 0.0) + amount
    if dose + VOLUME_EPSILON >= TURNING_DOSE then
        doseByAction[action] = nil
        VampireTrait.set(action.character, true)
    else
        doseByAction[action] = dose
    end
end

return VampireTurning