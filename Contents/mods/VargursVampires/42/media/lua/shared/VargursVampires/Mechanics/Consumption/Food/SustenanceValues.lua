local FoodTypes = require("VargursVampires/Mechanics/Consumption/Food/FoodTypes")
local HUMAN_GUT_NUTRITION_SHARE = 0.50
local HUMAN_GUT_POISON_MULTIPLIER = 0.10
local nutritionFields = { "hungerChange", "calories", "carbohydrates", "proteins", "lipids" }

-- Extra amounts for vampires per 10 hunger points consumed (0.10 native hunger reduction).
local SustenanceValues = {
    gravePalateNutritionShare = 0.50,
    bloodSpice = "Base.VargursBloodSpice",
    bloodSpicePoisonReduction = 0.35,
    sustaining = {
        retainVanillaNutrition = 1,
        calories = 60.0,
        carbohydrates = 50,
        proteins = 5.0,
        lipids = 50.0,
        hungerChange = -0.02,
        thirstChange = -0.02,
        foodSicknessChange = 0.0,
        poisonChange = 0.0,
        stressChange = 0.0,
        intoxicationChange = 0.0,
        panicChange = 0.0,
        boredomChange = -1,
        unhappinessChange = 0.0,
    },
    sustainingRaw = {
        retainVanillaNutrition = 1.1,
        calories = 90.0,
        proteins = 10.0,
        lipids = 50.0,
        carbohydrates = 50.0,
        hungerChange = -0.08,
        thirstChange = -0.04,
        foodSicknessChange = 0.0,
        poisonChange = -1.0,
        stressChange = 0.0,
        intoxicationChange = 0.0,
        panicChange = 0.0,
        boredomChange = 0,
        unhappinessChange = -10,
        generalHealthChange = 2.5,
    },
    incompatible = {
        retainVanillaNutrition = 0.0,
        calories = 0.0,
        carbohydrates = 0.0,
        proteins = 0.0,
        lipids = 0.0,
        hungerChange = 0.0,
        thirstChange = 0.0,
        foodSicknessChange = 0.0,
        poisonChange = 8.0,
        stressChange = 0.1,
        intoxicationChange = 0.0,
        panicChange = 0.0,
        boredomChange = 0.0,
        unhappinessChange = 0.5,
    },
    foodTypes = {},
    items = {
        ["Base.VargursBloodSpice"] = {
            retainVanillaNutrition = 1.0,
            calories = 120.0,
            proteins = 12.0,
            enduranceChange = 0.1,
            generalHealthChange = 2.5,
            poisonChange = -5.0,
            foodSicknessChange = -5.0,
            stressChange = -0.1,
            unhappinessChange = -0.1,
        },
        ["Base.Garlic"] = {
            poisonChange = 120.0,
            stressChange = 0.7,
            unhappinessChange = 5.0,
        },
        ["Base.PowderedGarlic"] = {
            poisonChange = 120.0,
            stressChange = 0.7,
            unhappinessChange = 5.0,
        },
        ["Base.WildGarlic2"] = {
            poisonChange = 120.0,
            stressChange = 0.7,
            unhappinessChange = 5.0,
        },
        ["Base.WildGarlicDried"] = {
            poisonChange = 120.0,
            stressChange = 0.7,
            unhappinessChange = 5.0,
        },
    },
}

function SustenanceValues.get(foodType, fullType, rawEligible, humanGut, gravePalate)
    local sustaining = FoodTypes.isSustaining(foodType, fullType)
    local defaults = sustaining and SustenanceValues.sustaining or SustenanceValues.incompatible
    local rawOverride = sustaining and rawEligible and SustenanceValues.sustainingRaw or nil
    local typeOverride = SustenanceValues.foodTypes[foodType]
    local itemOverride = SustenanceValues.items[fullType]
    local hasOverrides = rawOverride or typeOverride or itemOverride
    local ordinaryIncompatible = not sustaining and not hasOverrides
    local reduceNutrition = gravePalate and fullType ~= SustenanceValues.bloodSpice
    if not hasOverrides and not reduceNutrition and (not humanGut or sustaining) then
        return defaults, ordinaryIncompatible
    end

    local profile = {}

    for field, value in pairs(defaults) do
        profile[field] = value
    end

    for field, value in pairs(rawOverride or {}) do
        profile[field] = value
    end

    for field, value in pairs(typeOverride or {}) do
        profile[field] = value
    end

    for field, value in pairs(itemOverride or {}) do
        profile[field] = value
    end

    if humanGut and profile.retainVanillaNutrition == 0 then
        profile.retainVanillaNutrition = HUMAN_GUT_NUTRITION_SHARE
        profile.poisonChange = profile.poisonChange * HUMAN_GUT_POISON_MULTIPLIER
    end

    if reduceNutrition then
        local share = SustenanceValues.gravePalateNutritionShare
        profile.retainVanillaNutrition = profile.retainVanillaNutrition * share
        for _, field in ipairs(nutritionFields) do
            profile[field] = (profile[field] or 0) * share
        end
    end

    return profile, ordinaryIncompatible
end

return SustenanceValues
