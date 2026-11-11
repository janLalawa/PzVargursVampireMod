---@class VargursExtraSunProtectionArea
---@field region string
---@field transmissionMultiplier? number

---@class VargursClothingItemOverride
---@field profile? string
---@field transmissionMultiplier? number
---@field ExtraProtectionAreas? (string|VargursExtraSunProtectionArea)[]

---@class VargursSunRegionProfile
---@field uncoveredTransmission number
---@field oneLayerTransmission number
---@field twoLayerTransmission number
---@field additionalLayerTransmissionMultiplier number
---@field windTransmissionMultiplierAtMax number
---@field insulationTransmissionMultiplierAtMax number
---@field materialStackingStrengths number[]
---@field additionalMaterialStackingStrength number

---@class VargursResolvedSunRegionProfile: VargursSunRegionProfile
---@field weight number

---@class VargursClothingProtectionValues
---@field itemOverrides table<string, VargursClothingItemOverride>
---@field clothingProfiles table<string, VargursClothingItemOverride?>
---@field regionProfiles table<string, VargursSunRegionProfile?>
---@field regions table<string, {weight: number, profile: string}?>
---@field get? fun(regionName: string): VargursResolvedSunRegionProfile
---@type VargursClothingProtectionValues
local ProtectionValues = {
    clothingProfiles = {
        Sealed = {
            transmissionMultiplier = 0.1,
        },
        FaceCover = {
            transmissionMultiplier = 0.25,
        },
        ReducedHeadwear = {
            transmissionMultiplier = 0.90,
            ExtraProtectionAreas = { "Head" },
        },
        WideBrimHat = {
            transmissionMultiplier = 0.15,
            ExtraProtectionAreas = {
                { region = "Neck", transmissionMultiplier = 0.5 },
                "Head",
            },
        },
    },
    itemOverrides = {
        ["Base.HazmatSuit"] = { profile = "Sealed" },
        ["Base.Hat_BalaclavaFace"] = { profile = "FaceCover" },
        ["Base.Hat_BalaclavaFull"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFace"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFull"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFace_Green"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFull_Green"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFace_Burlap"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFull_Burlap"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFace_Cotton"] = { profile = "FaceCover" },
        ["Base.Hat_ShemaghFull_Cotton"] = { profile = "FaceCover" },
        ["Base.ShemaghScarfFace"] = { profile = "FaceCover" },
        ["Base.ShemaghScarfFace_Green"] = { profile = "FaceCover" },
        ["Base.Hat_TarpHat"] = { profile = "WideBrimHat" },
        ["Base.Hat_Ranger"] = { profile = "WideBrimHat" },
        ["Base.Hat_Sheriff"] = { profile = "WideBrimHat" },
        ["Base.Hat_SummerHat"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy_Black"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy_White"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy_CowHide"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy_Angus"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy_Holstein"] = { profile = "WideBrimHat" },
        ["Base.Hat_Cowboy_Simmental"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat_CamoGreen"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat_OliveDrab"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat_DesertCamoNew"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat_MiliusCamo"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat_TigerStripeCamo"] = { profile = "WideBrimHat" },
        ["Base.Hat_BonnieHat_DesertCamo"] = { profile = "WideBrimHat" },
        ["Base.Hat_Witch"] = { profile = "WideBrimHat" },
        ["Base.Hat_Wizard"] = { profile = "WideBrimHat" },
        ["Base.Hat_Sweatband"] = { profile = "ReducedHeadwear" },
        ["Base.Hat_SurgicalCap"] = { profile = "ReducedHeadwear" },
    },
    regionProfiles = {
        Standard = {
            uncoveredTransmission = 1.0,
            oneLayerTransmission = 0.75,
            twoLayerTransmission = 0.15,
            additionalLayerTransmissionMultiplier = 0.70,
            windTransmissionMultiplierAtMax = 0.40,
            insulationTransmissionMultiplierAtMax = 0.40,
            materialStackingStrengths = { 1.0, 0.7, 0.5 },
            additionalMaterialStackingStrength = 0.35,
        },
        Neck = {
            uncoveredTransmission = 1.0,
            oneLayerTransmission = 0.35,
            twoLayerTransmission = 0.15,
            additionalLayerTransmissionMultiplier = 0.70,
            windTransmissionMultiplierAtMax = 0.23,
            insulationTransmissionMultiplierAtMax = 0.23,
            materialStackingStrengths = { 1.0, 0.7, 0.5 },
            additionalMaterialStackingStrength = 0.35,
        },
        Hands = {
            uncoveredTransmission = 1.0,
            oneLayerTransmission = 0.20,
            twoLayerTransmission = 0.05,
            additionalLayerTransmissionMultiplier = 0.70,
            windTransmissionMultiplierAtMax = 0.23,
            insulationTransmissionMultiplierAtMax = 0.23,
            materialStackingStrengths = { 1.0, 0.7, 0.5 },
            additionalMaterialStackingStrength = 0.35,
        },
        UpperLegsAndGroin = {
            uncoveredTransmission = 1.0,
            oneLayerTransmission = 0.45,
            twoLayerTransmission = 0.15,
            additionalLayerTransmissionMultiplier = 0.70,
            windTransmissionMultiplierAtMax = 0.23,
            insulationTransmissionMultiplierAtMax = 0.23,
            materialStackingStrengths = { 1.0, 0.7, 0.5 },
            additionalMaterialStackingStrength = 0.35,
        },
        Feet = {
            uncoveredTransmission = 1.0,
            oneLayerTransmission = 0.5,
            twoLayerTransmission = 0.15,
            additionalLayerTransmissionMultiplier = 0.70,
            windTransmissionMultiplierAtMax = 0.28,
            insulationTransmissionMultiplierAtMax = 0.28,
            materialStackingStrengths = { 1.0, 0.7, 0.5 },
            additionalMaterialStackingStrength = 0.35,
        },
    },
    regions = {
        Head = { weight = 7.0, profile = "Standard" },
        Neck = { weight = 2.0, profile = "Neck" },
        Torso_Upper = { weight = 12.0, profile = "Standard" },
        Torso_Lower = { weight = 8.0, profile = "Standard" },
        Back = { weight = 20.0, profile = "Standard" },
        Groin = { weight = 3.0, profile = "UpperLegsAndGroin" },
        UpperArm_L = { weight = 5.0, profile = "Standard" },
        UpperArm_R = { weight = 5.0, profile = "Standard" },
        ForeArm_L = { weight = 7.0, profile = "Standard" },
        ForeArm_R = { weight = 7.0, profile = "Standard" },
        Hand_L = { weight = 5.0, profile = "Hands" },
        Hand_R = { weight = 5.0, profile = "Hands" },
        UpperLeg_L = { weight = 8.0, profile = "UpperLegsAndGroin" },
        UpperLeg_R = { weight = 8.0, profile = "UpperLegsAndGroin" },
        LowerLeg_L = { weight = 6.0, profile = "Standard" },
        LowerLeg_R = { weight = 6.0, profile = "Standard" },
        Foot_L = { weight = 2.0, profile = "Feet" },
        Foot_R = { weight = 2.0, profile = "Feet" },
    },
}

function ProtectionValues.get(regionName)
    local region = ProtectionValues.regions[regionName]
    local profileName = region and region.profile or "Standard"
    local source = assert(ProtectionValues.regionProfiles[profileName], "Unknown sun region profile: " .. profileName)
    local profile = {}

    for field, value in pairs(source) do
        profile[field] = value
    end
    profile.weight = region and region.weight or 1.0

    ---@cast profile VargursResolvedSunRegionProfile
    return profile
end

---@param fullType string
---@return VargursClothingItemOverride
function ProtectionValues.getItemOverride(fullType)
    local itemOverride = ProtectionValues.itemOverrides[fullType]
    local reducedHeadwear = fullType:match("^Base%.Hat_BaseballCap")
        or fullType:match("^Base%.Hat_Beret")
        or fullType == "Base.Hat_ChefHat"
        or fullType:match("^Base%.Hat_PartyHat")
        or fullType:match("^Base%.Hat_Visor")
    if not itemOverride and reducedHeadwear then
        itemOverride = { profile = "ReducedHeadwear" }
    end
    itemOverride = itemOverride or {}
    local profile = {}
    if itemOverride.profile then
        local source = assert(ProtectionValues.clothingProfiles[itemOverride.profile], "Unknown sun clothing profile: " .. itemOverride.profile)
        for field, value in pairs(source) do
            profile[field] = value
        end
    end
    for field, value in pairs(itemOverride) do
        if field ~= "profile" then
            profile[field] = value
        end
    end
    return profile
end

return ProtectionValues
