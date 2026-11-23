require("TimedActions/ISBaseTimedAction")

local LiveBlood = require("VargursVampires/Mechanics/BloodExtraction/LiveBlood")

VargursVampiresLiveBloodAction = ISBaseTimedAction:derive("VargursVampiresLiveBloodAction")
local Action = VargursVampiresLiveBloodAction

function Action:isValidStart()
    return self:isValid()
end

function Action:isValid()
    return LiveBlood.canExtract(self.character, self.container, self.tool) == true
end

function Action:start()
    self:setActionAnim("MedicalCheck")
end

function Action:complete()
    return LiveBlood.extract(self.character, self.container, self.tool) > 0.0
end

function Action:getDuration()
    return self.character:isTimedActionInstant() and 1 or LiveBlood.duration
end

function Action:new(character, container, tool)
    local action = ISBaseTimedAction.new(self, character)
    action.container = container
    action.tool = tool
    action.stopOnWalk = false
    action.stopOnRun = false
    action.stopOnAim = false
    action.maxTime = action:getDuration()
    return action
end

return Action