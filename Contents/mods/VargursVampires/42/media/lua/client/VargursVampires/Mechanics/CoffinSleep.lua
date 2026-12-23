require("ISUI/ISWorldObjectContextMenu")

local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")

local getVanillaBedQuality = ISWorldObjectContextMenu.getBedQuality

function ISWorldObjectContextMenu.getBedQuality(player, bed)
    local quality = getVanillaBedQuality(player, bed)
    if not bed or (quality ~= "badBed" and quality ~= "badBedPillow") then
        return quality
    end

    local config = Config.get()
    if not config.enabled or config.uninstall or player:getVehicle() then
        return quality
    end
    if not (State.isVampire(player) or State.isDhampir(player)) then
        return quality
    end

    local properties = bed:getProperties()
    if properties and properties:get("CustomItem") == "Base.Mov_FlatCoffin" then
        return quality == "badBedPillow" and "goodBedPillow" or "goodBed"
    end

    return quality
end