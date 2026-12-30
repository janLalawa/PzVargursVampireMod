local BtfBite = {}

function BtfBite.targetId(target)
    local npc = BTF and BTF.Npc
    if npc and npc.getNpcId then return npc.getNpcId(target) end
end

function BtfBite.displayName(target)
    local npc = BTF and BTF.Npc
    if npc and npc.displayName then return npc.displayName(target) end
end

function BtfBite.resolve(targetId)
    local npc = BTF and BTF.Npc
    local registry = npc and npc.Registry
    if registry and registry.validate then return registry.validate(targetId) end
end

function BtfBite.hold(bite, now)
    local npc = BTF.Npc
    local health = BTF.Combat and BTF.Combat.Health
    if not (npc.Move and npc.Move.stop and health and health.init and health.damage) then return false end
    local record = npc.Registry.get(bite.targetId)
    if not record or record.dead or record.drag or record.custody
        or (record.poseHoldUntil and record.poseHoldUntil > now) then return false end

    npc.Move.stop(bite.target)
    record.poseHoldUntil = bite.holdUntil
    bite.record, bite.health = record, health
    return true
end

function BtfBite.holds(bite)
    return bite.record.poseHoldUntil == bite.holdUntil
end

function BtfBite.release(bite)
    if BtfBite.holds(bite) then bite.record.poseHoldUntil = nil end
end

function BtfBite.drain(player, bite, amount)
    local record, health = bite.record, bite.health
    health.init(record)
    local before = record.hp
    local dead = health.damage(bite.target, record, amount, "melee", player, BodyPartType.ForeArm_L)
    local taken = math.max(0, before - math.max(0, record.hp))
    if taken > 0 and (dead or not bite.attackNoted) then
        bite.attackNoted = true
        local events = BTF and BTF.Events
        if events and events.Trigger and not (health.forgiven and health.forgiven(record, player, dead)) then
            events.Trigger("npcAttackedByPlayer", bite.targetId, player, dead, "melee")
        end
    end
    return taken, dead or record.hp <= 0
end

return BtfBite