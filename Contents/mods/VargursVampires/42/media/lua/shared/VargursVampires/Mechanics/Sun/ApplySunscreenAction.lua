require("TimedActions/ISBaseTimedAction")

local Config = require("VargursVampires/Infrastructure/Config")
local Sunscreen = require("VargursVampires/Mechanics/Sun/Sunscreen")

VargursVampiresApplySunscreenAction = ISBaseTimedAction:derive("VargursVampiresApplySunscreenAction")
local Action = VargursVampiresApplySunscreenAction

function Action:isValid()
    return Config.get().enabled and Sunscreen.canApply(self.character, self.item)
end

function Action:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "Mid")
    self:setOverrideHandModels(self.item, nil)
    self.character:reportEvent("EventLootItem")
end

function Action:stop()
    self:serverStop()
    ISBaseTimedAction.stop(self)
end

function Action:perform()
    self:serverStop()
    ISBaseTimedAction.perform(self)
end

function Action:serverStop()
    self.character:clearVariable("LootPosition")
end

function Action:getDuration()
    return self.character:isTimedActionInstant() and 1 or 240
end

function Action:complete()
    self:serverStop()
    return self:isValid() and Sunscreen.apply(self.character, self.item)
end

function Action:new(character, item)
    local action = ISBaseTimedAction.new(self, character)
    action.item = item
    action.stopOnWalk = true
    action.stopOnRun = true
    action.maxTime = action:getDuration()
    return action
end

return Action