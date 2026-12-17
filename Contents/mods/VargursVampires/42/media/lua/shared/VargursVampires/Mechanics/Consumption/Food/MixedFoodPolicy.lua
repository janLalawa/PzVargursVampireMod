local MixedFoodPolicy = {}
local FoodConsumptionSnapshot = require("VargursVampires/Mechanics/Consumption/Food/FoodConsumptionSnapshot")
local ConsumptionEffects = require("VargursVampires/Mechanics/Consumption/Effects")
local SustenanceValues = require("VargursVampires/Mechanics/Consumption/Food/SustenanceValues")

local function foodComposition(item, humanGut, gravePalate, vanillaDiet)
    local components = item:getExtraItems()
    local sustainingHunger = 0.0
    local totalHunger = 0.0
    local ordinaryPoison = 0.0
    local hasBlood = false
    local weightedEffects = {}

    local function addComponent(fullType)
        local scriptItem = getScriptManager():FindItem(fullType)
        local hunger = math.abs(scriptItem:getHungerChange())

        totalHunger = totalHunger + hunger

        if vanillaDiet then
            local share = fullType == SustenanceValues.bloodSpice and 1 or SustenanceValues.gravePalateNutritionShare
            sustainingHunger = sustainingHunger + share * hunger
            return
        end

        local foodType = getItemFoodType(fullType)
        local profile, ordinaryIncompatible = SustenanceValues.get(foodType, fullType, nil, humanGut, gravePalate)
        sustainingHunger = sustainingHunger + profile.retainVanillaNutrition * hunger
        if fullType == SustenanceValues.bloodSpice then
            hasBlood = true
        elseif ordinaryIncompatible then
            ordinaryPoison = ordinaryPoison + profile.poisonChange * hunger
        end

        ConsumptionEffects.accumulate(weightedEffects, profile, hunger)
    end

    if components then
        for index = 0, components:size() - 1 do
            addComponent(components:get(index))
        end
    end

    local spices = item:getSpices()
    if spices then
        for index = 0, spices:size() - 1 do
            local fullType = spices:get(index)
            if SustenanceValues.items[fullType] then
                addComponent(fullType)
            end
        end
    end

    if vanillaDiet then
        return totalHunger > 0 and sustainingHunger / totalHunger or SustenanceValues.gravePalateNutritionShare
    end
    if totalHunger <= 0.0 then
        local profile = SustenanceValues.get(nil, nil, nil, humanGut, gravePalate)
        return profile.retainVanillaNutrition, profile
    end
    if hasBlood then
        weightedEffects.poisonChange = (weightedEffects.poisonChange or 0.0)
            - ordinaryPoison * SustenanceValues.bloodSpicePoisonReduction
    end
    local effects = {}
    ConsumptionEffects.accumulate(effects, weightedEffects, 1.0 / totalHunger)
    return math.max(0.0, sustainingHunger / totalHunger), effects
end

local function eatWithoutVanillaSickness(item, vanillaEat)
    local dangerousUncooked = item:isbDangerousUncooked()
    local foodSicknessChange = item:getFoodSicknessChange()

    if not item:isRotten() then
        item:setbDangerousUncooked(false)
        item:setFoodSicknessChange(0)
    end

    local result = vanillaEat()
    item:setbDangerousUncooked(dangerousUncooked)
    item:setFoodSicknessChange(foodSicknessChange)
    return result
end

function MixedFoodPolicy.consume(player, item, portion, vanillaEat, humanGut, gravePalate)
    local nutritionShare, profile = foodComposition(item, humanGut, gravePalate)
    local before = FoodConsumptionSnapshot.capture(player, item)
    local result = eatWithoutVanillaSickness(item, vanillaEat)
    local after = FoodConsumptionSnapshot.capture(player, item)

    FoodConsumptionSnapshot.apply(player, before, after, nutritionShare, profile)

    return result
end

function MixedFoodPolicy.gravePalateVanillaShare(item)
    return foodComposition(item, false, true, true)
end

return MixedFoodPolicy
