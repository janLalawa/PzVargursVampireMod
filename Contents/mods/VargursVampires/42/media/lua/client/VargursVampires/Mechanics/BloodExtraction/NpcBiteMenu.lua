require("ISUI/ISWorldObjectContextMenu")
require("TimedActions/ISTimedActionQueue")

local Action = require("VargursVampires/Mechanics/BloodExtraction/NpcBiteAction")
local NpcBite = require("VargursVampires/Mechanics/BloodExtraction/NpcBite")

local function queueBite(player, target)
    if NpcBite.canBite(player, target) then
        ISTimedActionQueue.add(Action:new(player, target))
    end
end

local function findTarget(worldobjects, adjacent)
    local target
    local visited = {}
    for _, object in ipairs(worldobjects) do
        local center = object:getSquare()
        if center then
            local radius = adjacent and 1 or 0
            for dx = -radius, radius do
                for dy = -radius, radius do
                    local square = center
                    if dx ~= 0 or dy ~= 0 then
                        square = getCell():getGridSquare(center:getX() + dx, center:getY() + dy, center:getZ())
                    end
                    if square and not visited[square] then
                        visited[square] = true
                        local moving = square:getMovingObjects()
                        for index = 0, moving:size() - 1 do
                            local candidate = moving:get(index)
                            if candidate ~= target and NpcBite.targetId(candidate) and not candidate:isDead() then
                                if target then return nil, true end
                                target = candidate
                            end
                        end
                    end
                end
            end
        end
    end
    return target, false
end

local function fillMenu(playerIndex, context, worldobjects, test)
    if playerIndex ~= 0 then return end
    local player = getSpecificPlayer(playerIndex)
    if not NpcBite.canStart(player) then return end
    local target, ambiguous = findTarget(worldobjects, false)
    if not target and not ambiguous then target = findTarget(worldobjects, true) end
    if not target then return end
    if test then return ISWorldObjectContextMenu.setTest() end
    local name = NpcBite.displayName(target)
    local option = context:addOption(getText("UI_VargursVampires_PlayerFeeding_Bite", name), player, queueBite, target)
    if not NpcBite.canBite(player, target) then
        option.notAvailable = true
        local tooltip = ISWorldObjectContextMenu.addToolTip()
        tooltip.description = getText("UI_VargursVampires_NpcBite_Reason_Distance")
        option.toolTip = tooltip
    end
end

Events.OnFillWorldObjectContextMenu.Add(fillMenu)