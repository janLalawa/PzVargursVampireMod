local Config = require("VargursVampires/Infrastructure/Config")
local BloodSenseObjectEchoes = require("VargursVampires/Mechanics/BloodSense/BloodSenseObjectEchoes")

local BloodSenseHighlights = {}

local FADE_IN_SECONDS = 0.35
local FADE_OUT_SECONDS = 0.45
local GRACE_SECONDS = 0.35
local ECHO_MEMORY_SECONDS = 0.75
local HIGHLIGHT_RGB = { red = 0.66, green = 0.57, blue = 0.57 }
local PLAYER_HIGHLIGHT_RGB = { red = 0.70, green = 0.82, blue = 0.96 }

local outlinedCharacters = {}
local ownedObjectHighlights = {}

local function matchesBloodSenseColor(object)
    if type(object.getHighlightColor) ~= "function" then
        return false
    end

    local color = object:getHighlightColor(0)
    if not color or type(color.getR) ~= "function" then
        return false
    end

    local redDelta = math.abs(color:getR() - HIGHLIGHT_RGB.red)
    local greenDelta = math.abs(color:getG() - HIGHLIGHT_RGB.green)
    local blueDelta = math.abs(color:getB() - HIGHLIGHT_RGB.blue)
    return redDelta <= 0.05 and greenDelta <= 0.05 and blueDelta <= 0.05
end

local function stillOwnsObjectHighlight(object)
    return object:isHighlighted(0) and matchesBloodSenseColor(object)
end

local function setCharacterOutlineColor(character, state)
    local color = state.color
    character:setOutlineHighlightCol(0, color.red, color.green, color.blue, state.strength)
end

local function updateObjectHighlightColor(object, state)
    local alpha = state.strength * state.darkness * state.brightness
    if alpha == state.appliedAlpha then
        return
    end

    object:setHighlightColor(0, HIGHLIGHT_RGB.red, HIGHLIGHT_RGB.green, HIGHLIGHT_RGB.blue, alpha)
    state.appliedAlpha = alpha
end

local function refreshCharacterOutlines(contacts, elapsedSeconds)
    local activeCharacters = {}

    for _, contact in ipairs(contacts) do
        local character = contact.object

        if character and not character:isDead() and character:getCurrentSquare() then
            local state = outlinedCharacters[character] or { strength = 0.0, grace = 0.0 }

            state.strength = math.min(1.0, state.strength + elapsedSeconds / FADE_IN_SECONDS)
            state.grace = GRACE_SECONDS
            state.color = HIGHLIGHT_RGB

            if contact.kind == "player" then
                state.color = PLAYER_HIGHLIGHT_RGB
            end

            setCharacterOutlineColor(character, state)
            character:setOutlineHighlight(0, true)
            outlinedCharacters[character] = state
            activeCharacters[character] = true
        end
    end
    return activeCharacters
end

local function refreshObjectEcho(object, darkness, brightness, elapsedSeconds)
    local state = ownedObjectHighlights[object]
    if brightness == 0 then
        if state and stillOwnsObjectHighlight(object) then
            object:setHighlighted(0, false, false)
        end
        ownedObjectHighlights[object] = nil
        return
    end

    local alreadyHighlighted = object:isHighlighted(0)

    if alreadyHighlighted then
        if not state or not matchesBloodSenseColor(object) then
            ownedObjectHighlights[object] = nil
            return
        end
    else
        state = { strength = 0.0 }
    end

    state.echoMemory = ECHO_MEMORY_SECONDS
    state.darkness = darkness
    state.brightness = brightness
    state.strength = math.min(1.0, state.strength + elapsedSeconds / FADE_IN_SECONDS)
    state.grace = GRACE_SECONDS
    
    updateObjectHighlightColor(object, state)
    if not alreadyHighlighted then
        object:setHighlighted(0, true, false)
    end
    ownedObjectHighlights[object] = state
end

local function refreshObjectEchoes(echoes, elapsedSeconds)
    local config = Config.get()
    local activeObjects = {}
    for _, echo in ipairs(echoes) do
        local object = echo.object
        local brightness = BloodSenseObjectEchoes.getBrightness(object, config)
        refreshObjectEcho(object, echo.darkness, brightness, elapsedSeconds)
        activeObjects[object] = true
    end
    return activeObjects
end

local function ageCharacterOutlines(activeCharacters, elapsedSeconds)
    local fadeStep = elapsedSeconds / FADE_OUT_SECONDS
    for character, state in pairs(outlinedCharacters) do

        if not activeCharacters[character] then
            if state.grace > 0.0 then
                state.grace = math.max(0.0, state.grace - elapsedSeconds)

            elseif state.strength <= fadeStep then
                character:setOutlineHighlight(0, false)
                outlinedCharacters[character] = nil
                
            else
                state.strength = state.strength - fadeStep
                setCharacterOutlineColor(character, state)
            end
        end
    end
end

local function ageObjectEchoes(activeObjects, elapsedSeconds)
    local fadeStep = elapsedSeconds / FADE_OUT_SECONDS

    for object, state in pairs(ownedObjectHighlights) do
        if not activeObjects[object] then
            if not stillOwnsObjectHighlight(object) then
                ownedObjectHighlights[object] = nil

            elseif state.grace > 0.0 then
                state.grace = math.max(0.0, state.grace - elapsedSeconds)

            elseif state.echoMemory > 0.0 then
                state.echoMemory = math.max(0.0, state.echoMemory - elapsedSeconds)

            elseif state.strength <= fadeStep then
                object:setHighlighted(0, false, false)
                ownedObjectHighlights[object] = nil

            else
                state.strength = state.strength - fadeStep
                updateObjectHighlightColor(object, state)
            end
        end
    end
end

function BloodSenseHighlights.update(results, elapsedSeconds)
    local activeCharacters, activeObjects

    if results then
        activeCharacters = refreshCharacterOutlines(results.contacts, elapsedSeconds)
        activeObjects = refreshObjectEchoes(results.objects, elapsedSeconds)
    else
        activeCharacters = {}
        activeObjects = {}
    end
    
    ageCharacterOutlines(activeCharacters, elapsedSeconds)
    ageObjectEchoes(activeObjects, elapsedSeconds)
end

function BloodSenseHighlights.clear()
    for character in pairs(outlinedCharacters) do
        character:setOutlineHighlight(0, false)
    end
    outlinedCharacters = {}

    for object in pairs(ownedObjectHighlights) do
        if stillOwnsObjectHighlight(object) then
            object:setHighlighted(0, false, false)
        end
    end
    ownedObjectHighlights = {}
end

return BloodSenseHighlights