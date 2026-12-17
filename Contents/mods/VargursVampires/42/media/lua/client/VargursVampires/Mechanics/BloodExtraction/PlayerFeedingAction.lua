require("TimedActions/ISBaseTimedAction")

local Constants = require("VargursVampires/Infrastructure/Constants")
local PlayerFeeding = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeeding")
local Session = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeedingSession")
local Animation = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeedingAnimation")

local Action = ISBaseTimedAction:derive("VargursVampiresPlayerFeedingAction")
local pending = {}
local lastRequestId = 0

function Action:isValid()
    return PlayerFeeding.canFeed(self.character, self.victim)
end

function Action:isValidStart()
    return self:isValid()
end

function Action:waitToStart()
    self.character:faceThisObject(self.victim)
    return self.character:shouldBeTurning()
end

function Action:start()
    self.startedAt = getTimestampMs()
    self.bitePose = Animation.start(self.character, self.startedAt)
    self:setActionAnim(Animation.actionName)
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventTakeWater")
    self.action:setWaitForFinished(true)
    lastRequestId = lastRequestId + 1
    self.requestId = lastRequestId

    if isClient() then
        pending[self.requestId] = self
        sendClientCommand(self.character, Constants.MOD_ID, Constants.COMMAND_START_PLAYER_FEEDING, {
            requestId = self.requestId,
            targetId = self.victim:getOnlineID(),
        })
    else
        Session.start(self.character, self.victim, self.requestId)
    end
end

function Action:update()
    local now = getTimestampMs()
    if self.cancelled then
        self:forceStop()
        return
    end
    if self.finished or (not isClient() and not Session.isActive(self.character, self.requestId)) then
        if Animation.update(self.bitePose, now, true) then self:forceComplete() end
        return
    end

    local elapsed = (now - self.startedAt) / 1000
    if elapsed > PlayerFeeding.durationSeconds + 5 then
        self:forceStop()
        return
    end

    Animation.update(self.bitePose, now, false)
    self:setJobDelta(math.min(1, elapsed / PlayerFeeding.durationSeconds))
    self.character:faceThisObject(self.victim)
end

function Action:stop()
    if self.requestId then
        pending[self.requestId] = nil
        if isClient() and not self.finished then
            sendClientCommand(self.character, Constants.MOD_ID, Constants.COMMAND_STOP_PLAYER_FEEDING, { requestId = self.requestId })
        elseif not isClient() then
            Session.stop(self.character, self.requestId)
        end
    end
    ISBaseTimedAction.stop(self)
end

function Action:perform()
    pending[self.requestId] = nil
    ISBaseTimedAction.perform(self)
end

function Action:new(character, victim)
    local action = ISBaseTimedAction.new(self, character)
    action.victim = victim
    action.maxTime = PlayerFeeding.durationSeconds * 50
    return action
end

local function onServerCommand(module, command, args)
    if module ~= Constants.MOD_ID or command ~= Constants.COMMAND_STOP_PLAYER_FEEDING then return end

    local action = args and pending[args.requestId]
    if action then
        action.finished = true
        action.cancelled = not args.completed
    end
end

Events.OnServerCommand.Add(onServerCommand)

return Action