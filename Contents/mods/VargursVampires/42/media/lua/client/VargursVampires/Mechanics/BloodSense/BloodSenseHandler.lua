local Config = require("VargursVampires/Infrastructure/Config")
local State = require("VargursVampires/PlayerState/State")
local BloodSense = require("VargursVampires/Mechanics/BloodSense/BloodSense")
local BloodSenseHighlights = require("VargursVampires/Mechanics/BloodSense/BloodSenseHighlights")

local SCAN_INTERVAL_SECONDS = BloodSense.scanIntervalSeconds
local scanResults
local secondsSinceScan = SCAN_INTERVAL_SECONDS
local lastPlayerSquare

local function getElapsedSeconds()
    local elapsedSeconds = 0.0
    local gameTime = getGameTime()
    if gameTime and type(gameTime.getRealworldSecondsSinceLastUpdate) == "function" then
        elapsedSeconds = gameTime:getRealworldSecondsSinceLastUpdate()
    end
    return math.max(0.0, math.min(0.25, elapsedSeconds))
end

local function canUseBloodSense(player)
    local config = Config.get()
    return config.enabled and not config.uninstall and config.darkvisionEnabled
        and player ~= nil and not player:isDead() and State.isVampire(player)
end

local function onTick()
    local elapsedSeconds = getElapsedSeconds()
    secondsSinceScan = secondsSinceScan + elapsedSeconds

    local player = getSpecificPlayer(0)
    if not canUseBloodSense(player) then
        scanResults = nil
        lastPlayerSquare = nil
        BloodSenseHighlights.clear()
        return
    end

    local playerSquare = player:getCurrentSquare()
    local playerMovedSquare = playerSquare ~= nil and playerSquare ~= lastPlayerSquare
    lastPlayerSquare = playerSquare

    if playerMovedSquare or secondsSinceScan >= SCAN_INTERVAL_SECONDS then
        secondsSinceScan = secondsSinceScan % SCAN_INTERVAL_SECONDS
        scanResults = BloodSense.scan(player, 0)
    end

    BloodSenseHighlights.update(scanResults, elapsedSeconds)
end

local function clearScan()
    scanResults = nil
    secondsSinceScan = SCAN_INTERVAL_SECONDS
    lastPlayerSquare = nil

    BloodSenseHighlights.clear()
end

Events.OnTick.Add(onTick)
Events.OnMainMenuEnter.Add(clearScan)
Events.OnDisconnect.Add(clearScan)