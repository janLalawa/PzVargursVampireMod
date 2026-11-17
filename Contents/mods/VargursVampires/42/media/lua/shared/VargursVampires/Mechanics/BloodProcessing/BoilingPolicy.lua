local Config = require("VargursVampires/Infrastructure/Config")

local BoilingPolicy = {
    rawFluidType = "VargursZombieBlood",
    boiledFluidType = "VargursBoiledZombieBlood",
    minimumHeat = 1.6,
    yieldFraction = 0.5,
}

function BoilingPolicy.canBoil(item)
    if not item or item:isSealed() then
        return false
    end

    local fluids = item:getFluidContainer()
    if not fluids or fluids:isEmpty() then
        return false
    end

    local raw = Fluid.Get(BoilingPolicy.rawFluidType)
    local boiled = Fluid.Get(BoilingPolicy.boiledFluidType)
    if not raw or not boiled or not fluids:contains(raw) then
        return false
    end

    local container = item:getOutermostContainer()
    if not container or container:getTemperature() <= BoilingPolicy.minimumHeat then
        return false
    end

    if not item:hasTag(ItemTag.COOKABLE) and not (container:isMicrowave() and item:hasTag(ItemTag.COOKABLE_MICROWAVE)) then
        return false
    end

    return item:getItemHeat() > BoilingPolicy.minimumHeat
end

function BoilingPolicy.convert(item)
    if (isClient() and not isServer()) or not BoilingPolicy.canBoil(item) or not Config.get().enabled then
        return false
    end

    local fluids = item:getFluidContainer()
    local raw = Fluid.Get(BoilingPolicy.rawFluidType)
    local boiled = Fluid.Get(BoilingPolicy.boiledFluidType)
    local rawAmount = fluids:getSpecificFluidAmount(raw)
    local boiledBefore = fluids:getSpecificFluidAmount(boiled)

    -- Remove raw first so the 8-fluid limit and blend checks see the post-boil mixture.
    fluids:adjustSpecificFluidAmount(raw, 0.0)
    fluids:addFluid(boiled, rawAmount * BoilingPolicy.yieldFraction)
    if fluids:getSpecificFluidAmount(boiled) <= boiledBefore then
        fluids:addFluid(raw, rawAmount)
        return false
    end

    item:sendSyncEntity(nil)
    return true
end

return BoilingPolicy
