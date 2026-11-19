local Config = require("VargursVampires/Infrastructure/Config")
local BloodSenseObjectEchoes = require("VargursVampires/Mechanics/BloodSense/BloodSenseObjectEchoes")

local BloodSense = {}

local SCAN_INTERVAL_SECONDS = 1.0
BloodSense.scanIntervalSeconds = SCAN_INTERVAL_SECONDS

local function getSquareDarkness(square, playerIndex, threshold)
    local lightLevel = square:getLightLevel(playerIndex)
    if threshold > 0 and lightLevel < threshold then
        return math.min(1.0, (threshold - lightLevel) / threshold)
    end

    return nil
end

local function getContactKind(object, player)
    if instanceof(object, "IsoZombie") then
        return "zombie"
    end
    if instanceof(object, "IsoPlayer") and object ~= player then
        return "player"
    end
    return nil
end

local function appendSquareContacts(contacts, seenObjects, square, player)
    local movingObjects = square:getMovingObjects()
    for index = 0, movingObjects:size() - 1 do
        local object = movingObjects:get(index)
        if not seenObjects[object] then
            seenObjects[object] = true

            local kind = getContactKind(object, player)
            if kind and not object:isDead() then
                table.insert(contacts, { kind = kind, object = object })
            end
        end
    end
end

local function collectScanTargets(cell, player, originX, originY, originZ, playerIndex, config)
    local contacts = {}
    local seenObjects = {}
    local visibleDarkSquares = {}
    local range = config.darkvisionRange
    local scanObjects = config.darkvisionMaxObjectsLit > 0
        and (config.darkvisionObjectBrightness > 0 or config.darkvisionWallBrightness > 0)

    for x = originX - range, originX + range do
        local xSteps = math.abs(x - originX)
        local remainingYRange = range - xSteps

        for y = originY - remainingYRange, originY + remainingYRange do
            local square = cell:getGridSquare(x, y, originZ)
            local darkness = square and getSquareDarkness(square, playerIndex, config.darkvisionDarknessThreshold)

            if darkness then
                appendSquareContacts(contacts, seenObjects, square, player)
                if scanObjects and not LosUtil.lineClearCollide(x, y, originZ, originX, originY, originZ, false) then
                    local tileDistance = xSteps + math.abs(y - originY)
                    table.insert(visibleDarkSquares, {
                        square = square,
                        darkness = darkness,
                        tileDistance = tileDistance,
                    })
                end
            end
        end
    end

    table.sort(visibleDarkSquares, function(left, right)
        return left.tileDistance < right.tileDistance
    end)

    return contacts, visibleDarkSquares
end

function BloodSense.scan(player, playerIndex)
    if not player or player:isDead() then
        return nil
    end

    local originSquare = player:getCurrentSquare()
    if not originSquare then
        return nil
    end

    local cell = player:getCell()
    playerIndex = playerIndex or 0
    local originX = originSquare:getX()
    local originY = originSquare:getY()
    local originZ = originSquare:getZ()
    local config = Config.get()
    local contacts, visibleDarkSquares = collectScanTargets(cell, player, originX, originY, originZ, playerIndex, config)

    return {
        contacts = contacts,
        objects = BloodSenseObjectEchoes.collect(visibleDarkSquares, config),
    }
end

return BloodSense