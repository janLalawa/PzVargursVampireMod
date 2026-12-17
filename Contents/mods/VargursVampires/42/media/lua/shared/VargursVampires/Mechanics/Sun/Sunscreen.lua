local Sunscreen = {}

local MINUTES_PER_PERCENT = 6
local WETNESS_MAX = 100
local SPF50 = { status = "VargursSunscreenApplied50", protection = 0.50 }
local SPF100 = { status = "VargursSunscreenApplied100", protection = 0.98 }
local tubes = { VargursSunscreen50 = SPF50, VargursSunscreen100 = SPF100 }
local progressByPlayer = setmetatable({}, { __mode = "k" })

local function findCoverage(inventory)
    local strong = inventory:getFirstTypeRecurse(SPF100.status)
    if strong then return strong, SPF100.protection end
    return inventory:getFirstTypeRecurse(SPF50.status), SPF50.protection
end

local function removeCoverage(item)
    local container = item:getContainer()
    if isServer() then sendRemoveItemFromContainer(container, item) end
    container:Remove(item)
end

function Sunscreen.isTube(item)
    return item and item:getModule() == "Base" and tubes[item:getType()] ~= nil
end

function Sunscreen.canApply(player, item)
    return player and not player:isDead() and Sunscreen.isTube(item) and item:getCurrentUses() > 0
        and player:getInventory():getItemById(item:getID()) == item
end

function Sunscreen.apply(player, item)
    if not Sunscreen.canApply(player, item) then return false end

    local inventory = player:getInventory()
    local previous = findCoverage(inventory)
    local coverage = inventory:AddItem("Base." .. tubes[item:getType()].status)
    if not coverage then return false end
    if previous then removeCoverage(previous) end

    coverage:setCurrentUses(100)
    coverage:setFavorite(true)
    progressByPlayer[player] = nil
    if isServer() then sendAddItemToContainer(inventory, coverage) end
    item:UseAndSync()
    return true
end

function Sunscreen.protection(player)
    if not player then return 0.0 end
    local item, maximum = findCoverage(player:getInventory())
    return item and maximum * item:getCurrentUses() / 100 or 0.0
end

function Sunscreen.clear(player)
    local inventory = player:getInventory()
    local item = findCoverage(inventory)
    while item do
        removeCoverage(item)
        item = findCoverage(inventory)
    end
    progressByPlayer[player] = nil
end

function Sunscreen.update(player, elapsedMinutes)
    local inventory = player:getInventory()
    local item, maximum = findCoverage(inventory)
    if not item then
        progressByPlayer[player] = nil
        return 0.0
    end

    local progress = progressByPlayer[player]
    if not progress or progress.item ~= item then
        progress = { item = item, minutes = 0.0 }
        progressByPlayer[player] = progress
    end

    local wetness = math.max(0, math.min(WETNESS_MAX, player:getStats():get(CharacterStat.WETNESS)))
    progress.minutes = progress.minutes + elapsedMinutes * (1.0 + wetness / WETNESS_MAX)
    local consumed = math.floor(progress.minutes / MINUTES_PER_PERCENT)
    local remaining = item:getCurrentUses() - consumed
    if remaining <= 0 then
        progressByPlayer[player] = nil
        removeCoverage(item)
        return 0.0
    end
    if consumed > 0 then
        progress.minutes = progress.minutes - consumed * MINUTES_PER_PERCENT
        item:setCurrentUses(remaining)
        if isServer() then syncItemFields(player, item) end
    end
    return maximum * remaining / 100
end

return Sunscreen