local ALifeBite = { prefix = "alife:" }
local HOLD_KEY = "ProjectALifeInjuryHoldUntilMs"

function ALifeBite.targetId(target)
    if not ProjectALife or not target or not instanceof(target, "IsoZombie") then return end
    local data = target:getModData()
    local uid = data.ProjectALifeUID
    if (data.ProjectALifeOwned == true or data.ProjectALifeActor == true)
        and type(uid) == "string" and uid ~= "" then
        return ALifeBite.prefix .. uid
    end
end

function ALifeBite.resolve(targetId)
    local speech = ProjectALife and ProjectALife.Speech
    if not speech or not speech.findShell then return end
    local target = speech.findShell(targetId:sub(#ALifeBite.prefix + 1))
    if ALifeBite.targetId(target) == targetId then return target end
end

function ALifeBite.hold(bite, now)
    local target = bite.target
    local life = ProjectALife
    local sim, health, movement, combat = life.ShellSimulation, life.Health, life.Movement, life.Combat
    if not (sim and sim.trueHealth and sim.setHealth and sim.maximumFor and health and health.onDamage
        and movement and movement.stop and combat and combat.finishKill and life.Interop and life.Interop.hit) then return end
    local data = target:getModData()
    if (tonumber(data[HOLD_KEY]) or 0) > now or data.ProjectALifeInjured
        or sim.trueHealth(target) <= 0 then return end
    movement.stop(target)
    data[HOLD_KEY] = bite.holdUntil
    bite.holdData = data
    return true
end

function ALifeBite.holds(bite)
    return bite.holdData[HOLD_KEY] == bite.holdUntil
end

function ALifeBite.release(bite)
    if ALifeBite.holds(bite) then bite.holdData[HOLD_KEY] = nil end
end

local function healthScale(data, sim)
    return tonumber(data.ProjectALifeHealthScale) or (sim.healthScale and tonumber(sim.healthScale())) or 1
end

local function adjustedDamage(life, target, amount)
    local combat = life.Combat
    local reduction = combat.reductionOf and combat.reductionOf(target) or 0
    local tuned = life.NpcHealth
    local multiplier = tuned and tuned.takenBy and tonumber(tuned.takenBy(false)) or 1
    return amount * (1 - math.max(0, math.min(90, reduction)) / 100) * math.max(0, multiplier)
end

local function reportDrain(life, player, target, data, remaining, taken, now)
    data.ProjectALifeLastHitAtMs = now
    data.ProjectALifeLastHealth = remaining
    local dead = remaining <= 0
    if not dead then
        local maximum = life.ShellSimulation.maximumFor(target)
        life.Health.onDamage(player, target, "body", remaining, maximum, now, nil, nil, nil, taken)
    end
    life.Interop.hit(target, player, taken)
    if dead then
        local dying = life.DeathAnim
        if not dying or not dying.take or not dying.take(target, player, "melee", { part = "body" }) then
            life.Combat.finishKill(target, player)
        end
    end
    return dead
end

function ALifeBite.drain(player, bite, amount, now)
    local target = bite.target
    local life = ProjectALife
    local sim, health = life.ShellSimulation, life.Health
    if (health.invulnerable and health.invulnerable(target))
        or (health.sparedFrom and health.sparedFrom(target, player)) then return 0, false end

    local before = sim.trueHealth(target)
    if before <= 0 then return 0, true end
    local data = target:getModData()
    local scale = healthScale(data, sim)
    if scale <= 0 then return 0, false end

    local damage = adjustedDamage(life, target, amount)
    if damage <= 0 or sim.setHealth(target, math.max(0, before - damage * scale)) == false then return 0, false end
    local remaining = math.max(0, sim.trueHealth(target))
    local taken = before - remaining
    if taken <= 0 then return 0, false end

    local dead = reportDrain(life, player, target, data, remaining, taken, now)
    return taken / scale, dead
end

return ALifeBite