local State = require("VargursVampires/PlayerState/State")
local SustenanceValues = require("VargursVampires/Mechanics/Consumption/Liquid/SustenanceValues")
local ConsumptionEffects = require("VargursVampires/Mechanics/Consumption/Effects")
local Constants = require("VargursVampires/Infrastructure/Constants")
local VampireTurning = require("VargursVampires/Mechanics/Consumption/Liquid/VampireTurning")

---@class LiquidSustenancePolicy
local LiquidPolicy = {}
local ZOMBIE_BLOOD = { "VargursZombieBlood", "VargursBoiledZombieBlood" }

local function fluidAmount(container, fluid)
    if container:contains(fluid) then
        return container:getSpecificFluidAmount(fluid)
    end
    return 0.0
end

function LiquidPolicy.hasSafeZombieBlood(player, container)
    if isClient() and not isServer() then return false end
    for _, fluidType in ipairs(ZOMBIE_BLOOD) do
        local fluid = Fluid.Get(fluidType)
        if fluid and container:contains(fluid) then return State.hasGravePalate(player) end
    end
    return false
end

function LiquidPolicy.drink(player, container, percentage, useUtensil)
    if not LiquidPolicy.hasSafeZombieBlood(player, container) then
        return player:DrinkFluid(container, percentage, useUtensil)
    end
    if percentage <= 0 then return false end

    local before = container:getAmount()
    local serving = FluidContainer.CreateContainer()
    local ok, result = pcall(function()
        serving:setCapacity(container:getCapacity())
        serving:copyFluidsFrom(container)
        local zombieVolume = 0
        for _, fluidType in ipairs(ZOMBIE_BLOOD) do
            local fluid = Fluid.Get(fluidType)
            if fluid and serving:contains(fluid) then
                zombieVolume = zombieVolume + fluidAmount(serving, fluid)
                serving:adjustSpecificFluidAmount(fluid, 0)
            end
        end
        -- Human blood has the same native nutrition and thirst properties, without native poison.
        serving:addFluid(Fluid.Get("VargursHumanBlood"), zombieVolume)
        local servingAmount = serving:getAmount()
        if math.abs(servingAmount - before) > 0.000001 then return false end

        local drank = player:DrinkFluid(serving, percentage, useUtensil)
        local consumed = math.max(0, servingAmount - serving:getAmount())
        if consumed > 0 then container:adjustAmount(before - consumed) end
        return drank
    end)
    FluidContainer.DisposeContainer(serving)
    if not ok then error(result) end
    return result
end

---@param container FluidContainer
---@param profiles LiquidProfiles
local function snapshot(container, profiles)
    local portions = {}
    for fluidType, profile in pairs(profiles) do
        local fluid = Fluid.Get(fluidType)
        local amount = fluid and fluidAmount(container, fluid) or 0.0
        if amount > 0.0 then
            table.insert(portions, { fluid = fluid, fluidType = fluidType, profile = profile, amount = amount })
        end
    end
    return portions
end

---@param player IsoPlayer
---@param container FluidContainer
---@param vanillaDrink fun():any
---@param onConsumed? fun(amounts: table<string, number>)
---@return any
function LiquidPolicy.consumeFluid(player, container, vanillaDrink, onConsumed)
    if isClient() and not isServer() then
        return vanillaDrink()
    end

    local profiles = LiquidPolicy.hasSafeZombieBlood(player, container) and SustenanceValues.gravePalate
        or State.canFeedOnBlood(player) and SustenanceValues.vampire or SustenanceValues.nonVampire
    local portions = snapshot(container, profiles)
    local result = vanillaDrink()
    if #portions == 0 then
        return result
    end

    local effects
    local consumed = onConsumed and {} or nil
    for _, portion in ipairs(portions) do
        local consumedAmount = portion.amount - fluidAmount(container, portion.fluid)
        if consumedAmount > 0.0 then
            effects = effects or {}
            ConsumptionEffects.accumulate(effects, portion.profile, consumedAmount)
            if consumed then
                consumed[portion.fluidType] = consumedAmount
            end
        end
    end
    if not effects then
        return result
    end

    ConsumptionEffects.apply(player, effects)

    local nourishment = math.max(0.0, -(effects.hungerChange or 0.0))
    if nourishment > 0.0 then
        local timer = player:getBodyDamage():getHealthFromFoodTimer()
        ConsumptionEffects.setFoodTimer(player, timer + nourishment * Constants.FOOD_TIMER_PER_HUNGER)
    end

    if onConsumed and consumed then
        onConsumed(consumed)
    end

    return result
end

---@param action ISDrinkFluidAction
---@param vanillaDrink fun():any
---@return any
function LiquidPolicy.consume(action, vanillaDrink)
    return LiquidPolicy.consumeFluid(action.character, action.fluidContainer, vanillaDrink, function(consumed)
        VampireTurning.observeDrink(action, consumed)
    end)
end

return LiquidPolicy
