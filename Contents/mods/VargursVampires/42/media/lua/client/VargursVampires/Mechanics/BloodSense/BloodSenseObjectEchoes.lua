local BloodSenseObjectEchoes = {}

local MAX_OBJECT_ECHOES = 150

function BloodSenseObjectEchoes.getBrightness(object, config)
    if type(object.isWall) == "function" and object:isWall() then
        return config.darkvisionWallBrightness
    end
    return config.darkvisionObjectBrightness
end

local function getEligibleEchoDarkness(object, darknessBySquare, config)
    if instanceof(object, "IsoWorldInventoryObject") or instanceof(object, "IsoTree") then
        return nil
    end

    local darkness = darknessBySquare[object:getSquare()]
    if not darkness or darkness <= 0.0 or not object:getSprite() or object:isFloor() then
        return nil
    end

    if (config.darkvisionObjectBrightness == 0 or config.darkvisionWallBrightness == 0)
        and BloodSenseObjectEchoes.getBrightness(object, config) == 0 then
        return nil
    end

    return darkness
end

local function countSpriteGridParts(spriteGrid)
    local count = 0
    for z = 0, spriteGrid:getLevels() - 1 do
        for y = 0, spriteGrid:getHeight() - 1 do
            for x = 0, spriteGrid:getWidth() - 1 do
                if spriteGrid:getSprite(x, y, z) then
                    count = count + 1
                end
            end
        end
    end
    return count
end

local function collectCompleteSpriteGroup(object, darknessBySquare, objectDarkness, config)
    local spriteGrid = object:getSpriteGrid()
    if not spriteGrid then
        return { object }, objectDarkness
    end

    local group = object:getSpriteGridObjectsIncludingSelf(ArrayList.new())
    if group:size() ~= countSpriteGridParts(spriteGrid) then
        return nil
    end

    local parts = {}
    local groupDarkness = 0.0
    for index = 0, group:size() - 1 do
        local part = group:get(index)
        local partDarkness = getEligibleEchoDarkness(part, darknessBySquare, config)
        if not partDarkness then
            return nil
        end
        groupDarkness = math.max(groupDarkness, partDarkness)
        table.insert(parts, part)
    end
    return parts, groupDarkness
end

local function appendObjectEchoes(object, darknessBySquare, echoes, seenObjects, config)
    if seenObjects[object] then
        return
    end

    local darkness = getEligibleEchoDarkness(object, darknessBySquare, config)
    if not darkness then
        return
    end

    local group, groupDarkness = collectCompleteSpriteGroup(object, darknessBySquare, darkness, config)
    if not group or #echoes + #group > MAX_OBJECT_ECHOES then
        return
    end

    for _, part in ipairs(group) do
        seenObjects[part] = true
        table.insert(echoes, { object = part, darkness = groupDarkness })
    end
end

function BloodSenseObjectEchoes.collect(visibleDarkSquares, config)
    local darknessBySquare = {}
    for _, entry in ipairs(visibleDarkSquares) do
        darknessBySquare[entry.square] = entry.darkness
    end

    local echoes = {}
    local seenObjects = {}
    for _, entry in ipairs(visibleDarkSquares) do
        if #echoes >= MAX_OBJECT_ECHOES then
            break
        end

        local squareObjects = entry.square:getObjects()
        for index = 0, squareObjects:size() - 1 do
            appendObjectEchoes(squareObjects:get(index), darknessBySquare, echoes, seenObjects, config)
        end
    end
    return echoes
end

return BloodSenseObjectEchoes