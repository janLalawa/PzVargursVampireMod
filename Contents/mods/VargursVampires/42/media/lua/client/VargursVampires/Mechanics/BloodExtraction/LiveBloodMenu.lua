require("ISUI/ISInventoryPane")
require("TimedActions/ISTimedActionQueue")

local Config = require("VargursVampires/Infrastructure/Config")
local ExtractionPolicy = require("VargursVampires/Mechanics/BloodExtraction/ExtractionPolicy")
local LiveBlood = require("VargursVampires/Mechanics/BloodExtraction/LiveBlood")
local Action = require("VargursVampires/Mechanics/BloodExtraction/LiveBloodAction")

local function extract(player, item, tool)
    if LiveBlood.canExtract(player, item, tool) then
        ISTimedActionQueue.add(Action:new(player, item, tool))
    end
end

local function findTool(actor)
    local tools = actor:getInventory():getAllEvalRecurse(ExtractionPolicy.isTool)
    if not tools:isEmpty() then return tools:get(0) end
end

local function isContainer(item)
    return item:getFluidContainer() ~= nil
end

local function onInventoryMenu(playerIndex, context, items)
    local actor = getSpecificPlayer(playerIndex)
    if not actor or not Config.get().enabled or Config.get().uninstall then return end
    local tool = findTool(actor)
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if isContainer(item) and actor:getInventory():getItemById(item:getID()) == item then
            local option = context:addOption(getText("UI_VargursVampires_LiveBlood_Extract"), actor, extract, item, tool)
            option.notAvailable = not LiveBlood.canExtract(actor, item, tool)
            return
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(onInventoryMenu)
