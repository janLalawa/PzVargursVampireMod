---@alias LiquidProfiles table<string, table<string, number>>
---@type LiquidProfiles
local vampire = {
    VargursHumanBlood = {
        painReduction = 60.0,
        calories = 900,
        carbohydrates = 250,
        proteins = 250,
        lipids = 80,
        enduranceChange = 0.40,
        generalHealthChange = 80,
        hungerChange = -0.85,
        thirstChange = -1.5,
        foodSicknessChange = -20.0,
        poisonChange = -25.0,
        stressChange = -0.50,
        sunStressChange = -1.75,
        intoxicationChange = 35.0,
        panicChange = -20.0,
        boredomChange = -25.0,
        unhappinessChange = -50.0,
    },
    VargursVampireBlood = {
        hungerChange = -0.35,
        stressChange = -0.15,
    },
    VargursZombieBlood = {
        painReduction = 50.0,
        calories = 450,
        carbohydrates = 100,
        proteins = 200,
        lipids = 70,
        enduranceChange = 0.2,
        generalHealthChange = 25,
        hungerChange = -0.6,
        thirstChange = -1.1,
        foodSicknessChange = 0.0,
        poisonChange = 120.0,
        stressChange = 1.5,
        sunStressChange = -1.5,
        intoxicationChange = 30,
        panicChange = 30.0,
        boredomChange = 0.0,
        unhappinessChange = 25.0,
    },
    VargursBoiledZombieBlood = {
        painReduction = 50.0,
        calories = 500,
        carbohydrates = 100,
        proteins = 200,
        lipids = 70,
        enduranceChange = 0.2,
        generalHealthChange = 65,
        hungerChange = -0.8,
        thirstChange = -1.1,
        foodSicknessChange = 0.0,
        poisonChange = 25.0,
        stressChange = 0.7,
        sunStressChange = -1.5,
        intoxicationChange = 30,
        panicChange = 15.0,
        boredomChange = 0.0,
        unhappinessChange = -20.0,
    },
    AnimalBlood = {
        painReduction = 50.0,
        calories = 750,
        carbohydrates = 100,
        proteins = 200,
        lipids = 70,
        enduranceChange = 0.35,
        generalHealthChange = 65.0,
        hungerChange = -0.9,
        thirstChange = -1.25,
        foodSicknessChange = -10.0,
        poisonChange = -20.0,
        stressChange = -0.30,
        sunStressChange = -1.0,
        intoxicationChange = 35.0,
        panicChange = -20.0,
        boredomChange = -10.0,
        unhappinessChange = -40.0,
    },
}

---@type LiquidProfiles
local nonVampire = {
    VargursVampireBlood = {
        painReduction = 60.0,
        generalHealthChange = 300.0,
        intoxicationChange = 150.0,
        panicChange = 125.0,
        stressChange = 1.0,
        thirstChange = -0.8,
        hungerChange = -0.4,
        foodSicknessChange = 100.0,
    },
}

local gravePalate = {}
local zombieBloodPenalties = {
    poisonChange = true, foodSicknessChange = true, stressChange = true,
    intoxicationChange = true, panicChange = true, unhappinessChange = true,
}
for fluidType, profile in pairs(vampire) do
    if fluidType == "VargursZombieBlood" or fluidType == "VargursBoiledZombieBlood" then
        local safeProfile = {}
        for field, value in pairs(profile) do
            if not zombieBloodPenalties[field] or value <= 0 then safeProfile[field] = value end
        end
        gravePalate[fluidType] = safeProfile
    else
        gravePalate[fluidType] = profile
    end
end

return { vampire = vampire, nonVampire = nonVampire, gravePalate = gravePalate }

--[[ Vanilla Build 42 references (profiles apply per 1.0 fluid unit)

- 0.2-unit glass equivalents are less relevant for nutrition since we can match the game exactly :)
- calories: CowMilk = 615; Wine = 481 per unit.
- carbohydrates: CowMilk = 46 per unit.
- proteins: CowMilk = 33 per unit.
- lipids: CowMilk = 22 per unit.

- hungerChange: CowMilk script HungerChange = -50; equivalent here = -0.5 per unit.
- thirstChange: Water script ThirstChange = -50; equivalent here = -0.5 per unit.

- foodSicknessChange: Lemongrass script = -12 per item. 0.2-unit glass equivalent = -60
- stressChange: Magazine script StressChange = -0.15. 0.2-unit glass equivalent = -0.75
- intoxicationChange: Wine's alcohol = 0.12. 0.2-unit glass equivalent approximately 60
- panicChange: Panic is 0-100. 0.2-unit glass equivalent = 10
- boredomChange: Magazine script BoredomChange = -20. 0.2-unit glass equivalent = -100
- unhappinessChange: Wine script UnhappyChange = -20. -20 is equivalent since the wine script is based on a 1.0-unit bottle.
]]
