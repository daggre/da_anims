-- Entity registry (issue 05).
--
-- Props OUTLIVE scenarios — light a cigarette, then play the banjo with it still in your mouth.
-- So the ENGINE owns entities, not the run. (da_xanims reached for this with an `animInfo.permanent`
-- escape that nothing systematically managed.)
--
-- Shared lifetime, separate animation: a prop animates with PlayEntityAnim and tears down by
-- detach-and-drop; an actor (a ped) animates with TaskPlayAnim and tears down with ClearPedTasks.
-- They share the lifecycle core (named handles, scope, the transition diff, guaranteed cleanup) and
-- nothing else — conflating them forces a union type that's wrong for both.
--
-- Scopes are two, not three: `scenario` (default, released by the transition diff) and `persistent`
-- (survives scenario changes, lives until explicitly discarded). A prop that lives for one state is
-- just a scenario-scoped prop with an attach row and a discard row on the same timeline.
local Core = AnimsCore

local props  = {}   -- name -> { name, entity, propset, scope, runId, attachedTo, bone }
local actors = {}   -- name -> { name, entity, model, scope, runId }

local Entity = {}
Core.entity = Entity

-- ===================== propsets =====================

-- Configs name a propset ("Banjo") or a variant path ("Banjo.SitHoldFemale") rather than repeating
-- hash/bone/offset at every attach site. Sex variants are DATA — no IsPedMale in a config.
local function resolvePropset(ref, ped)
    local set = ref
    if type(ref) == "string" then
        set = Propset
        for part in ref:gmatch("[^%.]+") do
            set = set and set[part]
        end
        if not set then
            log.error("anims: no propset named '" .. ref .. "'")
            return nil
        end
    end
    if type(set) ~= "table" then return nil end

    -- `female`/`Female` is an override layered over the base entry, not a replacement, so a
    -- variant only has to state what differs.
    local fem = set.female or set.Female
    if fem and ped and IsPedMale(ped) ~= 1 then
        local merged = {}
        for k, v in pairs(set) do merged[k] = v end
        for k, v in pairs(fem) do merged[k] = v end
        return merged
    end
    return set
end

Entity.resolvePropset = resolvePropset

-- ===================== props =====================

-- Create on first attach; re-attach with a different propset MOVES IN PLACE. Adoption, not
-- duplication: a scenario declaring a prop already registered under that name adopts it, so
-- entering `smoke_holding` with a cig already in your mouth doesn't spawn a second cigarette.
Entity.attachProp = function(name, propsetRef, target, opts)
    opts = opts or {}
    local ped = target or PlayerPedId()
    local set = resolvePropset(propsetRef, ped)
    if not set or not set.objectHash then
        log.error("anims: prop '" .. tostring(name) .. "' has no usable propset")
        return nil
    end

    local p = props[name]

    -- A prop that is mid-throw is NOT the prop you're about to hold. Light a second cigarette while
    -- the first is still tumbling and the name is the same — but re-attaching would yank the airborne
    -- entity back into your hand. Orphan it (the settle thread below still deletes it) and start clean.
    if p and p.releasing then
        props[name] = nil
        p = nil
    end

    if not p then
        local entity = da_obj.createObj(set.objectHash, GetEntityCoords(ped),
                                        { frozen = false, fadeIn = set.fadeIn })
        if not entity or entity == 0 then
            log.error("anims: failed to create prop '" .. name .. "'")
            return nil
        end
        p = { name = name, entity = entity, scope = opts.scope or "scenario", runId = opts.runId }
        props[name] = p
    elseif set.objectHash ~= (p.propset and p.propset.objectHash) then
        -- A different model under the same name is a different prop, not a move. Its expression
        -- goes with it: a fresh bowl is a full bowl.
        da_obj.delete(p.entity)
        p.entity = da_obj.createObj(set.objectHash, GetEntityCoords(ped),
                                    { frozen = false, fadeIn = set.fadeIn })
        p.expr = nil
    end

    local bone = set.bone and GetEntityBoneIndexByName(ped, set.bone) or -1
    da_obj.attach(p.entity, ped, bone,
        set.position or vec3(0.0, 0.0, 0.0),
        set.rotation or vec3(0.0, 0.0, 0.0),
        { frozen = false })

    p.propset    = set
    p.attachedTo = ped
    p.bone       = set.bone
    if opts.scope then p.scope = opts.scope end
    if opts.runId then p.runId = opts.runId end

    log.spam("anims: attached prop", name, "to bone", set.bone)
    return p.entity
end

-- Spawn a prop IN THE WORLD, unattached — the log lying on the ground before you reach for it.
-- Placed by polar offset from the player (`angle`/`dist`/`z`), which is how you put an object at
-- arm's length regardless of which way they're facing, and frozen by default so it doesn't roll
-- away while the anim reaches for it. A later `attach` row picks it up.
--
-- Without this a config could only ever conjure a prop straight into a hand.
Entity.spawnProp = function(name, propsetRef, spec, opts)
    opts = opts or {}
    spec = spec or {}
    local ped = PlayerPedId()
    local set = resolvePropset(propsetRef, ped)
    if not set or not set.objectHash then
        log.error("anims: prop '" .. tostring(name) .. "' has no usable propset")
        return nil
    end

    Entity.discardProp(name)   -- a re-spawn under the same name replaces, never leaks

    local at = da_util.GetOffsetFromEntity(ped, spec.angle or 0.0, spec.dist or 1.0, spec.z or 0.0,
                                        spec.rotation)
    local entity = da_obj.createObj(set.objectHash, at.coords,
                                    { frozen = spec.frozen ~= false, fadeIn = set.fadeIn })
    if not entity or entity == 0 then
        log.error("anims: failed to spawn prop '" .. name .. "'")
        return nil
    end
    SetEntityRotation(entity, at.rotation.x, at.rotation.y, at.rotation.z, 2, true)

    props[name] = {
        name = name, entity = entity, propset = set,
        scope = opts.scope or "scenario", runId = opts.runId,
    }
    return entity
end

-- Detach, and optionally THROW. A straight drop is `{ velocity = 0.8 }` (the banjo leaving your
-- hands); a throw adds a heading — `{ distance = 1.8, angle = 15 }` puts the log IN the fire rather
-- than at your feet. `settle` waits for it to come to rest, and `discard` then deletes it, which is
-- the whole "toss it away and it's gone" gesture in one row:
--
--   { prop = "log", at = 2400, detach = { distance = 1.8, angle = 15, settle = 3500, discard = true } }
--
-- da_xanims had exactly this (`Prop.Detach(prop, { forceWait = 3500, distance = 1.8, angle = 15 })`)
-- but only inside a hook body, on its own thread, racing the queue.
Entity.detachProp = function(name, opts)
    local p = props[name]
    if not p or not p.entity then return end
    opts = opts or {}

    local entity = p.entity
    local ped    = PlayerPedId()

    da_obj.detach(entity)
    da_obj.set(entity, { frozen = false, collision = true })
    p.attachedTo = nil

    -- The throw inherits the player's own motion, so tossing a log while walking doesn't drop it
    -- behind you.
    local pv = GetEntityVelocity(ped)
    local x, y = 0.0, 0.0
    if opts.distance then
        x, y = da_util.TranslateCartesian(opts.distance, GetEntityHeading(ped) - (opts.angle or 0.0))
    end
    SetEntityVelocity(entity, x + pv.x, y + pv.y, (opts.velocity or 0.0) + pv.z)

    if not (opts.settle or opts.discard) then return end

    -- Hand ownership to the settle thread. The prop has left the hand, so the RUN must stop owning
    -- it: `releaseRun` fires the moment the exit's `await` elapses, and it would delete a cigarette
    -- that is still arcing through the air — which makes `settle` a lie for every throw on the way
    -- out (upstream's Prop:detach let it land and lie there for its forceWait first). Marked, not
    -- removed, so resource-stop cleanup still finds it and nothing is orphaned in the world.
    if opts.discard then p.releasing = true end

    -- Wait for it to stop moving, then (optionally) delete it. On its own thread: the timeline must
    -- not block for three seconds while a stick rolls to a halt.
    Citizen.CreateThread(function()
        local hold = type(opts.settle) == "number" and opts.settle or 0
        if hold > 0 then Citizen.Wait(hold) end

        local cutoff = GetGameTimer() + 30000
        while DoesEntityExist(entity)
            and #GetEntityVelocity(entity) > 0.005
            and GetGameTimer() < cutoff do
            Citizen.Wait(50)
        end

        -- Only if this name still refers to the SAME entity: a re-attach may have replaced it while
        -- we were waiting, and deleting the new one would be the old AnimInfo race in a new costume.
        if opts.discard and props[name] and props[name].entity == entity then
            Entity.discardProp(name)
        elseif opts.discard and DoesEntityExist(entity) then
            da_obj.delete(entity)
        end
    end)
end

-- Discard is explicit and is data (`{ prop = "cigarette", at = 2000, discard = true }`) or
-- da_anims.releaseProp(name). Nothing is discarded implicitly except by the transition diff.
Entity.discardProp = function(name)
    local p = props[name]
    if not p then return end
    if p.entity and DoesEntityExist(p.entity) then da_obj.delete(p.entity) end
    props[name] = nil
    log.spam("anims: discarded prop", name)
end

-- A releasing prop is one you have already thrown away. It is still an entity (it's mid-flight), but
-- you are not holding it — so `hasProp.cigarette` must go false the instant you flick it, not when
-- it finally comes to rest.
Entity.hasProp    = function(name) return props[name] ~= nil and not props[name].releasing end
Entity.getProp    = function(name) return props[name] end
Entity.propNames  = function()
    local out = {}
    for name, p in pairs(props) do
        if not p.releasing then out[#out + 1] = name end
    end
    return out
end
Entity.propList   = function() return props end

-- ===================== expressions =====================
--
-- A prop model can carry a DOF ("degree of freedom") the game morphs on a 0..1 scale: the apple that
-- visibly gets eaten down to the core, the stew bowl that empties as you spoon it out. `da_obj` has
-- exposed this the whole time; nothing in da_anims ever reached for it, so eating had to stay in
-- da_xanims' hooks.
--
-- The value lives on the PROP, not the run, because that's whose state it is — a half-eaten apple is
-- half-eaten no matter which state of which scenario you're in. That's what makes the accumulating
-- form work: a bite is `expression = { add = 0.2 }`, and the timeline doesn't have to know or say how
-- many bites came before it.
--
--   expression = 0.7              set it there
--   expression = { add = -0.15 }  move it, clamped to [min or 0, max or 1]
Entity.expressProp = function(name, spec)
    local p = props[name]
    if not p or not p.entity or not DoesEntityExist(p.entity) then return nil end

    local expr = p.propset and p.propset.expression
    if not expr or not expr.DOF_Name then
        log.warn("anims: prop '" .. tostring(name) .. "' has no `expression` in its propset — the " ..
                 "model has no DOF to morph, so this row does nothing")
        return nil
    end

    local v
    if type(spec) == "table" then
        v = (p.expr or 0.0) + (spec.add or 0.0)
    else
        v = tonumber(spec) or 0.0
    end

    local lo = (type(spec) == "table" and spec.min) or 0.0
    local hi = (type(spec) == "table" and spec.max) or 1.0
    if v < lo then v = lo end
    if v > hi then v = hi end

    p.expr = v
    da_obj.expression(p.entity, expr.DOF_Name, v, expr.type or 0)
    log.spam("anims: prop", name, "expression ->", v)
    return v
end

-- How far along a prop's expression is. `0` for a prop that has none, so a caller asking "is the
-- apple finished" gets a number rather than a nil to guard.
Entity.propExpression = function(name)
    local p = props[name]
    return (p and p.expr) or 0.0
end

-- Play an anim ON a prop (a banjo strumming in your hands). Objects use PlayEntityAnim, not
-- TaskPlayAnim — different native, different arg list. That's why props and actors are two kinds.
Entity.animProp = function(name, dict, anim, opts)
    local p = props[name]
    if not p or not p.entity then return end
    opts = opts or {}
    da_anim.object(p.entity, dict, anim, nil, opts.loop, opts.stayInAnim, nil, opts.delta, opts.bitset)
end

-- ===================== actors =====================

-- Named non-player entities a timeline row can target (`actor = "bull"`). Still one run, one queue,
-- one guard, one menu — all player-driven. Rows just get a target; this is NOT entity-keyed runs.
Entity.spawnActor = function(name, spec, opts)
    opts = opts or {}
    local a = actors[name]
    if a and a.entity and DoesEntityExist(a.entity) then return a.entity end   -- adopt

    local ped = PlayerPedId()
    local pos = spec.at or da_util.GetOffsetFromEntity(ped, 0.0, spec.dist or 2.0, 0.0)
    local entity = da_obj.createPed(spec.model, pos, { frozen = spec.frozen })
    if not entity or entity == 0 then
        log.error("anims: failed to spawn actor '" .. name .. "'")
        return nil
    end
    SetBlockingOfNonTemporaryEvents(entity, true)   -- or ambient AI overrides the timeline's anims
    actors[name] = { name = name, entity = entity, model = spec.model,
                     scope = opts.scope or "scenario", runId = opts.runId }
    return entity
end

Entity.getActor  = function(name)
    local a = actors[name]
    return a and a.entity or nil
end
Entity.actorList = function() return actors end

Entity.discardActor = function(name)
    local a = actors[name]
    if not a then return end
    if a.entity and DoesEntityExist(a.entity) then
        ClearPedTasks(a.entity)
        da_obj.delete(a.entity)
    end
    actors[name] = nil
end

-- Resolve a row's `actor` field to an entity. Default target is the player.
Entity.target = function(actorName, ped)
    if not actorName then return ped or PlayerPedId() end
    local e = Entity.getActor(actorName)
    if not e then log.warn("anims: row targets unknown actor '" .. tostring(actorName) .. "'") end
    return e
end

-- ===================== cleanup =====================

-- Release everything a run owned. Persistent props are invisible to this (and to the transition
-- diff) — that's the whole point of the scope.
Entity.releaseRun = function(runId)
    for name, p in pairs(props) do
        -- `releasing` props are already on their way out under their own settle thread — deleting
        -- them here is what cut every thrown cigarette out of the air a second after the flick.
        if p.scope ~= "persistent" and p.runId == runId and not p.releasing then
            Entity.discardProp(name)
        end
    end
    for name, a in pairs(actors) do
        if a.scope ~= "persistent" and a.runId == runId then Entity.discardActor(name) end
    end
end

-- The transition diff (issue 04) lives here because it's an entity-lifetime question. Compare the
-- old and new scenarios' DECLARED prop names: in both -> keep attached, untouched (the banjo);
-- old only -> detach + delete; new only -> the timeline's attach row creates it. No group concept,
-- no new field — it falls out of declarations the author already writes.
Entity.diffProps = function(oldDecl, newDecl)
    for name, p in pairs(props) do
        if p.scope ~= "persistent" and oldDecl[name] and not newDecl[name] and not p.releasing then
            Entity.detachProp(name)
            Entity.discardProp(name)
        end
    end
end

-- Three cleanup hooks, because a persistent prop has no owner and something must kill it.

-- Death: DROP (physics), matching what the guard already does when it breaks an idle.
Citizen.CreateThread(function()
    local wasDead = false
    while true do
        Citizen.Wait(500)
        local dead = IsEntityDead(PlayerPedId())
        if dead and not wasDead then
            for name in pairs(props) do Entity.detachProp(name, { velocity = 0.5 }) end
            for name in pairs(props) do Entity.discardProp(name) end
            for name in pairs(actors) do Entity.discardActor(name) end
        end
        wasDead = dead
    end
end)

-- Resource stop: DELETE. A failed drop would orphan entities in the world.
AddEventHandler("onResourceStop", function(res)
    if res ~= GetCurrentResourceName() then return end
    for name in pairs(props) do Entity.discardProp(name) end
    for name in pairs(actors) do Entity.discardActor(name) end
end)

-- `/anims props clear` is the third (see debug_cl_ctl.lua).
Entity.clearAll = function()
    for name in pairs(props) do Entity.discardProp(name) end
    for name in pairs(actors) do Entity.discardActor(name) end
end
