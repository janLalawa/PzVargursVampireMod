require("TimedActions/ISWashYourself")

local Sunscreen = require("VargursVampires/Mechanics/Sun/Sunscreen")
local getRequiredWater = ISWashYourself.GetRequiredWater
local complete = ISWashYourself.complete

function ISWashYourself.GetRequiredWater(character)
    local required = getRequiredWater(character)
    if required == 0 and Sunscreen.protection(character) > 0 then return 1 end
    return required
end

function ISWashYourself:complete()
    local hasSunscreen = Sunscreen.protection(self.character) > 0
    local hasWater = hasSunscreen and self.sink:getFluidAmount() >= 1
    local sunscreenOnly = hasWater and getRequiredWater(self.character) == 0
    local result = complete(self)
    if result and hasWater then
        if sunscreenOnly then
            local used = self.sink:useFluid(1)
            if used <= 0 then return result end
            if not instanceof(self.sink, "IsoWorldInventoryObject") then self.sink:transmitModData() end
        end
        Sunscreen.clear(self.character)
    end
    return result
end