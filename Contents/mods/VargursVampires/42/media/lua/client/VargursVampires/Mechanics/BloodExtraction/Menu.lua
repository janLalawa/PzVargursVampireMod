require("ISUI/ISWorldObjectContextMenu")
require("TimedActions/ISTimedActionQueue")

local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local ExtractionPolicy = require("VargursVampires/Mechanics/BloodExtraction/ExtractionPolicy")
local ExtractionAction = require("VargursVampires/Mechanics/BloodExtraction/ExtractionAction")
local FeedingAction = require("VargursVampires/Mechanics/BloodExtraction/FeedingAction")
local PlayerFeeding = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeeding")
local PlayerFeedingAction = require("VargursVampires/Mechanics/BloodExtraction/PlayerFeedingAction")
---@type fun(key: string, ...: any): string
local text = getText

local function disable(option, reason)
    option.notAvailable = true
    local tooltip = ISWorldObjectContextMenu.addToolTip()
    tooltip.description = text("UI_VargursVampires_BloodExtraction_Reason_" .. reason)
    option.toolTip = tooltip
end

local function onExtract(player, corpse, container, tool)
    if ExtractionPolicy.canExtract(player, corpse, container, tool) and luautils.walkAdj(player, corpse:getSquare()) then
        ISTimedActionQueue.add(ExtractionAction:new(player, corpse, container, tool))
    end
end

local function onFeed(player, corpse)
    if ExtractionPolicy.canFeed(player, corpse) and luautils.walkAdj(player, corpse:getSquare()) then
        ISTimedActionQueue.add(FeedingAction:new(player, corpse))
    end
end

local function hasFluidContainer(item)
    return item:getFluidContainer() ~= nil
end

local function onBite(player, victim)
    if PlayerFeeding.canFeed(player, victim) then
        ISTimedActionQueue.add(PlayerFeedingAction:new(player, victim))
    end
end

local function onFillPlayerContextMenu(playerIndex, context, worldobjects, test)
    local player = getSpecificPlayer(playerIndex)
    local config = Config.get()
    if playerIndex ~= 0 or not config.enabled or not config.playerFeedingEnabled
        or not player or player:isDead() or not State.canFeedOnBlood(player) then
        return
    end

    local fetch = ISWorldObjectContextMenu.fetchVars
    local victim = fetch and fetch.clickedPlayer
    if not victim or victim == player or victim:isAnimal() or victim:isInvisible() then return end
    if test then return ISWorldObjectContextMenu.setTest() end

    local option = context:addOption(text("UI_VargursVampires_PlayerFeeding_Bite", victim:getDisplayName()), player, onBite, victim)
    if not PlayerFeeding.canFeed(player, victim) then
        option.notAvailable = true
        local tooltip = ISWorldObjectContextMenu.addToolTip()
        tooltip.description = text("UI_VargursVampires_PlayerFeeding_Unavailable")
        option.toolTip = tooltip
    end
end

local function onFillWorldObjectContextMenu(playerIndex, context, worldobjects, test)
    local player = getSpecificPlayer(playerIndex)
    local fetch = ISWorldObjectContextMenu.fetchVars
    local corpse = fetch and fetch.body
    if
        not Config.get().enabled
        or not player
        or player:isDead()
        or not State.canFeedOnBlood(player)
        or not corpse
        or not instanceof(corpse, "IsoDeadBody")
    then
        return
    end
    if test then
        return ISWorldObjectContextMenu.setTest()
    end

    local feedOption = context:addOption(text("UI_VargursVampires_BloodExtraction_Feed"), player, onFeed, corpse)
    ISWorldObjectContextMenu.initWorldItemHighlightOption(feedOption, corpse)
    local canFeed, feedReason = ExtractionPolicy.canFeed(player, corpse)
    if not canFeed then
        disable(feedOption, feedReason)
    end

    local option = context:addOption(text("UI_VargursVampires_BloodExtraction_Extract"), nil)
    ISWorldObjectContextMenu.initWorldItemHighlightOption(option, corpse)
    local reason = ExtractionPolicy.corpseReason(corpse)
    if reason then
        disable(option, reason)
        return
    end
    local inventory = player:getInventory()
    local tools = inventory:getAllEvalRecurse(ExtractionPolicy.isTool)
    if tools:isEmpty() then
        disable(option, "Tool")
        return
    end
    local tool = tools:get(0)
    local containers = inventory:getAllEvalRecurse(hasFluidContainer)
    if containers:isEmpty() then
        disable(option, "Container")
        return
    end

    local subMenu = context:getNew(context)
    context:addSubMenu(option, subMenu)
    for index = 0, containers:size() - 1 do
        local container = containers:get(index)
        local entry = subMenu:addGetUpOption(container:getDisplayName(), player, onExtract, corpse, container, tool)
        local valid, failure = ExtractionPolicy.canExtract(player, corpse, container, tool)
        if not valid then
            disable(entry, failure)
        end
    end
end

Events.OnFillWorldObjectContextMenu.Add(onFillPlayerContextMenu)
Events.OnFillWorldObjectContextMenu.Add(onFillWorldObjectContextMenu)
