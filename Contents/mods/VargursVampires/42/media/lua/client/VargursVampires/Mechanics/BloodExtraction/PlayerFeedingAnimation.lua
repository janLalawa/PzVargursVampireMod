local Constants = require("VargursVampires/Infrastructure/Constants")
local PlayerFeeding = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeeding")

local Animation = { actionName = "VargursVampiresBite" }
local FRAME_VARIABLE = "VargursVampiresBiteFrame"
local TRACK_VARIABLE = "VargursVampiresTrackBite"
local CONTACT_FRAME = 0.35
local CLIP_MS = 1000 * 6400 / 4800
local observed = {}

function Animation.start(character, now)
    character:setVariable(FRAME_VARIABLE, "0")
    character:setVariable(TRACK_VARIABLE, "true")
    return { character = character, startedAt = now, frame = 0 }
end

function Animation.update(pose, now, releasing)
    local frame
    if releasing then
        if not pose.releaseStartedAt then
            pose.releaseStartedAt = now
            pose.releaseStartFrame = pose.frame
        end
        frame = math.min(1, pose.releaseStartFrame + (now - pose.releaseStartedAt) / CLIP_MS)
    else
        frame = math.min(CONTACT_FRAME, (now - pose.startedAt) / CLIP_MS)
    end

    if frame ~= pose.frame then
        pose.frame = frame
        pose.character:setVariable(FRAME_VARIABLE, tostring(frame))
    end
    return frame == 1
end

local function stopObserving(attackerId, feed)
    if feed.pose then feed.pose.character:clearVariable(TRACK_VARIABLE) end
    observed[attackerId] = nil
end

local function onServerCommand(module, command, args)
    if module ~= Constants.MOD_ID or command ~= Constants.COMMAND_PLAYER_FEEDING_ANIMATION or not args then return end

    local attackerId = args.attackerId
    if not attackerId or not args.requestId then return end

    local feed = observed[attackerId]
    if args.phase == "start" then
        if feed then stopObserving(attackerId, feed) end
        observed[attackerId] = { requestId = args.requestId, receivedAt = getTimestampMs() }
    elseif feed and feed.requestId == args.requestId and not feed.endedAt
        and (args.phase == "release" or args.phase == "cancel") then
        if not feed.pose then
            stopObserving(attackerId, feed)
            return
        end
        feed.endedAt = getTimestampMs()
        feed.releasing = args.phase == "release"
    end
end

local function updateObserved()
    for attackerId, feed in pairs(observed) do
        local now = getTimestampMs()
        local attacker = getPlayerByOnlineID(attackerId)
        local biting = attacker and not attacker:isLocalPlayer()
            and attacker:getVariableString("PerformingAction") == Animation.actionName
        if now - feed.receivedAt > (PlayerFeeding.durationSeconds + 5) * 1000
            or (feed.endedAt and now - feed.endedAt > 2000)
            or (feed.pose and (attacker ~= feed.pose.character or not biting)) then
            stopObserving(attackerId, feed)
        elseif biting then
            feed.pose = feed.pose or Animation.start(attacker, now)
            if not feed.endedAt or feed.releasing then
                Animation.update(feed.pose, now, feed.releasing)
            end
        end
    end
end

if isClient() then
    Events.OnServerCommand.Add(onServerCommand)
    Events.OnTick.Add(updateObserved)
end

return Animation