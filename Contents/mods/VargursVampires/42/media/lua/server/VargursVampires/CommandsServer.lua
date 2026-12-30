if isClient() then
    return
end

local Config = require("VargursVampires/Infrastructure/Config")
local Constants = require("VargursVampires/Infrastructure/Constants")
local State = require("VargursVampires/PlayerState/State")
local Network = require("VargursVampires/Infrastructure/Network")
local PlayerFeedingSession = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeedingSession")
local NpcBiteSession = require("VargursVampires/Mechanics/BloodExtraction/NpcBiteSession")

local function playerFeedingCommand(command, player, args)
    local requestId = args and args.requestId
    if type(requestId) ~= "number" or requestId < 1 or requestId > 2147483647 or requestId % 1 ~= 0 then
        return
    end

    if command == Constants.COMMAND_STOP_PLAYER_FEEDING then
        PlayerFeedingSession.stop(player, requestId)
    else
        local targetId = args.targetId
        if type(targetId) ~= "number" or targetId < 0 or targetId > 32767 or targetId % 1 ~= 0 then return end

        PlayerFeedingSession.start(player, getPlayerByOnlineID(targetId), requestId)
    end
end

local function onClientCommand(module, command, player, args)
    if module ~= Constants.MOD_ID or not player then return end

    if command == Constants.COMMAND_REQUEST_STATE and not Config.get().uninstall then
        State.get(player)
        Network.syncState(player)
    elseif isServer() and (command == Constants.COMMAND_START_PLAYER_FEEDING or command == Constants.COMMAND_STOP_PLAYER_FEEDING) then
        playerFeedingCommand(command, player, args)
    elseif isServer() and (command == Constants.COMMAND_START_NPC_BITE or command == Constants.COMMAND_STOP_NPC_BITE) then
        local requestId = args and args.requestId
        if type(requestId) ~= "number" or requestId < 1 or requestId > 2147483647 or requestId % 1 ~= 0 then return end
        if command == Constants.COMMAND_STOP_NPC_BITE then
            NpcBiteSession.stop(player, requestId)
        elseif type(args.targetId) == "string" and #args.targetId > 0 and #args.targetId <= 128 then
            NpcBiteSession.start(player, args.targetId, requestId)
        end
    end
end

Events.OnClientCommand.Add(onClientCommand)
Events.OnTick.Add(PlayerFeedingSession.update)
Events.OnTick.Add(NpcBiteSession.update)
