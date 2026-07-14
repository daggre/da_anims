-- Offline lint for da_anims scenario configs: loads them with a stubbed API and re-runs the
-- registry's checks, plus the trie's key-collision rule. Not a substitute for the in-game tests —
-- it just catches the boring failures before a restart.
local KNOWN = {}
for _, n in ipairs({
    "isDead","isMale","inWater","isSwimming","onMount","isRunning","isSprinting",
    "isMountSprinting","isAiming","isAnimal","isCrouched","isOnFoot",
    "hasPrimaryWeapon","hasSecondaryWeapon","hasWeapon",
    "hasPrimaryKnife","hasPrimaryHammer","hasPrimaryRevolver","hasPrimaryPistol",
    "hasPrimaryShortarm","hasPrimaryLongarm","hasAttachPointRightHip",
}) do KNOWN[n] = true end
for _, item in ipairs({
    "apple","pear","bread","cannabis","cigar","cigarette","rolledcigarette","canteen",
    "finetobacco","goldpan","matchbook","pitchfork","pipe","pipetobacco","rake","shovel",
    "spade","nails","splitrail","oyster","clam","guitar","banjo","attach_back_guitar",
    "beer","cola","gingerale","sarsparilla",
    "absinthe","bourbon","brandy","bumbo","cognac","gin","rum","scotch","spicedrum",
    "tequila","vodka","whiskey",
    "champagnebottle","mead","winebottle",
    "absintheshot","bourbonshot","brandyshot","cognacshot","ginshot","rumshot","scotchshot",
    "tequilashot","vodkashot","whiskeyshot",
}) do KNOWN["has_" .. item] = true end

-- The interact keywords are LOADED, not re-listed. `da_lib/data/interact.lua` is pure data (no
-- natives), it's the same file the game reads, and the whole point of the vocabulary being data is
-- that nobody keeps a second copy of it. Run the lint from `resources/[da]`, as the README says.
dat = {}
dofile("da_lib/data/interact.lua")
for _, kw in ipairs(dat.interact.keywords()) do KNOWN[kw] = true end
for _, t in ipairs(dat.interact.types.farm) do KNOWN["canFarm" .. t] = true end
KNOWN["isInClearedVeg"] = true

allow = "allow"
N_0xf4601c1203b1a78d = function() return 0 end
Flag = setmetatable({}, { __index = function(_, k) return 1 end })
Propset = {}
vec3 = function(a,b,c) return { a, b, c } end
vec  = vec3
-- src/data/music_cl.lua is a config input (it builds the song timelines banjo/guitar hang off their
-- idles), so the lint loads it like any other. It only touches `log` on a config error.
da_audio = { play = function() end, stop = function() end }
log = setmetatable({}, { __index = function() return function(...) print("log:", ...) end end })

local errors, warns = {}, {}
local function err(fmt, ...) errors[#errors+1] = string.format(fmt, ...) end
local function warn(fmt, ...) warns[#warns+1] = string.format(fmt, ...) end

local scenarios, order = {}, {}

local function check(id, cfg)
    if scenarios[id] then err("%s: registered twice", id) end
    scenarios[id] = cfg
    order[#order+1] = id

    for name in pairs(cfg.when or {}) do
        if not KNOWN[name] and not name:find("^hasProp%.") then
            err("%s: unknown condition '%s' in scenario `when`", id, name)
        end
    end

    local idles = 0
    for stateId, st in pairs(cfg.states or {}) do
        local role = st.role
        if not ({ enter=1, idle=1, fidget=1, transition=1, exit=1 })[role] then
            err("%s.%s: bad role '%s'", id, stateId, tostring(role))
        end
        if role == "idle" then idles = idles + 1 end
        if role == "transition" and not st.to then err("%s.%s: transition with no `to`", id, stateId) end

        for i, row in ipairs(st.anims or {}) do
            local dict = row.dict or cfg.dict
            if not dict then err("%s.%s: anim row %d has no dict", id, stateId, i) end
            if not row.anim then err("%s.%s: anim row %d has no anim", id, stateId, i) end
            for name in pairs(row.when or {}) do
                if not KNOWN[name] then err("%s.%s: anim row %d unknown condition '%s'", id, stateId, i, name) end
            end
        end
        for i, row in ipairs(st.props or {}) do
            if not row.prop then
                err("%s.%s: prop row %d has no `prop`", id, stateId, i)
            elseif not (cfg.props or {})[row.prop] then
                err("%s.%s: prop row %d names undeclared prop '%s'", id, stateId, i, row.prop)
            end
            -- The discard trap: the timeline checks `row.discard` BEFORE `row.detach`, so a row
            -- carrying both deletes the prop on the spot and never throws it. Nest it instead:
            -- `detach = { ..., discard = true }`.
            if row.detach and row.discard then
                err("%s.%s: prop row %d ('%s') has `detach` AND a row-level `discard` — the discard " ..
                    "wins and the prop is deleted, not thrown. Nest it: detach = { ..., discard = true }",
                    id, stateId, i, tostring(row.prop))
            end
            for name in pairs(row.when or {}) do
                if not KNOWN[name] then err("%s.%s: prop row %d unknown condition '%s'", id, stateId, i, name) end
            end
        end
        for name in pairs(st.when or {}) do
            if not KNOWN[name] then err("%s.%s: unknown condition '%s' in state `when`", id, stateId, name) end
        end

        -- `lookup` rows. Every way of getting one wrong is silent at runtime: an unknown type never
        -- matches anything, and a bad `onFail` quietly falls through to abort.
        local ONFAIL = { abort = true, exit = true, idle = true, skip = true }
        local CTX_RESERVED = {
            run = true, args = true, data = true, scenario = true,
            valid = true, go = true, exit = true, abort = true, prop = true, actor = true,
        }
        for i, row in ipairs(st.events or {}) do
            if row.lookup then
                local kind = row.kind or "interact"
                if not dat.interact.valid(kind, row.lookup) then
                    err("%s.%s: events row %d: '%s' is not a known %s type",
                        id, stateId, i, tostring(row.lookup), kind)
                end
                if row.onFail and not ONFAIL[row.onFail] then
                    err("%s.%s: events row %d: onFail '%s' must be abort/exit/idle/skip",
                        id, stateId, i, tostring(row.onFail))
                end
                if row.into and CTX_RESERVED[row.into] then
                    err("%s.%s: events row %d: `into = \"%s\"` would overwrite a ctx method",
                        id, stateId, i, row.into)
                end
            elseif not row.run then
                err("%s.%s: events row %d has neither `lookup` nor `run`", id, stateId, i)
            end
            for name in pairs(row.when or {}) do
                if not KNOWN[name] then err("%s.%s: events row %d unknown condition '%s'", id, stateId, i, name) end
            end
        end

        -- One keyspace PER LEVEL: a menu entry may be a folder of further entries.
        local function menuLevel(list, where)
            local seen = {}
            for i, opt in ipairs(list) do
                if opt.key then
                    -- Two entries may share a key only if BOTH are conditional (the trie's rule, and
                    -- the registry's): "Serve Bottle" masc and fem are mutually exclusive by sex.
                    local prev = seen[opt.key]
                    if prev and not (prev.when and opt.when) then
                        err("%s.%s %s: key '%s' used twice and at least one is unconditional (%s and %s)",
                            id, stateId, where, opt.key,
                            prev.fidget or prev.scenario or prev.folder,
                            opt.fidget or opt.scenario or opt.folder)
                    end
                    seen[opt.key] = opt
                end
                if opt.folder then
                    if type(opt.options) ~= "table" or #opt.options == 0 then
                        err("%s.%s %s: folder '%s' has no options", id, stateId, where, opt.folder)
                    else
                        menuLevel(opt.options, ("%s > %s"):format(where, opt.folder))
                    end
                elseif not opt.fidget and not opt.scenario then
                    err("%s.%s %s: entry %d names neither fidget, scenario nor folder", id, stateId, where, i)
                end
                for name in pairs(opt.when or {}) do
                    if not KNOWN[name] then err("%s.%s %s: entry %d unknown condition '%s'", id, stateId, where, i, name) end
                end
            end
        end
        menuLevel(st.menu or {}, "menu")

        -- A loop region needs a numeric cycle to rewind at (the state's `await`).
        if st.loop then
            local from = type(st.loop) == "table" and (st.loop.from or 0) or 0
            if type(st.await) ~= "number" then
                err("%s.%s: `loop` with a non-numeric await (%s)", id, stateId, tostring(st.await))
            elseif from >= st.await then
                err("%s.%s: loop.from (%s) is outside the cycle (await = %s)", id, stateId, from, st.await)
            end
        end
    end
    if idles > 1 then err("%s: %d idle states (exactly one allowed)", id, idles) end

    if cfg.states then
        local function targets(stateId, list)
            for _, opt in ipairs(list) do
                if opt.folder then
                    targets(stateId, opt.options or {})
                elseif opt.fidget then
                    local t = cfg.states[opt.fidget]
                    if not t then
                        err("%s.%s: menu points at missing state '%s'", id, stateId, opt.fidget)
                    elseif t.role ~= "fidget" and t.role ~= "transition" then
                        err("%s.%s: menu target '%s' has role '%s'", id, stateId, opt.fidget, tostring(t.role))
                    end
                end
            end
        end
        for stateId, st in pairs(cfg.states) do
            targets(stateId, st.menu or {})
            if st.next and not cfg.states[st.next] then
                err("%s.%s: next = '%s' is not a state", id, stateId, st.next)
            end
        end
    end
end

local tags = {}
da_anims = {
    scenario = function(id, cfg) check(id, cfg) end,
    -- Plugins widen the vocabulary at load (`da_anims.conditions({ hasAnyCig = fn })`). The lint
    -- has to see that too, or it rejects a config the game accepts. Configs are loaded in manifest
    -- order, and a plugin declares its keywords before the scenarios that use them.
    conditions = function(defs) for name in pairs(defs) do KNOWN[name] = true end end,
    tags     = function(defs) for t, c in pairs(defs) do tags[t] = c end end,
    gesture  = function(id, name, tagKeys, cfg)
        local menu = {}
        for tag, key in pairs(tagKeys) do menu[tag] = { key = key } end
        check(id, {
            name = name, menu = menu, dict = cfg.dict,
            when = cfg.when or { onMount = allow },
            states = { enter = { role = "enter", await = cfg.await,
                                 anims = { { anim = cfg.anim } } } },
        })
    end,
}

for _, f in ipairs(arg) do
    local chunk, e = loadfile(f)
    if not chunk then err("LOAD %s: %s", f, e) else
        local ok, e2 = pcall(chunk)
        if not ok then err("RUN %s: %s", f, e2) end
    end
end

-- Trie rules: within one folder, two options may share a key ONLY if both are conditioned
-- (mutually exclusive). Submenu keys must be unique among their siblings.
local byTag = {}
for _, id in ipairs(order) do
    local s = scenarios[id]
    for tag, opt in pairs(s.menu or {}) do
        byTag[tag] = byTag[tag] or {}
        local holder = byTag[tag][opt.key]
        if holder then
            local both = scenarios[holder].when and s.when
            if not both then
                err("tag '%s': key '%s' claimed by both %s and %s, and not both are conditioned",
                    tag, opt.key, holder, id)
            end
        else
            byTag[tag][opt.key] = id
        end
        if tag ~= "root" and not tags[tag] then
            warn("tag '%s' (used by %s) is not declared in the tag tree", tag, id)
        end
    end
end

local siblings = {}
for tag, cfg in pairs(tags) do
    local parent = cfg.parent or "<root>"
    siblings[parent] = siblings[parent] or {}
    if siblings[parent][cfg.key] then
        err("tag tree: '%s' and '%s' both want key '%s' under %s",
            siblings[parent][cfg.key], tag, cfg.key, parent)
    end
    siblings[parent][cfg.key] = tag
    if cfg.parent and not tags[cfg.parent] then
        err("tag tree: '%s' has parent '%s', which is not declared", tag, cfg.parent)
    end
end

print(("scenarios: %d   tags: %d"):format(#order, (function() local n=0 for _ in pairs(tags) do n=n+1 end return n end)()))
for _, w in ipairs(warns)  do print("WARN  " .. w) end
for _, e in ipairs(errors) do print("ERROR " .. e) end
print(#errors == 0 and "LINT OK" or ("LINT FAILED: " .. #errors .. " errors"))
