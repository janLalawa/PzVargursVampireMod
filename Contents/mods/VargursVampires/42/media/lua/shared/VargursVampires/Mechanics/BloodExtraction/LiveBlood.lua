local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local Health = require("VargursVampires/PlayerState/Health")
local Effects = require("VargursVampires/Mechanics/Consumption/Effects")
local ExtractionPolicy = require("VargursVampires/Mechanics/BloodExtraction/ExtractionPolicy")
local ExtractionValues = require("VargursVampires/Mechanics/BloodExtraction/ExtractionValues")

local LiveBlood = {
    duration = 180,
    maximum = 0.45,
    minimumHealth = 25,
    healthCost = 60,
    statCosts = { hungerChange = 0.40, thirstChange = 0.35, enduranceChange = -0.30 },
}

function LiveBlood.fluidType(donor)
    return State.isVampire(donor) and "VargursVampireBlood" or ExtractionValues.human.fluidType
end

local function findDrawSite(damage)
    local forearm = damage:getBodyPart(BodyPartType.ForeArm_L)
    if not forearm:bandaged() then return forearm end
    local upperArm = damage:getBodyPart(BodyPartType.UpperArm_L)
    if not upperArm:bandaged() then return upperArm end
    local rightForearm = damage:getBodyPart(BodyPartType.ForeArm_R)
    if not rightForearm:bandaged() then return rightForearm end
    local rightUpperArm = damage:getBodyPart(BodyPartType.UpperArm_R)
    if not rightUpperArm:bandaged() then return rightUpperArm end
end

function LiveBlood.canExtract(player, item, tool)
    local config = Config.get()
    if not config.enabled or config.uninstall or not player or player:isDead() or player:getVehicle() or player:isGodMod() then
        return false
    end
    local damage = player:getBodyDamage()
    if damage:getOverallBodyHealth() <= LiveBlood.minimumHealth or not findDrawSite(damage) then return false end
    local inventory = player:getInventory()
    return item and inventory:getItemById(item:getID()) == item
        and ExtractionPolicy.isTool(tool) and inventory:getItemById(tool:getID()) == tool
        and not ExtractionPolicy.containerReason(item, LiveBlood.fluidType(player))
end

function LiveBlood.extract(player, item, tool)
    if isClient() or not LiveBlood.canExtract(player, item, tool) then return 0.0 end
    local damage = player:getBodyDamage()
    local part = findDrawSite(damage)
    local container = item:getFluidContainer()
    local amount = math.min(LiveBlood.maximum, container:getFreeCapacity(),
        (damage:getOverallBodyHealth() - LiveBlood.minimumHealth) / LiveBlood.healthCost)
    if amount <= 0.000001 then return 0.0 end

    local before = container:getAmount()
    container:addFluid(Fluid.Get(LiveBlood.fluidType(player)), amount)
    local added = container:getAmount() - before
    if added <= 0.0 then return 0.0 end

    if not part:isCut() then part:setCut(true, true) end
    damage:ReduceGeneralHealth(LiveBlood.healthCost * added)
    damage:calculateOverallHealth()
    Health.queueSync(player)
    Effects.apply(player, LiveBlood.statCosts, added)
    item:syncItemFields()
    return added
end

return LiveBlood