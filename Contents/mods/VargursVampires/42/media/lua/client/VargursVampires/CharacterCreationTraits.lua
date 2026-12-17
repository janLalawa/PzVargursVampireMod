require("OptionScreens/CharacterCreationProfession")

local picker = CharacterCreationProfession
local vampireId = "vargursvampires:vampire"
local dhampirId = "vargursvampires:dhampir"
local gravePalateId = "vargursvampires:gravepalate"
local dependentIds = {
    "vargursvampires:sunresistant", "vargursvampires:humangut", gravePalateId, "vargursvampires:easilyburned",
}

local function findTrait(list, id)
    local traitType = CharacterTrait.get(ResourceLocation.of(id))
    for index, row in ipairs(list.items) do
        if row.item:getType() == traitType then return index, row.item end
    end
end

local function meetsPrerequisite(screen, id)
    local selected = screen.listboxTraitSelected
    return findTrait(selected, vampireId) ~= nil or (id == gravePalateId and findTrait(selected, dhampirId) ~= nil)
end

local function dependentId(trait)
    local traitType = trait:getType()
    for _, id in ipairs(dependentIds) do
        if traitType == CharacterTrait.get(ResourceLocation.of(id)) then return id end
    end
end

local isTraitEnabled = picker.isTraitEnabled
function picker:isTraitEnabled(trait)
    local id = dependentId(trait)
    return isTraitEnabled(self, trait) and (not id or meetsPrerequisite(self, id))
end

local addTrait = picker.addTrait
function picker:addTrait(trait)
    if not dependentId(trait) or self:isTraitEnabled(trait) then
        return addTrait(self, trait)
    end
end

local removeTrait = picker.removeTrait
local function removeOrphanedTraits(screen)
    local removed = false
    for _, id in ipairs(dependentIds) do
        if not meetsPrerequisite(screen, id) then
            local index = findTrait(screen.listboxTraitSelected, id)
            if index then
                removeTrait(screen, index)
                removed = true
            end
        end
    end
    if removed then screen:checkXPBoost() end
end

function picker:removeTrait(index)
    removeTrait(self, index)
    if not self.vargursRemovingAllTraits then removeOrphanedTraits(self) end
end

local removeAllTraits = picker.removeAllTraits
function picker:removeAllTraits()
    self.vargursRemovingAllTraits = true
    removeAllTraits(self)
    self.vargursRemovingAllTraits = nil
    removeOrphanedTraits(self)
end

local loadBuild = picker.loadBuild
function picker:loadBuild(box)
    loadBuild(self, box)
    if not meetsPrerequisite(self, gravePalateId) then return end
    local name = box.options[box.selected]
    local build = name and BCRC.readSaveFile()[name]
    if not build then return end

    local requested = {}
    for _, token in ipairs(luautils.split(build, ";")) do
        requested[token] = true
    end
    local restored = false
    for _, id in ipairs(dependentIds) do
        local _, trait = findTrait(self.listboxTrait, id)
        if not trait then _, trait = findTrait(self.listboxBadTrait, id) end
        if trait and requested[trait:getType():getName()] then
            self:addTrait(trait)
            restored = true
        end
    end
    if restored then self:checkXPBoost() end
end