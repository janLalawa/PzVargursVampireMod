if isServer() then return end

local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")

local function updateSprintSpeed(player)
    local config = Config.get()
    local fastSprint = config.enabled and config.vampireSprintSpeedBoost and State.isVampire(player)
    player:setVariable("VargursVampiresFastSprint", fastSprint)
end

Events.OnPlayerUpdate.Add(updateSprintSpeed)