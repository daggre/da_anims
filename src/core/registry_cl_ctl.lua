-- Scenario registry (issue 01): turns a config table into a normalized runtime scenario.
--
-- Validate LOUDLY, at registration, and REFUSE to register on error. da_xanims did its fixup in a
-- deferred Citizen.CreateThread, which is why a config typo surfaced as a nil-index crash seconds
-- after boot, a long way from the line that caused it.
local Core = AnimsCore

local ROLES = { enter = true, idle = true, fidget = true, transition = true, exit = true }

-- Fields `defaults` can supply and any row may override.
local ROW_DEFAULTS = { "flag", "ikFlags", "taskFilter", "blendIn", "blendOut", "rate" }

-- Where the validator's messages go. Normally nowhere but the console — that's every registration
-- at boot. The anim editor re-registers a config through this same validator on every edit and has
-- to SHOW what it said, and the console is not reachable from the UI, so a caller can ask for the
-- messages by setting a sink (Core.registerCollecting, below).
local sink = nil

local function fail(msg)
    if sink then sink[#sink + 1] = msg end
    log.error(msg)
end

local function err(scenarioId, fmt, ...)
    fail(("anims: scenario '%s': " .. fmt):format(scenarioId, ...))
end

-- `dict = "@suffix"` is a suffix of the scenario's dict; anything else is absolute. This kills the
-- most-repeated line in every config and gives a builder one short string to present.
--
-- The `@` is KEPT — it's the separator RDR3 dict names already use, so
-- "amb_misc@world_human_sit_guitar@male_a" + "@base" is the real dict. Stripping it silently built
-- "...male_abase", which loads nothing and looks exactly like an evicted layer at play time.
local function resolveDict(scenario, dict)
    if type(dict) ~= "string" then return dict end
    if dict:sub(1, 1) ~= "@" then return dict end
    if not scenario.dict then return nil end   -- caller reports; we don't know the state here
    return scenario.dict .. dict
end

-- `when` keys must be keywords the condition batch can actually answer, or the scenario silently
-- never appears and nobody can tell why.
local function validateWhen(id, where, when, ok)
    if when == nil then return ok end
    if type(when) ~= "table" then
        err(id, "%s: `when` must be a table", where)
        return false
    end
    for name in pairs(when) do
        if not Core.condition.known(name) then
            err(id, "%s: unknown condition '%s' in `when`", where, name)
            ok = false
        end
    end
    return ok
end

da_anims_scenario = function(id, cfg)
    if type(id) ~= "string" or type(cfg) ~= "table" then
        fail("anims: scenario(id, cfg) needs a string id and a table config")
        return false
    end
    if Core.registry[id] then
        fail("anims: scenario '" .. id .. "' is already registered")
        return false
    end

    local ok = true
    local s = {
        id       = id,
        name     = cfg.name or id,
        -- The config AS WRITTEN, kept alongside what we make of it. Normalization is lossy in
        -- exactly the ways an author cares about: `"@base"` becomes an absolute dict, `defaults`
        -- are flattened onto every row, and `when` comes back with the whole default-deny list laid
        -- over it. Serializing the normalized scenario would therefore emit a config nobody wrote.
        -- The editor imports THIS.
        raw      = cfg,
        menu     = cfg.menu,
        when     = cfg.when,
        dict     = cfg.dict,
        defaults = cfg.defaults or {},
        props    = cfg.props or {},
        actors   = cfg.actors or {},
        effects  = cfg.effects,
        states   = {},
    }

    ok = validateWhen(id, "scenario", cfg.when, ok)

    -- `requires = "da_ranching"` compiles to a condition. Everything ships together now, so
    -- plugin availability is a condition, not a file-presence question.
    if cfg.requires then
        s.when = s.when or {}
        local key = "requires_" .. cfg.requires
        if not Core.condition.known(key) then
            local res = cfg.requires
            Core.condition.add({ [key] = function() return GetResourceState(res) == "started" end })
        end
        s.when[key] = true
    end

    -- The gate the menu and `play` ask: the config's `when` laid over the default-deny list, so a
    -- scenario that never mentions `onMount` still doesn't fire in the saddle. `allow` opts out of
    -- a single key (`when = { onMount = allow }` — how every talk gesture is written).
    s.when = Core.condition.gate(s.when)

    if type(cfg.states) ~= "table" or next(cfg.states) == nil then
        err(id, "has no states")
        return false
    end

    local idleId, idleCount = nil, 0

    for stateId, raw in pairs(cfg.states) do
        if type(raw) ~= "table" then
            err(id, "state '%s' is not a table", stateId)
            ok = false
            goto continue
        end

        local st = {
            id       = stateId,
            scenario = id,
            role     = raw.role,
            role_ok  = true,
            await    = raw.await,
            loop     = raw.loop,
            next     = raw.next,
            -- The per-EDGE blend override (da_xanims' `nextBlendInSpeed`). See run_cl_ctl's
            -- Run.activate and the note in timeline_cl_ctl's playAnimRow.
            nextBlendIn = raw.nextBlendIn,
            to       = raw.to,
            guard    = raw.guard,
            menu     = raw.menu,
            when     = raw.when,
            onEnd    = raw.onEnd,
            onAbort  = raw.onAbort,
            effects  = raw.effects,
            anims    = {},
            propRows = {},
            events   = raw.events or {},
        }

        if not ROLES[st.role] then
            err(id, "state '%s' has role '%s' — must be one of enter/idle/fidget/transition/exit",
                stateId, tostring(st.role))
            ok = false
        end
        if st.role == "idle" then
            idleCount = idleCount + 1
            idleId = stateId
        end
        if st.role == "transition" and not st.to then
            err(id, "transition state '%s' names no `to` scenario", stateId)
            ok = false
        end

        -- `await` is a number, `false`, omitted (poll), or "auto" (measure the anim). Anything else
        -- is a typo that would silently fall through to the poll and look like a timing bug.
        local aw = st.await
        if aw ~= nil and aw ~= false and type(aw) ~= "number" then
            local isAuto = (aw == "auto")
                or (type(aw) == "table" and aw.auto ~= nil)
            if not isAuto then
                err(id, "state '%s': `await` must be a number, false, omitted, or \"auto\" — got %s",
                    stateId, type(aw) == "table" and "a table with no `auto` key" or tostring(aw))
                ok = false
            elseif #(raw.anims or {}) == 0 then
                err(id, "state '%s': `await = auto` measures the primary anim row's length, and " ..
                    "this state has no anim rows", stateId)
                ok = false
            end
        end

        -- A loop region needs a cycle to loop over, and the cycle is `await`. Without a number
        -- there is nothing to rewind at, and the state would simply run its rows once and hang.
        if st.loop then
            local from = type(st.loop) == "table" and (st.loop.from or 0) or 0
            if type(st.await) ~= "number" then
                err(id, "state '%s' declares `loop` but its `await` is %s — a loop region needs a " ..
                    "numeric cycle length", stateId, tostring(st.await))
                ok = false
            elseif from >= st.await then
                err(id, "state '%s': loop.from (%d) is not inside the cycle (await = %d)",
                    stateId, from, st.await)
                ok = false
            end
        end

        -- `nextBlendIn` is a blend SPEED spent on the next state's arrival rows, so it has to be the
        -- same kind of number a row's `blendIn` is. A string or a bool here would sail through to
        -- TaskPlayAnim, where a bad blendIn doesn't error — it just makes the handoff look wrong.
        local nbi = st.nextBlendIn
        if nbi ~= nil then
            local isBinding = type(nbi) == "table" and nbi.from ~= nil
            if not isBinding and (type(nbi) ~= "number" or nbi <= 0) then
                err(id, "state '%s': `nextBlendIn` must be a positive number (a blend speed, like a " ..
                    "row's `blendIn`) or a binding — got %s", stateId, tostring(nbi))
                ok = false
            end
        end

        ok = validateWhen(id, "state '" .. stateId .. "'", raw.when, ok)

        -- anims track
        for i, row in ipairs(raw.anims or {}) do
            local r = {
                at    = row.at or 0,
                actor = row.actor,
                anim  = row.anim,
                hold  = row.hold,
                when  = row.when,
                -- Take the ped's upper-body layer down before this row starts. Rows are rebuilt field
                -- by field here, so a field missing from this list is silently dropped — which is how
                -- prop rows lost `loop` once already.
                clearLayers = row.clearLayers,
            }
            for _, f in ipairs(ROW_DEFAULTS) do
                -- Written long-hand because the idiom (`row[f] ~= nil and row[f] or s.defaults[f]`)
                -- silently swallows a row that overrides a default with `false` — which is exactly
                -- how a row opts OUT of an inherited `taskFilter`.
                if row[f] ~= nil then r[f] = row[f] else r[f] = s.defaults[f] end
            end

            -- An omitted `dict` IS the scenario's dict — a scenario whose rows all live in one
            -- dict shouldn't have to say so on every row.
            local dict = row.dict ~= nil and resolveDict(s, row.dict) or s.dict
            if not dict then
                err(id, "state '%s' anim row %d: no `dict` on the row and none on the scenario",
                    stateId, i)
                ok = false
            end
            r.dict = dict

            if not r.anim then
                err(id, "state '%s' anim row %d has no `anim`", stateId, i)
                ok = false
            end
            if row.actor and not s.actors[row.actor] then
                err(id, "state '%s' anim row %d targets undeclared actor '%s'", stateId, i, row.actor)
                ok = false
            end
            ok = validateWhen(id, ("state '%s' anim row %d"):format(stateId, i), row.when, ok)

            st.anims[#st.anims + 1] = r
        end

        -- Per ADR-0013 a ped holds ONE full-body row and ONE upper-body row. A timeline scheduling
        -- two upper-body rows to be live at the same instant is expressing something the engine
        -- cannot do — one would silently vanish. Reject it here rather than ship a lie.
        ok = Core.validateLayers(id, st) and ok

        -- props track
        for i, row in ipairs(raw.props or {}) do
            if not row.prop then
                err(id, "state '%s' prop row %d has no `prop`", stateId, i)
                ok = false
            elseif not s.props[row.prop] then
                err(id, "state '%s' prop row %d names undeclared prop '%s'", stateId, i, row.prop)
                ok = false
            end
            -- `detach` and a row-level `discard` on the SAME row is not "throw it, then delete it" —
            -- it's a silent delete. The timeline takes the discard branch first (runPropRow), so the
            -- prop vanishes out of the hand and the throw never plays. Every tier-4 smoking exit was
            -- written this way. The spelling that works nests it: `detach = { velocity = -1.0,
            -- settle = 5000, discard = true }` — one row, thrown, left to land, then gone.
            if row.detach and row.discard then
                err(id, "state '%s' prop row %d ('%s') has `detach` AND a row-level `discard` — the " ..
                    "discard wins and the prop is DELETED where the config says thrown. Nest it: " ..
                    "detach = { ..., discard = true }", stateId, i, tostring(row.prop))
                ok = false
            end

            -- The new shape: an INLINE attach placement (`attach = { bone, position, rotation }`, a
            -- table with no `from`) draws its model from the DECLARATION. So the declaration must
            -- carry a `model`. A legacy propset-ref attach (a string, `true`, or a `from` binding)
            -- uses `decl.propset` and is not checked here.
            local decl = s.props[row.prop]
            if decl and type(row.attach) == "table" and row.attach.from == nil and not decl.model then
                err(id, "state '%s' prop row %d attaches '%s' with an inline placement, but its " ..
                    "declaration has no `model` (a prop id is bound to one model)",
                    stateId, i, tostring(row.prop))
                ok = false
            end

            ok = validateWhen(id, ("state '%s' prop row %d"):format(stateId, i), row.when, ok)
            st.propRows[#st.propRows + 1] = {
                at      = row.at or 0,
                prop    = row.prop,
                spawn   = row.spawn,
                attach  = row.attach,
                detach  = row.detach,
                discard = row.discard,
                -- A DOF morph on the prop's model: the apple being eaten, the bowl emptying.
                -- `0.7` sets it; `{ add = -0.15 }` moves it.
                expression = row.expression,
                anim    = row.anim,
                -- Fade the prop in when this row CREATES it (spawn, or the first attach). Ignored on
                -- a re-attach of an already-live prop — it's only spawned once.
                fadeIn  = row.fadeIn,
                dict    = row.dict and resolveDict(s, row.dict) or nil,
                -- The prop's OWN animation options. These were being dropped on the floor here —
                -- the row is rebuilt field by field, and `loop` was not one of the fields copied, so
                -- a looping prop anim (the apple that keeps turning in your hand through the idle)
                -- played exactly once and stopped.
                loop       = row.loop,
                stayInAnim = row.stayInAnim,
                when    = row.when,
            }
        end

        -- The events track. A `lookup` row is phase two of the two-phase target check: it resolves
        -- the world target at FIRE time (the condition only gated the menu, possibly seconds and
        -- metres ago). Validated here because every way of getting one wrong is silent at runtime —
        -- a bad type never matches, a bad `onFail` falls through to abort, and an `into` that
        -- collides with a ctx method breaks steering in a way that looks like an engine bug.
        local CTX_RESERVED = {
            run = true, args = true, data = true, scenario = true,
            valid = true, go = true, exit = true, abort = true, prop = true, actor = true,
        }
        local ONFAIL = { abort = true, exit = true, idle = true, skip = true }

        for i, row in ipairs(raw.events or {}) do
            local where = ("state '%s' events row %d"):format(stateId, i)
            if row.lookup then
                local kind = row.kind or "interact"
                if not dat.interact.valid(kind, row.lookup) then
                    err(id, "%s: '%s' is not a known %s type (da_lib/data/interact.lua)",
                        where, tostring(row.lookup), kind)
                    ok = false
                end
                if row.onFail and not ONFAIL[row.onFail] then
                    err(id, "%s: onFail '%s' must be abort/exit/idle/skip", where, tostring(row.onFail))
                    ok = false
                end
                if row.into and CTX_RESERVED[row.into] then
                    err(id, "%s: `into = \"%s\"` would overwrite a ctx method", where, row.into)
                    ok = false
                end
            elseif not row.run then
                err(id, "%s has neither `lookup` nor `run`", where)
                ok = false
            end
            ok = validateWhen(id, where, row.when, ok)
        end

        -- The menu list: fidgets, transitions and FOLDERS, sharing one keyspace per level.
        --
        -- Folders exist because a flat list stops working at about a dozen entries — banjo_sit
        -- offers thirteen songs, three styles, an inspect and a stand-up. Upstream expressed that
        -- grouping by inventing extra IDLES (`idle_song`, `idle_loop`) whose only difference from
        -- the real idle was which transitions they carried; in guitar_sit all three idles play the
        -- byte-identical anim. Those were never idles. They were submenus.
        local function validateMenu(list, where)
            local seen = {}
            for i, opt in ipairs(list) do
                if opt.key then
                    -- Two entries MAY share a key, but only if both are conditional — the same rule
                    -- the trie already applies to scenario keys. That's not a loophole, it's the
                    -- shape of the problem: "Serve Bottle" exists in a male and a female flavour
                    -- against different dicts, exactly one of which can ever apply to a ped, and
                    -- forcing them apart would put a key on the menu that depends on your sex.
                    -- An UNCONDITIONAL entry sharing a key is still a straight collision.
                    local prev = seen[opt.key]
                    if prev and not (prev.when and opt.when) then
                        err(id, "state '%s' %s: key '%s' is used twice, and at least one of the two " ..
                            "is unconditional — they cannot both be on the menu at once",
                            stateId, where, opt.key)
                        ok = false
                    end
                    seen[opt.key] = opt
                end
                if opt.folder then
                    if type(opt.options) ~= "table" or #opt.options == 0 then
                        err(id, "state '%s' %s: folder '%s' has no `options`",
                            stateId, where, tostring(opt.folder))
                        ok = false
                    else
                        validateMenu(opt.options, ("%s > folder '%s'"):format(where, opt.folder))
                    end
                elseif not opt.fidget and not opt.scenario then
                    err(id, "state '%s' %s entry %d must name a `fidget`, a `scenario` or a `folder`",
                        stateId, where, i)
                    ok = false
                end
                ok = validateWhen(id, ("state '%s' %s entry %d"):format(stateId, where, i), opt.when, ok)
            end
        end
        if raw.menu then validateMenu(raw.menu, "menu") end

        s.states[stateId] = st
        ::continue::
    end

    -- Exactly one idle. `UpdateCurrentIdle` in da_xanims did `next(animLib.idles)` — an ARBITRARY
    -- hash key — so which idle you returned to after a fidget was decided by Lua's internal hash
    -- layout. With one idle the question cannot be asked.
    if idleCount > 1 then
        err(id, "declares %d idle states — exactly one is allowed", idleCount)
        ok = false
    end

    -- Menu entries must point at states that exist, and fidgets must actually be fidgets.
    local function checkTargets(stateId, list)
        for _, opt in ipairs(list) do
            if opt.folder then
                checkTargets(stateId, opt.options or {})
            elseif opt.fidget then
                local target = s.states[opt.fidget]
                if not target then
                    err(id, "state '%s' menu: no such fidget state '%s'", stateId, opt.fidget)
                    ok = false
                elseif target.role ~= "fidget" and target.role ~= "transition" then
                    err(id, "state '%s' menu: '%s' has role '%s', not fidget/transition",
                        stateId, opt.fidget, tostring(target.role))
                    ok = false
                end
            end
        end
    end

    for stateId, st in pairs(s.states) do
        checkTargets(stateId, st.menu or {})
        if st.next and not s.states[st.next] then
            err(id, "state '%s' has next = '%s', which is not a state", stateId, st.next)
            ok = false
        end
    end

    -- Index by role. Singular `idle` — there is exactly one, so nothing has to guess.
    for stateId, st in pairs(s.states) do
        if st.role == "enter" then s.enter = st end
        if st.role == "idle"  then s.idle  = st end
        if st.role == "exit"  then s.exit  = st end
    end
    if idleId then s.idleId = idleId end

    if not ok then
        fail("anims: scenario '" .. id .. "' REFUSED — fix the errors above")
        return false
    end

    Core.registry[id] = s
    Core.order[#Core.order + 1] = id
    log.spam("anims: registered scenario", id)
    return true
end

Core.get  = function(id) return Core.registry[id] end
Core.list = function() return Core.order end

-- Take a scenario back out. The registry REFUSES a duplicate id, so without this the anim editor
-- could not re-register its scratch scenario after the first edit.
Core.unregister = function(id)
    if not Core.registry[id] then return false end
    Core.registry[id] = nil
    for i, v in ipairs(Core.order) do
        if v == id then table.remove(Core.order, i) break end
    end
    log.spam("anims: unregistered scenario", id)
    return true
end

-- Register and hand back what the validator SAID, not just whether it passed. pcall'd because the
-- config may have come from a UI rather than from a file — a malformed table should come back as a
-- red line in the editor, not take the client's whole anim runtime down.
Core.registerCollecting = function(id, cfg)
    local errors = {}
    sink = errors
    local ran, res = pcall(da_anims_scenario, id, cfg)
    sink = nil

    if not ran then
        errors[#errors + 1] = "anims: registration threw: " .. tostring(res)
        return false, errors
    end
    return res, errors
end
