local Constants = require("VargursVampires/Infrastructure/Constants")
local PlayerFeeding = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeeding")

local Session = {}
local active = {}
local SWALLOW_INTERVAL_SECONDS = 3

local function playFeedingSound(attacker, sound)
    if isServer() then
        playServerSound(sound, attacker:getSquare())
    else
        attacker:playSound(sound)
    end
end

local function notifyStopped(attacker, requestId, completed)
    if isServer() and getPlayerByOnlineID(attacker:getOnlineID()) == attacker then
        sendServerCommand(attacker, Constants.MOD_ID, Constants.COMMAND_STOP_PLAYER_FEEDING, {
            requestId = requestId,
            completed = completed == true,
        })
    end
end

local function notifyVictim(feed, phase)
    local victim = feed.victim
    if isServer() and getPlayerByOnlineID(victim:getOnlineID()) == victim then
        sendServerCommand(victim, Constants.MOD_ID, Constants.COMMAND_PLAYER_FEEDING_ANIMATION, {
            attackerId = feed.attackerId,
            requestId = feed.requestId,
            phase = phase,
        })
    end
end

function Session.isActive(attacker, requestId)
    local feed = active[attacker]
    return feed ~= nil and feed.requestId == requestId
end

function Session.stop(attacker, requestId, completed)
    if not Session.isActive(attacker, requestId) then return end

    local feed = active[attacker]
    active[attacker] = nil
    notifyVictim(feed, completed and "release" or "cancel")
    notifyStopped(attacker, requestId, completed)
end

local function isBusy(attacker, victim)
    for feeder, feed in pairs(active) do
        if feeder == attacker or feeder == victim or feed.victim == attacker or feed.victim == victim then
            return true
        end
    end
    return false
end

function Session.start(attacker, victim, requestId)
    if isClient() then return false end
    if not PlayerFeeding.canFeed(attacker, victim) or isBusy(attacker, victim) then
        notifyStopped(attacker, requestId)
        return false
    end

    PlayerFeeding.bite(victim)
    active[attacker] = {
        victim = victim,
        attackerId = isServer() and attacker:getOnlineID() or nil,
        requestId = requestId,
        startedAt = getTimestampMs(),
        drainedSeconds = 0,
        nextSwallowAt = SWALLOW_INTERVAL_SECONDS,
        attackerX = attacker:getX(),
        attackerY = attacker:getY(),
        victimX = victim:getX(),
        victimY = victim:getY(),
    }
    notifyVictim(active[attacker], "start")
    playFeedingSound(attacker, "ZombieBite")
    return true
end

local function hasMoved(player, startX, startY)
    local deltaX, deltaY = player:getX() - startX, player:getY() - startY
    return deltaX * deltaX + deltaY * deltaY > 0.0625
end

local function canContinue(attacker, feed)
    local victim = feed.victim
    if isServer() and (getPlayerByOnlineID(attacker:getOnlineID()) ~= attacker
        or getPlayerByOnlineID(victim:getOnlineID()) ~= victim) then
        return false
    end
    return PlayerFeeding.canFeed(attacker, victim)
        and not hasMoved(attacker, feed.attackerX, feed.attackerY)
        and not hasMoved(victim, feed.victimX, feed.victimY)
end

function Session.update()
    local now
    for attacker, feed in pairs(active) do
        now = now or getTimestampMs()
        if not canContinue(attacker, feed) then
            Session.stop(attacker, feed.requestId)
        else
            local elapsed = math.min(PlayerFeeding.durationSeconds, (now - feed.startedAt) / 1000)
            local seconds = elapsed - feed.drainedSeconds
            if seconds >= PlayerFeeding.drainIntervalSeconds or elapsed == PlayerFeeding.durationSeconds then
                PlayerFeeding.drain(attacker, feed.victim, seconds)
                feed.drainedSeconds = elapsed
            end
            if elapsed == PlayerFeeding.durationSeconds then
                Session.stop(attacker, feed.requestId, true)
            elseif elapsed >= feed.nextSwallowAt then
                playFeedingSound(attacker, "Swallowing")
                feed.nextSwallowAt = elapsed + SWALLOW_INTERVAL_SECONDS
            end
        end
    end
end

return Session