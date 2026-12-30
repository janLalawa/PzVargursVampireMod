require("TimedActions/ISBaseTimedAction")

local Constants = require("VargursVampires/Infrastructure/Constants")
local NpcBite = require("VargursVampires/Mechanics/BloodExtraction/NpcBite")
local Session = require("VargursVampires/Mechanics/BloodExtraction/NpcBiteSession")
local Animation = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeedingAnimation")

local Action = ISBaseTimedAction:derive("VargursVampiresNpcBiteAction")
local lastRequestId = 0
local pending = {}

function Action:isValid()
    return NpcBite.canBite(self.character, self.target)
end

function Action:waitToStart()
    self.character:faceThisObject(self.target)
    return self.character:shouldBeTurning()
end

function Action:start()
    local targetId = NpcBite.targetId(self.target)
    if not targetId then self:forceStop(); return end
    lastRequestId = lastRequestId + 1
    self.requestId = lastRequestId
    self.startedAt = getTimestampMs()
    self.pose = Animation.start(self.character, self.startedAt)
    self:setActionAnim(Animation.actionName)
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventTakeWater")
    self.action:setWaitForFinished(true)
    if isClient() then
        pending[self.requestId] = true
        sendClientCommand(self.character, Constants.MOD_ID, Constants.COMMAND_START_NPC_BITE, {
            requestId = self.requestId, targetId = targetId,
        })
    else
        Session.start(self.character, targetId, self.requestId)
    end
end

function Action:update()
    local now = getTimestampMs()
    if Animation.update(self.pose, now, now - self.startedAt >= NpcBite.holdMs) then
        self:forceComplete()
    end
end

local function release(action)
    if not action.requestId then return end
    action.character:clearVariable("VargursVampiresTrackBite")
    if isClient() then
        pending[action.requestId] = nil
        sendClientCommand(action.character, Constants.MOD_ID, Constants.COMMAND_STOP_NPC_BITE, { requestId = action.requestId })
    else
        Session.stop(action.character, action.requestId)
    end
end

function Action:stop()
    release(self)
    ISBaseTimedAction.stop(self)
end

function Action:perform()
    release(self)
    ISBaseTimedAction.perform(self)
end

function Action:new(character, target)
    local action = ISBaseTimedAction.new(self, character)
    action.target = target
    action.maxTime = (NpcBite.durationMs / 1000 + 1) * 50
    action.stopOnWalk = true
    action.stopOnRun = true
    return action
end

local function onServerCommand(module, command, args)
    if module ~= Constants.MOD_ID or command ~= Constants.COMMAND_NPC_BITE_SOUND
        or not args or not pending[args.requestId] then return end
    local sound = args.sound
    if sound ~= "ZombieBite" and sound ~= "Swallowing" then return end
    local soundManager = getSoundManager()
    if soundManager then soundManager:playUISound(sound) end
end

if isClient() then Events.OnServerCommand.Add(onServerCommand) end

return Action