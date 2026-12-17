require("ISUI/ISInventoryPane")
require("ISUI/ISInventoryPaneContextMenu")
require("TimedActions/ISTimedActionQueue")

local Config = require("VargursVampires/Infrastructure/Config")
local Action = require("VargursVampires/Mechanics/Sun/ApplySunscreenAction")
local Sunscreen = require("VargursVampires/Mechanics/Sun/Sunscreen")

local function apply(player, item)
    ISInventoryPaneContextMenu.transferIfNeeded(player, item)
    ISTimedActionQueue.add(Action:new(player, item))
end

local function onInventoryMenu(playerIndex, context, items)
    local player = getSpecificPlayer(playerIndex)
    if not player or not Config.get().enabled then return end

    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if Sunscreen.isTube(item) and item:getCurrentUses() > 0 then
            context:addOption(getText("UI_VargursVampires_ApplySunscreen"), player, apply, item)
            return
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(onInventoryMenu)