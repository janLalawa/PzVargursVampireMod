local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local FallBrake = require("VargursVampires/Mechanics/Fall/FallBrake")

local FallHandler = {}
local decidedFalls = setmetatable({}, { __mode = "k" })
local FLOOR_TOLERANCE = 0.01

local function hasConfirmedFloor(player, remaining)
    local floorHeight = player:getZ() - remaining
    local floorZ = math.floor(floorHeight + 0.5)
    if math.abs(floorHeight - floorZ) > FLOOR_TOLERANCE then return false end

    local cell = player:getCell()
    local square = cell and cell:getGridSquare(math.floor(player:getX()), math.floor(player:getY()), floorZ)
    return square and square:TreatAsSolidFloor() and not square:HasStairs() and not square:hasSlopedSurface()
end

function FallHandler.updatePlayer(player)
    if not player or isServer() then return end

    local config = Config.get()
    if not config.enabled or not config.fallDamageReductionEnabled or not State.isVampire(player) then
        decidedFalls[player] = nil
        return
    end

    local speed = player:getLastFallSpeed()
    if speed <= 0 or player:isDead() then
        decidedFalls[player] = nil
        return
    end
    if decidedFalls[player] then return end

    local remaining = player:getHeightAboveFloor()
    if remaining <= 0 or not hasConfirmedFloor(player, remaining) then return end

    local newSpeed, tooTall = FallBrake.evaluate(speed, remaining)
    if tooTall then
        decidedFalls[player] = true
    elseif newSpeed and player:shouldBeFalling() then
        player:setLastFallSpeed(newSpeed)
        decidedFalls[player] = true
    end
end

return FallHandler