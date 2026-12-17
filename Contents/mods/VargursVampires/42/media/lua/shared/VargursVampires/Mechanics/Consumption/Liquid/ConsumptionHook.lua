require("TimedActions/ISDrinkFluidAction")

local LiquidPolicy = require("VargursVampires/Mechanics/Consumption/Liquid/SustenancePolicy")

local function observeDrink(action, vanillaDrink)
    return LiquidPolicy.consume(action, vanillaDrink)
end

local originalUpdateEat = ISDrinkFluidAction.updateEat
function ISDrinkFluidAction:updateEat(delta)
    return observeDrink(self, function()
        local container = self.fluidContainer
        if LiquidPolicy.hasSafeZombieBlood(self.character, container) then
            local filledRatio = container:getFilledRatio()
            if filledRatio > 0 and self.character:getInventory():contains(self.item) then
                local remaining = delta * self.targetConsumedRatio - (self.startRatio - filledRatio)
                LiquidPolicy.drink(self.character, container, remaining / filledRatio, self.useUtensil)
                self.item:syncItemFields()
            end
            self.consumedRatio = self.startRatio - container:getFilledRatio()
            return
        end
        return originalUpdateEat(self, delta)
    end)
end
