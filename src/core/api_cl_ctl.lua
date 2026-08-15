-- The public API, in two forms.
--
-- IN-PROCESS (this runtime): overwrite the facade's forwarding stub with direct calls. Scenario
-- configs live inside da_anims and carry real hook functions — those cannot cross an export hop, so
-- `da_anims.scenario(...)` must be a plain Lua call. This file loads after anims_cl.lua, so it wins.
--
-- EXPORTED (every other resource): the same surface, minus registration. `args` is plain data only.
local Core = AnimsCore

local Anims = {}

-- Registration — in-process only, by necessity (hooks are functions).
Anims.scenario   = function(id, cfg) return da_anims_scenario(id, cfg) end
Anims.conditions = function(defs) return Core.condition.add(defs) end

-- Where tags hang in the menu (src/data/tag_cl.lua). A plugin adds its own folder the same way.
Anims.tags = function(defs)
    for tag, cfg in pairs(defs) do
        if Core.tags[tag] then
            log.error("anims: tag '" .. tag .. "' is already declared")
        else
            Core.tags[tag] = cfg
        end
    end
end

-- A one-shot gesture: one anim, one state, no idle and no exit — it runs and it ends. Two thirds
-- of the base library is this shape (every wave, nod, salute and hand signal), so it gets a
-- constructor rather than forty hand-spelled `states = { enter = { role = "enter", ... } }` blocks.
--
-- It builds a config and registers it. The registered scenario holds no function — which is what
-- the tier-1 "no Lua functions" gate is actually about.
--
--   da_anims.gesture("wave_left", "Wave Left", { wave = "q" },
--                    { dict = ARTHUR, anim = "greet_happy_l_001", await = 800,
--                      taskFilter = "headneckandleftarm_filter" })
--
-- `when` defaults to `{ onMount = allow }`: a gesture is an upper-body layer, so the saddle is no
-- reason to hide it. Pass `when = {}` for one that really is on-foot-only.
Anims.gesture = function(id, name, tags, cfg)
    local menu = {}
    for tag, key in pairs(tags) do menu[tag] = { key = key } end

    return da_anims_scenario(id, {
        name = name,
        menu = menu,
        when = cfg.when or { onMount = da_condition.allow },
        dict = cfg.dict,
        states = {
            enter = {
                role  = "enter",
                -- A gesture is ONE state, so its `await` is when the run finishes and the row is
                -- blended out — a hard cutoff on the anim, not a queue delay. Left to the
                -- hand-ported da_xanims `duration` numbers, most of these cut the anim in half.
                -- Default to measuring it: play to just before the natural end, so the blend eases
                -- you back into control instead of pinning you through the tail.
                await = cfg.await or "auto",
                anims = { {
                    anim       = cfg.anim,
                    flag       = cfg.flag or Flag.MoveHigh,
                    blendIn    = cfg.blendIn or 1.0,
                    blendOut   = cfg.blendOut,
                    taskFilter = cfg.taskFilter,
                } },
            },
        },
    })
end

-- Playback.
Anims.play        = function(scenarioId, stateId, args, opts) return Core.queue.play(scenarioId, stateId, args, opts) end
Anims.preview     = function(scenarioId, stateId, opts) return Core.queue.preview(scenarioId, stateId, opts) end
Anims.exit        = function() return Core.queue.exit() end
Anims.cancel      = function() return Core.queue.cancel("interrupted") end
-- `cancel` is still a graceful stop and needs a run to cancel. `forceStop` needs nothing: it clears
-- the ped's tasks whatever the bookkeeping says. Exposed because "get me out of this" is something
-- another resource may need to do too (a death handler, a teleport, an admin tool).
Anims.forceStop   = function() return Core.run.forceStop() end
Anims.releaseProp = function(name) return Core.entity.discardProp(name) end

-- How far along a prop's expression is (0..1) — "how much of this apple is gone". The timeline
-- accumulates it a bite at a time; the only thing that has to READ it is the decision to stop eating,
-- which is a genuine decision and so is a hook.
Anims.propExpression = function(name) return Core.entity.propExpression(name) end

-- ===================== the anim editor's surface =====================
--
-- The editor (da_dev) round-trips a config through the REAL registry: it builds a plain-data cfg,
-- registers it live under a scratch id, plays it through the real Timeline, and serializes the
-- authored table back to Lua. Validation therefore comes from the actual validator and the emitted
-- Lua is a serialization of a table that actually registered and played — the editor never models
-- the config format, so it cannot drift from it.

-- Scratch ids only. The menu hides them the way it hides _test_ fixtures, and refusing everything
-- else means a UI bug can't clobber real content.
local EDIT_PREFIX = "_edit_"
local function isEditId(id)
    return type(id) == "string" and id:sub(1, #EDIT_PREFIX) == EDIT_PREFIX
end

-- The authored config, minus any function hooks — they can't cross the export hop and a UI couldn't
-- edit one anyway. Every dropped path is NAMED, so the editor can say "this scenario carries hooks
-- I can't represent" instead of silently losing them.
local function stripFns(t, path, dropped)
    local out = {}
    for k, v in pairs(t) do
        local p = path and (path .. "." .. tostring(k)) or tostring(k)
        if type(v) == "function" then
            dropped[#dropped + 1] = p
        elseif type(v) == "table" then
            out[k] = stripFns(v, p, dropped)
        else
            out[k] = v
        end
    end
    return out
end

-- An events row carrying only `run = fn` (a song's audio trigger, every music state) is left with
-- neither `run` nor `lookup` once the hook is stripped — which the validator refuses. The row
-- can't round-trip through a data-only editor, so drop it whole; its loss is already named in
-- `dropped`. An emptied `events` list is removed so the config doesn't carry a bare `events = {}`.
local function pruneDeadEvents(cfg)
    if type(cfg.states) ~= "table" then return end
    for _, st in pairs(cfg.states) do
        if type(st) == "table" and type(st.events) == "table" then
            local kept = {}
            for _, row in ipairs(st.events) do
                if type(row) == "table" and (row.lookup ~= nil or row.run ~= nil) then
                    kept[#kept + 1] = row
                end
            end
            st.events = #kept > 0 and kept or nil
        end
    end
end

-- The config AS WRITTEN (registry stashes it as s.raw) — the editor's import path. For a
-- factory-built scenario this is the table the FACTORY handed the registry: the expanded config,
-- which is exactly what an author wants to start from.
Anims.getRaw = function(id)
    local s = Core.get(id)
    if not s or not s.raw then return nil end
    local dropped = {}
    local cfg = stripFns(s.raw, nil, dropped)
    pruneDeadEvents(cfg)
    return { id = id, cfg = cfg, dropped = dropped }
end

-- Unregister-then-register, returning what the validator SAID. The registry refuses duplicate ids,
-- so re-registering the scratch id on every edit needs the unregister first; doing both here keeps
-- "the previous draft is gone" and "the new draft is in" one operation the UI can't get wrong.
-- Measure one state's timeline: each row's real length, and the await it resolves to. This is the
-- EXPENSIVE half — `animLength` streams a cold anim dict and blocks up to 2s on each. So the dicts
-- are all REQUESTED first, on the spot, and only THEN measured: the loads overlap instead of
-- stacking, turning N×2s of sequential streaming into ~2s of parallel streaming. Answers are cached
-- per dict|anim, so a state measured once is instant forever after.
local function measureState(rows, st)
    local seen = {}
    for _, r in ipairs(st.anims) do
        if r.dict and not seen[r.dict] then seen[r.dict] = true; RequestAnimDict(r.dict) end
    end
    for i, r in ipairs(rows.anims) do
        r.len = Core.timeline.animLength(st.anims[i].dict, st.anims[i].anim)
    end
    -- number = that; false = advance immediately; nil = the poll (block on the primary row).
    local aw = st.await
    if Core.timeline.isAuto(aw) then
        rows.awaitResolved = Core.timeline.resolveAuto(st)
    elseif type(aw) == "number" or aw == false then
        rows.awaitResolved = aw
    end
    return rows
end

-- Unregister-then-register, returning what the validator SAID. `focus` is the one state the editor's
-- timeline is currently drawing: only THAT state is measured (lengths + resolved await), because the
-- timeline only ever draws one state at a time and measuring is what makes register slow. The other
-- states come back as plain structure — the row COUNTS the tree needs, none of the streaming cost.
-- Switching the drawn state re-registers with a new focus, which is cheap: validation loads nothing.
Anims.registerLive = function(id, cfg, focus)
    if not isEditId(id) then
        return { ok = false, errors = {
            ("anims: registerLive takes ids prefixed '%s' — got '%s'"):format(EDIT_PREFIX, tostring(id)),
        } }
    end
    if Core.run.current and Core.run.current.scenario.id == id then
        Core.queue.cancel("editor re-register")
    end
    Core.unregister(id)

    local ok, errors = Core.registerCollecting(id, cfg)
    local out = { ok = ok and true or false, errors = errors }
    if out.ok then
        -- What the registry MADE of it, state by state — the same plain-data shape animsRows gives
        -- da_test. Only the focused state carries measured lengths; the rest are structure only.
        -- Both computed HERE, by the same code the run uses, so the picture cannot drift from play.
        local s = Core.get(id)
        local states = {}
        for stateId, st in pairs(s.states) do
            local rows = Anims.rows(id, stateId)
            if stateId == focus then measureState(rows, st) end
            states[stateId] = rows
        end
        out.scenario = { id = id, name = s.name, idleId = s.idleId, states = states }
    end
    return out
end

-- Resolve an authored `await` spec against a state's rows WITHOUT registering the scenario.
--
-- The editor redraws its timeline on every edit, and a full registerLive (re-validate every state,
-- rebuild every row, marshal the lot across NUI) is far too slow to sit on that path. This is the one
-- number the drawing actually needs from the engine, so it's the one thing exposed cheaply: it runs
-- the REAL resolveAuto against a throwaway state, so what the editor draws is what the run will use.
--
-- `anims` are already-resolved rows: { at, dict, anim, flag }. Lengths come from animLength's cache.
Anims.resolveAwait = function(await, anims)
    if type(await) == "number" or await == false then return await end
    if Core.timeline.isAuto(await) then
        return Core.timeline.resolveAuto({ anims = anims or {}, await = await })
    end
    return nil   -- omitted = the poll; the editor draws that as "poll"
end

Anims.unregisterLive = function(id)
    if not isEditId(id) then return false end
    if Core.run.current and Core.run.current.scenario.id == id then
        Core.queue.cancel("editor unregister")
    end
    return Core.unregister(id)
end

-- The propset catalogue, flattened: every ref a config's `attach` can name, with the fields the
-- editor draws with. Variants come back as dotted paths ("Ledger.FemaleGrab"); `female` is an
-- override applied at attach time, not a variant, so it is not listed. Set fields are scalars or
-- vector3s, and a nested plain table is by definition a variant — that's the propset format.
local PROPSET_OVERRIDES = { female = true, Female = true }
local function walkPropsets(t, prefix, out)
    for k, v in pairs(t) do
        if type(v) == "table" and not PROPSET_OVERRIDES[k] then
            local name = prefix and (prefix .. "." .. tostring(k)) or tostring(k)
            out[#out + 1] = {
                name = name, model = v.objectHash, bone = v.bone,
                fadeIn = v.fadeIn and true or false,
            }
            walkPropsets(v, name, out)
        end
    end
end

Anims.propsets = function()
    local out = {}
    walkPropsets(Propset, nil, out)
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- Register a propset into the LIVE table so an editor-authored prop rides the same namespace the
-- shipped ones do — which is what puts it in `propsets()` and therefore the editor's dropdowns, and
-- lets a draft referencing it actually play. A plain name ("MyBanjo") is a base propset; a DOTTED
-- name ("MyBanjo.SitHold") is an attach VARIANT nested under its base, which the base must already
-- have. Spec vectors arrive as plain {x,y,z} tables across the export hop and are lifted to vec3
-- here. Shipped content is protected: only a name this session already authored can be overwritten,
-- so a careless save can't clobber "Cigarette" or "Cigarette.TwoFingers".
local editorPropsets = {}
Anims.registerPropset = function(name, spec)
    if type(name) ~= "string" or name == "" then
        return { ok = false, error = "propset name is required" }
    end
    if type(spec) ~= "table" or not spec.objectHash or spec.objectHash == 0 then
        return { ok = false, error = "propset '" .. name .. "' has no model" }
    end

    local set = { objectHash = math.floor(spec.objectHash) }
    if spec.bone and spec.bone ~= "" then set.bone = spec.bone end
    if spec.fadeIn then set.fadeIn = true end
    local function vec(v)
        if type(v) ~= "table" then return nil end
        return vec3(tonumber(v.x) or 0.0, tonumber(v.y) or 0.0, tonumber(v.z) or 0.0)
    end
    set.position = vec(spec.position)
    set.rotation = vec(spec.rotation)

    local parts = {}
    for p in name:gmatch("[^%.]+") do parts[#parts + 1] = p end

    if #parts == 1 then
        if Propset[name] and not editorPropsets[name] then
            return { ok = false, error = "'" .. name .. "' is a built-in propset — choose another name" }
        end
        Propset[name] = set
    else
        -- A variant: walk to its base, which must already exist (shipped or editor-authored), then
        -- nest the entry at the leaf. This is how "MyBanjo.SitHold" becomes Propset.MyBanjo.SitHold.
        local t = Propset[parts[1]]
        if type(t) ~= "table" then
            return { ok = false, error = "base propset '" .. parts[1] .. "' does not exist" }
        end
        for i = 2, #parts - 1 do
            if type(t[parts[i]]) ~= "table" then t[parts[i]] = {} end
            t = t[parts[i]]
        end
        local leaf = parts[#parts]
        if t[leaf] and not editorPropsets[name] then
            return { ok = false, error = "'" .. name .. "' is a built-in variant — choose another name" }
        end
        t[leaf] = set
    end

    editorPropsets[name] = true
    return { ok = true, name = name }
end

-- The authored cfg as Lua text. With no cfg, serializes a registered scenario's stashed raw —
-- which makes this double as "show me the Lua for anything in the library".
Anims.serialize = function(id, cfg)
    if cfg == nil then
        local s = Core.get(id)
        cfg = s and s.raw
        if not cfg then return nil, "no such scenario: " .. tostring(id) end
    end
    return Core.serialize(id, cfg)
end

-- The run, for the debug dump. Plain data — it crosses an export boundary.
Anims.state = function()
    local run = Core.run.current
    if not run then return nil end

    local layers = {}
    for _, l in ipairs(run.layers) do
        layers[#layers + 1] = {
            dict = l.dict, anim = l.anim, actor = l.actor,
            startedAt = l.startedAt,
            -- What the row was really played with, `nextBlendIn` override included.
            blendIn = l.blendIn,
            -- What's REALLY on the ped, versus what we think is.
            playing = Core.timeline.layerIsPlaying(l),
        }
    end

    local entities = {}
    for name, p in pairs(Core.entity.propList()) do
        entities[#entities + 1] = {
            kind = "prop", name = name, entity = p.entity, scope = p.scope,
            bone = p.bone, attached = p.attachedTo ~= nil, runId = p.runId,
            model = p.propset and p.propset.objectHash,
        }
    end
    for name, a in pairs(Core.entity.actorList()) do
        entities[#entities + 1] = {
            kind = "actor", name = name, entity = a.entity, scope = a.scope,
            model = a.model, runId = a.runId,
        }
    end

    return {
        runId        = run.runId,
        scenario     = run.scenario.id,
        state        = run.state and run.state.id,
        role         = run.state and run.state.role,
        activationId = run.activationId,
        elapsed      = GetGameTimer() - run.startedAt,
        stateElapsed = run.stateStarted and (GetGameTimer() - run.stateStarted) or 0,
        firedRows    = run.fired,
        pendingRows  = math.max(#(run.pending or {}) - (run.fired or 0), 0),
        -- How many times a `loop` state has rewound to its loop mark. 0 for everything else.
        loops        = run.loops or 0,
        -- The blend the PREVIOUS state forced on this one's arrival rows, if it did (`nextBlendIn`).
        forcedBlendIn = type(run.forcedBlendIn) == "number" and run.forcedBlendIn or nil,
        guard        = run.guardArmed,
        layers       = layers,
        entities     = entities,
    }
end

-- Registered scenarios, for `/anims list` and for da_test. Plain data.
Anims.list = function()
    local out = {}
    for _, id in ipairs(Core.list()) do
        local s = Core.get(id)
        local states = {}
        for stateId, st in pairs(s.states) do states[stateId] = st.role end
        out[#out + 1] = {
            id = id, name = s.name,
            -- Where the scenario hangs in the tag tree, and on which key. A test has to be able to
            -- see this: two scenarios visible to the same ped cannot hold the same key, and that is
            -- a property of the PAIR, not of either one.
            menu = s.menu,
            available = (not s.when) or Core.condition.check(s.when),
            -- The GATE, not the config's `when`: the default-deny list with the scenario's own keys
            -- laid over it. What the menu and `play` actually ask, so a test can assert on it.
            when   = s.when,
            states = states,
            idleId = s.idleId,
            props  = s.props,
        }
    end
    return out
end

-- Test-only escape hatch: read a global the _test_ scenarios' hooks set, so da_test can observe
-- whether a stale hook actually fired and whether its ctx still considered itself valid.
-- Wrapped in a table because a bare nil marshals across an export as NO VALUE, which a caller
-- can't tell apart from "the export isn't there".
Anims.probe = function(name) return { v = _ENV[name] } end
Anims.probeClear = function(name) _ENV[name] = nil end

-- What the REGISTRY thinks a state's timeline is, after normalization. Separates "the rows were
-- dropped at registration" from "the rows failed at play time".
Anims.rows = function(scenarioId, stateId)
    local s = Core.get(scenarioId)
    if not s then return nil end
    local st = s.states[stateId]
    if not st then return nil end

    local anims = {}
    for _, r in ipairs(st.anims) do
        anims[#anims + 1] = { at = r.at, dict = r.dict, anim = r.anim, flag = r.flag, hold = r.hold,
                              blendIn = r.blendIn, blendOut = r.blendOut,
                              clearLayers = r.clearLayers }
    end
    -- The prop rows as DATA, so a test can assert on how a prop leaves the hand — a throw and a
    -- silent delete are one keystroke apart in a config and look nothing alike in game.
    local props = {}
    for _, r in ipairs(st.propRows) do
        props[#props + 1] = {
            at = r.at, prop = r.prop, attach = r.attach, discard = r.discard,
            expression = r.expression, anim = r.anim, loop = r.loop,
            spawn = r.spawn ~= nil,
            detach = r.detach and {
                velocity = r.detach.velocity, distance = r.detach.distance,
                angle = r.detach.angle, settle = r.detach.settle, discard = r.detach.discard,
            } or nil,
        }
    end
    return {
        anims  = anims,
        props  = props,
        nAnims = #st.anims,
        nProps = #st.propRows,
        nEvents = #st.events,
        await  = st.await,
        role   = st.role,
        loop   = st.loop,
        -- The blend this state forces on whatever it hands off to (nil for most states).
        nextBlendIn = st.nextBlendIn,
        hasOnEnd = st.onEnd ~= nil,
        -- Plain data (fidget/scenario/folder + key + label), so a test can assert on the menu a
        -- state offers without having to own the item its scenario is gated on.
        menu   = st.menu,
    }
end

exports("animsRows", function(s, st) return Anims.rows(s, st) end)

exports("animsMenuTree",   function()
    -- pcall'd: a client-side error inside the build is invisible from the server console, and the
    -- bare export failure ("nil") says nothing about what actually broke.
    local ok, res = pcall(function() return Core.menu.tree() end)
    if not ok then
        log.error("anims: menu build failed: " .. tostring(res))
        return { error = tostring(res) }
    end
    return res
end)
exports("animsMenuHide",   function(id, on) Core.menu.hide(id, on) end)
exports("animsMenuHideTag", function(tag, on) Core.menu.hideTag(tag, on) end)
exports("animsMenuRekey",  function(id, key) Core.menu.rekey(id, key) end)
-- The in-scenario menu's overlay. Keyed by the PATH a row is named with
-- ("sit_chair>idle>stand_up"), which is its own namespace — see the scene prefs in menu_cl_ctl.
exports("animsMenuHideScene",  function(path, on) Core.menu.hideScene(path, on) end)
exports("animsMenuRekeyScene", function(path, key) Core.menu.rekeyScene(path, key) end)
exports("animsMenuFavorite", function(id, on) Core.menu.favorite(id, on) end)
exports("animsMenuRekeyFav", function(id, key) Core.menu.rekeyFav(id, key) end)
exports("animsMenuReset",  function() Core.menu.resetPrefs() end)

-- The whole condition batch, computed fresh. If a keyword calls a native that doesn't exist, it
-- shows up here as nil instead of quietly poisoning every `when` in the resource.
exports("animsConditions", function()
    local ok, res = pcall(function()
        Core.condition.evict()
        return Core.condition.fetch()
    end)
    if not ok then return { __error = tostring(res) } end
    return res
end)

-- How often the condition batch actually recomputed, and what it cost — the numbers PRD open
-- question 1 (`ctime = 250`) has to be settled against.
exports("animsCondStats",      function() return Core.condStats() end)
exports("animsCondStatsReset", function() return Core.condStatsReset() end)

exports("animsList",       function() return Anims.list() end)

-- The TAG TREE as plain data: { tag = { parent, key, label } } (src/data/tag_cl.lua, plus whatever
-- plugins declared). A scenario's `menu` names only its tag; where that tag hangs and what it's
-- called is answered here — so anything listing scenarios by category (the editor's import list) can
-- resolve "pipe" to "Smoke › Pipe" without a second copy of the layout.
exports("animsTags",       function() return Core.tags end)

-- The anim editor's surface (da_dev). Plain data both ways.
exports("animsGetRaw",         function(id) return Anims.getRaw(id) end)
exports("animsRegisterLive",   function(id, cfg, focus) return Anims.registerLive(id, cfg, focus) end)
exports("animsUnregisterLive", function(id) return Anims.unregisterLive(id) end)
exports("animsResolveAwait",   function(await, anims) return Anims.resolveAwait(await, anims) end)
exports("animsSerialize",      function(id, cfg)
    -- An export returning (nil, err) marshals as no value; wrap so the caller can see the reason.
    local text, errMsg = Anims.serialize(id, cfg)
    return { text = text, error = errMsg }
end)
-- The measured length of an anim, in ms. Streams the dict first, so call it from a coroutine.
exports("animsAnimLength", function(dict, anim) return Core.timeline.animLength(dict, anim) end)
exports("animsPropsets",   function() return Anims.propsets() end)
exports("animsRegisterPropset", function(name, spec) return Anims.registerPropset(name, spec) end)
exports("animsProbe",      function(n) return Anims.probe(n) end)
exports("animsProbeClear", function(n) return Anims.probeClear(n) end)

exports("animsPlay",        function(s, st, args, opts) return Anims.play(s, st, args, opts) end)
exports("animsPreview",     function(s, st, opts) return Anims.preview(s, st, opts) end)
exports("animsExit",        function() return Anims.exit() end)
exports("animsCancel",      function() return Anims.cancel() end)
exports("animsForceStop",   function() return Anims.forceStop() end)
exports("animsState",       function() return Anims.state() end)
exports("animsReleaseProp", function(name) return Anims.releaseProp(name) end)
exports("animsPropExpression", function(name) return Anims.propExpression(name) end)

_ENV.da_anims = Anims
