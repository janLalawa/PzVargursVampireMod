local Config = require("VargursVampires/Infrastructure/Config")
local HUMAN_BLOOD_BOTTLE = "VargursHumanBloodBottle"
local VAMPIRE_BLOOD_BOTTLE = "Base.VargursVampireBloodBottle"
local VAMPIRE_BLOOD_CHANCE = 0.275
local DEFAULT_LOOT_AMOUNT = 0.6
local AMBULANCE_BLOOD_WEIGHT = 45.0

local HUMAN_BLOOD_WEIGHTS = {
    FridgeMedical = 28.0,
    HospitalRoomFridge = 18.0,
    HospitalRoomShelves = 2.6,
    MedicalCabinet = 0.6,
    MedicalClinicDrugs = 5,
    MedicalOfficeCounter = 1.2,
    MedicalStorageDrugs = 4.4,
    MorgueChemicals = 6,
    StoreShelfMedical = 1.2,
}

local SUNSCREEN_WEIGHTS = {
    BathroomCabinet = { spf50 = 8.4, spf100 = 0.60 },
    BathroomCounter = { spf50 = 7.2, spf100 = 0.18 },
    BathroomCounterMotel = { spf50 = 3.6, spf100 = 0.12 },
    BathroomShelf = { spf50 = 4.8, spf100 = 0.12 },
    CrateHumanitarian = { spf50 = 2.4, spf100 = 0.12 },
    HospitalRoomShelves = { spf50 = 6.0, spf100 = 3.6 },
    MedicalCabinet = { spf50 = 2.4, spf100 = 0.12 },
    MedicalClinicDrugs = { spf50 = 4.8, spf100 = 0.96 },
    MedicalStorageDrugs = { spf50 = 3.6, spf100 = 1.2 },
    PharmacyCosmetics = { spf50 = 9.6, spf100 = 7.2 },
    SafehouseMedical_Mid = { spf50 = 4.8, spf100 = 1.2 },
    StoreShelfMedical = { spf50 = 6.0, spf100 = 0.90 },
}

local function setLoot(distribution, itemName, chance)
    if not distribution or type(distribution.items) ~= "table" then
        return
    end

    for index = 1, #distribution.items, 2 do
        if distribution.items[index] == itemName then
            if chance > 0.0 then
                distribution.items[index + 1] = chance
            else
                table.remove(distribution.items, index + 1)
                table.remove(distribution.items, index)
            end
            return
        end
    end

    if chance <= 0.0 then
        return
    end
    distribution.items[#distribution.items + 1] = itemName
    distribution.items[#distribution.items + 1] = chance
end

local function applyLootAmounts(humanBloodMultiplier, enabled)
    local distributions = ProceduralDistributions.list
    for distributionName, chance in pairs(HUMAN_BLOOD_WEIGHTS) do
        setLoot(distributions[distributionName], HUMAN_BLOOD_BOTTLE, chance * humanBloodMultiplier)
    end
    if VehicleDistributions then
        setLoot(VehicleDistributions.AmbulanceTruckBed, HUMAN_BLOOD_BOTTLE,
            AMBULANCE_BLOOD_WEIGHT * humanBloodMultiplier)
    end
    setLoot(distributions.FridgeRich, VAMPIRE_BLOOD_BOTTLE, enabled and VAMPIRE_BLOOD_CHANCE or 0.0)
    for distributionName, weights in pairs(SUNSCREEN_WEIGHTS) do
        if weights.spf50 then
            setLoot(distributions[distributionName], "Base.VargursSunscreen50", enabled and weights.spf50 or 0.0)
        end
        if weights.spf100 then
            setLoot(distributions[distributionName], "Base.VargursSunscreen100", enabled and weights.spf100 or 0.0)
        end
    end
end

Events.OnPreDistributionMerge.Add(function()
    applyLootAmounts(1.0, true)
end)

Events.OnGameTimeLoaded.Add(function()
    if isClient() then
        return
    end
    local config = Config.get()
    local multiplier = config.bloodLoot / DEFAULT_LOOT_AMOUNT
    if multiplier == 1.0 and config.enabled then
        return
    end
    applyLootAmounts(multiplier, config.enabled)
    IsoWorld.parseDistributions()
end)
