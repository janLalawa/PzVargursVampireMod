local Config = require("VargursVampires/Infrastructure/Config")
local HUMAN_BLOOD_BOTTLE = "VargursHumanBloodBottle"
local VAMPIRE_BLOOD_BOTTLE = "Base.VargursVampireBloodBottle"
local VAMPIRE_BLOOD_CHANCE = 0.02
local DEFAULT_LOOT_AMOUNT = 0.6
local BASE_CHANCES = {
    FridgeMedical = 0.5,
    HospitalRoomFridge = 0.5,
    HospitalRoomShelves = 0.2,
    MedicalCabinet = 0.1,
    MedicalClinicDrugs = 0.1,
    MedicalStorageDrugs = 0.1,
}

local function setLoot(distributionName, itemName, chance)
    local distribution = ProceduralDistributions.list[distributionName]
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
    for distributionName, chance in pairs(BASE_CHANCES) do
        setLoot(distributionName, HUMAN_BLOOD_BOTTLE, chance * humanBloodMultiplier)
    end
    setLoot("FridgeRich", VAMPIRE_BLOOD_BOTTLE, enabled and VAMPIRE_BLOOD_CHANCE or 0.0)
    setLoot("BathroomCabinet", "Base.VargursSunscreen50", enabled and 6.0 or 0.0)
    setLoot("MedicalCabinet", "Base.VargursSunscreen50", enabled and 2.0 or 0.0)
    setLoot("BathroomCabinet", "Base.VargursSunscreen100", enabled and 0.15 or 0.0)
    setLoot("BathroomCounter", "Base.VargursSunscreen50", enabled and 6.0 or 0.0)
    setLoot("BathroomCounter", "Base.VargursSunscreen100", enabled and 0.15 or 0.0)
    setLoot("HospitalRoomShelves", "Base.VargursSunscreen100", enabled and 0.75 or 0.0)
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
