if isServer() then return end

local FallHandler = require("VargursVampires/Mechanics/Fall/FallHandler")

Events.OnPlayerUpdate.Add(FallHandler.updatePlayer)