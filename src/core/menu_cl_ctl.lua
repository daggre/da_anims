-- Menu, input, and player preferences (issue 08).
--
-- TWO menus, which da_xanims conflated:
--   root         pick a scenario (tags -> submenus -> scenarios)
--   in-scenario  parked on the idle: fidgets + transitions + exit, ONE list, ONE keyspace
--                (a player picking an option doesn't care which kind it is)
--
-- The build is a pipeline, and the user's preferences are an OVERLAY on it — never a mutation of
-- the registry:
--
--   registry -> condition filter -> user overlay (hide / rekey) -> trie -> UI
--
-- Hiding is a MENU concept, not an availability one: a hidden scenario is still registered, so
-- `/anims play` still works and another resource firing it on item-use still fires it.
--
-- Keys are optional and the cursor is the fallback. A config-time key collision is a hard
-- log.error at registration (da_trie does this). `BackupKeys` is DELETED — silently shunting a
-- colliding scenario to z, then y, then x turns a config bug into a mystery keybind.
local Core = AnimsCore

local ROOT = "animsRoot"
local IN   = "animsScenario"
local MODE = "anims"
local PREF_KEY = "anims:menu:prefs"

-- The node ids are internal ("animsRoot", "animsScenario"); the player sees these. Every other
-- title in the menu is already a real phrase — the tag tree's labels ("Behind the Bar", "Food &
-- Drink") and the scenario names — so the two roots are the only place the plumbing showed through.
local ROOT_LABEL = "Actions"

-- RESERVED. No scenario menu row may use this key — the in-scenario menu always carries an exit,
-- and an exit you can't reach is a scenario you can't leave. See buildScenario.
local EXIT_KEY = "x"

local Menu = {}
Core.menu = Menu

local openWithCursor = false
local configure      = false
local currentTrie    = ROOT

-- WHICH menu is currently built: the in-scenario one's "scenario>state" prefix, or nil when it's the
-- root. Set by resolve(), and it's what routes a configure-mode edit to the right pref namespace —
-- the two menus keep separate hides and keys (see the scene prefs below).
local sceneBase      = nil

-- ===================== preferences =====================

-- Stored in da_lib kvp, client-side: no framework dependency and no round-trip. The honest
-- trade-off is that prefs are PER-MACHINE — a different PC gets defaults.
--
-- Four overlays, two per kind: what the player HID, and what they REKEYED. Tags are tracked apart
-- from scenarios because a tag id and a scenario id share no namespace — `smoke` is a folder and
-- `smoke_pipe_e` is a scenario, and nothing stops a future tag from colliding with a scenario name.
-- The player's SETTINGS, as opposed to their per-row overlay. These change how the menu behaves
-- rather than what's in it, which is why they live in their own table and get their own page.
-- Defaults are the shipped behaviour, so an empty prefs blob and a fresh install agree.
local DEFAULT_SETTINGS = {
    hints     = true,    -- the advice line under the list
    swapPress = false,   -- false: tap = keyboard, hold = cursor. true: the other way round.
    -- OFF means X has only ONE gesture: hold it as long as you like, and whatever you release it is
    -- the tap menu. For a player who never wants the other menu, the 150ms window is nothing but a
    -- way to open the wrong one by holding the key a beat too long.
    longPress = true,
    theme     = "desert",
    size      = "small",
}

-- The settings that aren't booleans, and the values each will accept. Validated HERE and not only in
-- the UI: a bad value would otherwise persist to kvp and greet the player on every reconnect, with
-- no way back except working out how to reset their prefs.
local ENUMS = {
    theme = { desert = true, snow = true, forest = true, lake = true, blood = true, old = true },
    size  = { small = true, medium = true, large = true, huge = true },
}

-- Favourites are an ORDERED LIST, not a set. The order is what the auto-assigned 1-9 keys are
-- assigned FROM, so "the third thing I starred" has to survive a reload — a set would lose that.
--
-- `favKeys` is a SEPARATE key namespace from `keys`. The same scenario appears in two folders now
-- (its home tag and Favorites), and a rekey in one must not follow it into the other: `stand_badass`
-- on "2" in Favorites should still be on "b" under Stand.
local FAV_TAG = "favorites"

-- The IN-SCENARIO menu's hides and rekeys are their OWN namespace, keyed by a path that names the
-- scenario, the state and the folders an entry sits under: "sit_chair>idle>stand_up". One table
-- covers both rows and folders — a path is a path.
--
-- They cannot share the root menu's `hidden`/`keys`, which are keyed by scenario id:
--   - a fidget's name is scoped to its scenario (two scenarios may each offer "adjust_hat"), so a
--     bare name would hide both at once;
--   - a transition names a REAL scenario id, so hiding "Stand Up" while sitting would also hide
--     "Stand" from the root menu — two rows the player never connected.
-- The path is also what the trie rows are NAMED, so the UI round-trips it with no mapping, and a
-- stray favourite post can't resolve to a scenario (Core.get of a path is nil — see Menu.favorite).
local function emptyPrefs()
    local s = {}
    for k, v in pairs(DEFAULT_SETTINGS) do s[k] = v end
    return { hidden = {}, keys = {}, hiddenTags = {}, tagKeys = {},
             sceneHidden = {}, sceneKeys = {},
             favorites = {}, favKeys = {}, settings = s }
end

local prefs = emptyPrefs()

local function loadPrefs()
    local saved = kvp.decode(PREF_KEY)
    if type(saved) ~= "table" then return end
    prefs.hidden     = saved.hidden     or {}
    prefs.keys       = saved.keys       or {}
    prefs.hiddenTags = saved.hiddenTags or {}
    prefs.tagKeys    = saved.tagKeys    or {}
    prefs.sceneHidden = saved.sceneHidden or {}
    prefs.sceneKeys   = saved.sceneKeys   or {}
    prefs.favorites  = saved.favorites  or {}
    prefs.favKeys    = saved.favKeys    or {}
    prefs.pos        = saved.pos        or nil

    -- Rebuilt rather than filtered in place: dropping from the middle of a list while iterating it
    -- is how you skip an element. A favourite whose scenario is gone takes its key with it, and the
    -- ones after it slide up a digit — which is the correct answer, not a hole at "3".
    local live = {}
    for _, id in ipairs(prefs.favorites) do
        if Core.get(id) then live[#live + 1] = id end
    end
    prefs.favorites = live

    for id in pairs(prefs.favKeys) do
        if not Core.get(id) then prefs.favKeys[id] = nil end
    end

    -- Merged over the defaults rather than replacing them, so a settings blob saved before a new
    -- setting existed doesn't leave that setting nil.
    for k, v in pairs((saved.settings or {})) do
        if DEFAULT_SETTINGS[k] ~= nil then prefs.settings[k] = v end
    end

    -- Pruned on load: a pref for a scenario (or tag) that no longer exists is dropped, so RENAMING
    -- one orphans the pref instead of silently hiding the wrong thing.
    for id in pairs(prefs.hidden) do
        if not Core.get(id) then prefs.hidden[id] = nil end
    end
    for id in pairs(prefs.keys) do
        if not Core.get(id) then prefs.keys[id] = nil end
    end
    for tag in pairs(prefs.hiddenTags) do
        if not Core.tags[tag] then prefs.hiddenTags[tag] = nil end
    end
    for tag in pairs(prefs.tagKeys) do
        if not Core.tags[tag] then prefs.tagKeys[tag] = nil end
    end

    -- Same rule for the scene prefs, read off the front of the path: a pref whose scenario or state
    -- is gone is dropped, so RENAMING one orphans its prefs rather than silently applying them to
    -- whatever inherited the name. Only the scenario and state are checked — the tail names an entry
    -- in a state's menu list, and a config that drops one just leaves a pref that matches nothing.
    local function sceneAlive(path)
        local id, stateId = path:match("^([^>]+)>([^>]+)")
        if not id then return false end
        local s = Core.get(id)
        return (s and s.states and s.states[stateId]) and true or false
    end

    for path in pairs(prefs.sceneHidden) do
        if not sceneAlive(path) then prefs.sceneHidden[path] = nil end
    end
    for path in pairs(prefs.sceneKeys) do
        if not sceneAlive(path) then prefs.sceneKeys[path] = nil end
    end
end

local function savePrefs() kvp.encode(PREF_KEY, prefs) end

Menu.resetPrefs = function()
    prefs = emptyPrefs()
    savePrefs()
    log.info("anims: menu preferences reset")
end

-- A nil key REMOVES the override, dropping the row back to whatever its config asked for. That's
-- the "undo" — there's no separate "clear", because a row with no key at all is already what you
-- get when the config didn't give it one.
Menu.hide     = function(id, on)   prefs.hidden[id] = on and true or nil        savePrefs() end
Menu.rekey    = function(id, key)  prefs.keys[id] = key                         savePrefs() end
Menu.hideTag  = function(tag, on)  prefs.hiddenTags[tag] = on and true or nil   savePrefs() end
Menu.rekeyTag = function(tag, key) prefs.tagKeys[tag] = key                      savePrefs() end
Menu.rekeyFav = function(id, key) prefs.favKeys[id] = key                        savePrefs() end

-- The in-scenario menu's overlay. `path` is the qualified name the row was built with, so one pair
-- of setters covers both its rows and its folders.
Menu.hideScene  = function(path, on)  prefs.sceneHidden[path] = on and true or nil  savePrefs() end
Menu.rekeyScene = function(path, key) prefs.sceneKeys[path] = key                   savePrefs() end

Menu.prefs    = function() return prefs end

-- Where the player dragged the menu to, as FRACTIONS of the viewport (x from the left edge, y from
-- the bottom) — not pixels, or moving to a different resolution would fling the menu off-screen.
--
-- Absent means "wherever the stylesheet says", which is how it stays a default rather than a value
-- copied into prefs on first run.
Menu.setPos = function(x, y)
    if type(x) ~= "number" or type(y) ~= "number" then return end
    -- The UI clamps to the screen as it drags; this is just a guard against a nonsense payload.
    if x < 0 or x > 1 or y < 0 or y > 1 then
        log.warn(("anims: menu position out of range (%s, %s)"):format(x, y))
        return
    end
    prefs.pos = { x = x, y = y }
    savePrefs()
end

Menu.resetPos = function()
    prefs.pos = nil
    savePrefs()
    log.info("anims: menu position reset")
end

Menu.isFavorite = function(id)
    for _, fav in ipairs(prefs.favorites) do
        if fav == id then return true end
    end
    return false
end

-- Starring APPENDS, so the auto-key a favourite gets is the next free digit and the ones already
-- there keep theirs. Unstarring drops its explicit key too — keeping it would mean a scenario you
-- re-star later silently reappears on an old key you've long forgotten setting.
Menu.favorite = function(id, on)
    if not Core.get(id) then return end

    for i, fav in ipairs(prefs.favorites) do
        if fav == id then
            if not on then
                table.remove(prefs.favorites, i)
                prefs.favKeys[id] = nil
                savePrefs()
            end
            return
        end
    end

    if on then
        prefs.favorites[#prefs.favorites + 1] = id
        savePrefs()
    end
end

-- Unknown names, wrong types and unknown themes are all REJECTED rather than stored. The settings
-- page is the only caller, so anything else arriving here is a bug — and a bad value persisted to
-- kvp outlives the bug, greeting the player again on every reconnect.
Menu.setting = function(name, value)
    local default = DEFAULT_SETTINGS[name]
    if default == nil then
        log.warn("anims: unknown menu setting '" .. tostring(name) .. "'")
        return
    end
    if type(value) ~= type(default) then
        log.warn(("anims: setting '%s' wants a %s, got %s"):format(name, type(default), type(value)))
        return
    end
    if ENUMS[name] and not ENUMS[name][value] then
        log.warn(("anims: '%s' is not a valid %s"):format(tostring(value), name))
        return
    end

    prefs.settings[name] = value
    savePrefs()
end

-- ===================== the root tree =====================

-- Which keys the PLAYER has claimed, per menu: parent node -> key -> the row that owns it.
--
-- This has to be worked out before anything is added to the trie, because the row that LOSES a key
-- is often added before the row that wins it. da_trie hard-errors on a duplicate key and rejects the
-- later row — correct for a config bug, wrong for a player's rekey, which must never be able to
-- error. So the loser is stripped of its key here, before the trie ever sees a collision.
--
-- Losing a key is not losing the row: an unkeyed row still renders, still arrows to, still clicks.
local function claimedKeys()
    local claims = {}

    local function claim(parent, key, owner)
        if not key then return end
        claims[parent] = claims[parent] or {}
        if claims[parent][key] and claims[parent][key] ~= owner then
            -- Two of the player's OWN rekeys colliding. First one wins; the second is a pref they
            -- can only have set by rekeying twice, so say so rather than silently dropping it.
            log.warn(("anims: '%s' and '%s' are both rekeyed to '%s' in the same menu — '%s' keeps it")
                :format(claims[parent][key], owner, key, claims[parent][key]))
            return
        end
        claims[parent][key] = owner
    end

    for tag, key in pairs(prefs.tagKeys) do
        local cfg = Core.tags[tag]
        claim(cfg and cfg.parent or ROOT, key, tag)
    end

    for id, key in pairs(prefs.keys) do
        local s = Core.get(id)
        -- A scenario can be placed in more than one folder, and the rekey follows it into each.
        for tag in pairs((s and s.menu) or {}) do
            claim(tag == "root" and ROOT or tag, key, id)
        end
    end

    return claims
end

-- Rebuilt from the registry each open, so a condition change (or a pref change) is reflected
-- without any cache to invalidate.
Menu.build = function()
    da_trie.clear(ROOT)
    da_trie.addRoot(ROOT, ROOT_LABEL)

    local claims = claimedKeys()

    -- The key a row actually gets: its rekey if it has one, its config key if nobody took it, and
    -- no key at all if a player claimed it for something else.
    local function keyFor(parent, name, prefKey, cfgKey)
        if prefKey then return prefKey end
        local owner = claims[parent] and claims[parent][cfgKey]
        if owner and owner ~= name then
            log.debug(("anims: '%s' loses key '%s' to the player's rekey of '%s' — cursor only")
                :format(name, cfgKey, owner))
            return nil
        end
        return cfgKey
    end

    local built = {}   -- tag -> true, once its folder (and its parents') exist in this build

    -- Create a tag's folder, and its parents' first. The tree comes from src/data/tag_cl.lua; a tag
    -- nobody declared still gets a folder at the root (with a warning) rather than silently
    -- swallowing every scenario under it.
    local function ensureTag(tag)
        if built[tag] then return true end
        -- Configure mode is the ONE build that keeps hidden entries: hiding is done by clicking a
        -- row, so a hidden row that vanished from the tree could never be clicked again to unhide.
        -- They come through marked (see Menu.send) and render struck out.
        if prefs.hiddenTags[tag] and not configure then return false end

        local cfg = Core.tags[tag]
        if not cfg then
            log.warn("anims: tag '" .. tag .. "' is not declared in the tag tree — " ..
                "hanging it off the root with key '" .. tag:sub(1, 1) .. "'")
            cfg = { key = tag:sub(1, 1), label = tag }
        end

        local parent = ROOT
        if cfg.parent then
            if not ensureTag(cfg.parent) then return false end
            parent = cfg.parent
        end

        da_trie.add(parent, tag, keyFor(parent, tag, prefs.tagKeys[tag], cfg.key),
            cfg.when and function() return Core.condition.check(Core.condition.gate(cfg.when)) end or nil,
            cfg.label or tag)
        built[tag] = true
        return true
    end

    for _, id in ipairs(Core.list()) do
        local s = Core.get(id)

        -- `menu = { stand = { key = "t" } }` — the tag names the folder, the key is the leaf's.
        local placement = s.menu
        -- Neither da_test's fixtures nor the anim editor's scratch scenario (re-registered on every
        -- edit) is content, and neither belongs on a player's menu.
        local isScratch = id:sub(1, 6) == "_test_" or id:sub(1, 6) == "_edit_"

        if placement and not isScratch and (configure or not prefs.hidden[id]) then
            for tag, opt in pairs(placement) do
                local parent = (tag == "root") and ROOT or tag
                local key = keyFor(parent, id, prefs.keys[id], opt.key)
                local play = function() Core.queue.play(id) end
                -- The condition gates the MENU. It's a warm cache read (ctime 250ms) — pressing X
                -- evicted and refetched, so the whole build is one sweep.
                local when = s.when and function() return Core.condition.check(s.when) end or nil

                if tag == "root" then
                    -- Hangs off the root itself rather than a folder — one keystroke, no drill-in.
                    -- `point` is the whole reason this exists.
                    da_trie.addOpt(ROOT, id, key, play, when, s.name)
                elseif ensureTag(tag) then
                    da_trie.addOpt(tag, id, key, play, when, s.name)
                end
            end
        end
    end

    -- ===== the player's own folder =====
    --
    -- Filled last, and from the FAVOURITES OVERLAY rather than from any config: no scenario declares
    -- itself into this folder, the player puts it there. It's declared in the tag tree like any
    -- other, so hiding and rekeying the folder itself come for free — and when it's empty, da_trie's
    -- pruning drops it, so a player who has starred nothing never sees it.
    --
    -- Keys are the position in the list, 1-9, so starring something gives it a key without asking.
    -- Past nine, a favourite is still there and still clickable, just without one — nine is what a
    -- number row holds, and silently wrapping to a letter would be a mystery keybind.
    -- Explicit rekeys claim their key first, in list order, so the auto-assign below can route
    -- around them. Two favourites rekeyed to the SAME key is the one collision the player can
    -- create here: first in the list keeps it, the other falls back to an auto key rather than
    -- hitting da_trie's duplicate check and being dropped from the menu.
    local owner = {}
    for _, id in ipairs(prefs.favorites) do
        local k = prefs.favKeys[id]
        if k and not owner[k] then owner[k] = id end
    end

    local nextDigit = 1
    local function autoKey(id)
        while nextDigit <= 9 and owner[tostring(nextDigit)] do nextDigit = nextDigit + 1 end
        if nextDigit > 9 then return nil end   -- past nine: no key, still clickable
        local k = tostring(nextDigit)
        owner[k] = id
        return k
    end

    for _, id in ipairs(prefs.favorites) do
        local s = Core.get(id)
        if s and (configure or not prefs.hidden[id]) and ensureTag(FAV_TAG) then
            local pref = prefs.favKeys[id]
            local key  = (pref and owner[pref] == id) and pref or autoKey(id)
            local when = s.when and function() return Core.condition.check(s.when) end or nil

            da_trie.addOpt(FAV_TAG, id, key, function() Core.queue.play(id) end, when, s.name)
        end
    end
end

-- Pick and build the tree to show: the in-scenario list if the run settles somewhere, the root
-- otherwise. `open()` and the debug/test export both go through this, so what a test asserts on is
-- literally what the player would see.
Menu.resolve = function()
    local run = Core.run.current
    local scenario, state = nil, nil
    if run then scenario, state = Core.queue.destination(run) end

    if scenario and state then
        -- Recorded BEFORE the build, because it's what the build keys its overlay off — and what a
        -- configure edit arriving from the UI is routed by.
        sceneBase = scenario.id .. ">" .. state.id
        return Menu.buildScenario(scenario, state)
    end
    sceneBase = nil
    Menu.build()
    return ROOT
end

-- The built tree, pruned: condition-filtered scenarios are gone, and a tag left with no surviving
-- children is gone with them.
Menu.tree = function()
    Core.condition.evict()
    return da_trie.get(Menu.resolve(), { prune = true })
end

-- The in-scenario list: fidgets and transitions in ONE list sharing ONE keyspace, with exit
-- auto-appended.
--
-- `scenario`/`state` are the run's DESTINATION (Queue.destination), not where it is this instant.
-- Open the menu mid-fidget and the current state has no menu at all — the player would land at the
-- root, a second before the run drops them back on the idle they came from. So the menu offers the
-- options they are about to have. The scenario is passed in too, because a transition settles in a
-- DIFFERENT scenario than the one currently running.
-- A menu entry may also be a FOLDER (`{ folder = "songs", key = "f", options = { ... } }`), nested
-- to any depth, sharing the trie the root menu already uses. Thirteen songs do not belong in the
-- same flat list as "Stand Up" — and grouping them is what upstream's `idle_song`/`idle_loop`
-- "idles" were actually for (see the registry's note).
Menu.buildScenario = function(scenario, state)
    da_trie.clear(IN)
    -- Titled with the scenario the player is PARKED in ("Sitting on a Chair"), which is the only
    -- title here that can't come from the tag tree — there's no tag involved, it's a live run.
    da_trie.addRoot(IN, scenario and scenario.name or ROOT_LABEL)

    -- Every row and folder below is NAMED by its path from here: "sit_chair>idle>songs>jolly". That
    -- name is the row's identity all the way out to the UI and back, so a hide or a rekey lands in
    -- the right scenario's prefs without anything having to map it. See the scene prefs above for
    -- why a bare fidget name can't be the identity.
    local base = scenario.id .. ">" .. state.id

    -- Who owns each key, worked out BEFORE the trie sees any of it — the same job claimedKeys() does
    -- for the root menu, and for the same reason: da_trie hard-errors on a duplicate key and drops
    -- the LATER row, which is correct for a config bug but never acceptable for a player's rekey.
    -- Only the player's rekeys claim here; a config key that collides is still the config's bug.
    local claims = {}
    local function walk(path, list)
        for _, opt in ipairs(list) do
            local name = path .. ">" .. (opt.folder or opt.fidget or opt.scenario)
            local pref = prefs.sceneKeys[name]
            if pref then
                claims[path] = claims[path] or {}
                local owner = claims[path][pref]
                if owner and owner ~= name then
                    log.warn(("anims: '%s' and '%s' are both rekeyed to '%s' in the same menu — '%s' keeps it")
                        :format(owner, name, pref, owner))
                else
                    claims[path][pref] = name
                end
            end
            if opt.folder then walk(name, opt.options or {}) end
        end
    end
    walk(base, (state and state.menu) or {})

    -- The key a row actually gets: its rekey if the claim survived, its config key if no rekey took
    -- that, and no key at all otherwise. Losing a key is not losing the row — an unkeyed row still
    -- renders, still arrows to, still clicks.
    local function keyFor(path, name, cfgKey)
        local pref = prefs.sceneKeys[name]
        if pref then
            -- `x` is reserved for Exit at the top of this menu. A rekey onto it loses rather than
            -- displacing the only way out of the scenario. Silent: the write side already refused it,
            -- so reaching here means a stale pref, not a player waiting for an answer.
            if path == base and pref == EXIT_KEY then return nil end
            if claims[path] and claims[path][pref] == name then return pref end
            return nil   -- an earlier rekey took it
        end
        local owner = claims[path] and claims[path][cfgKey]
        if owner and owner ~= name then
            log.debug(("anims: '%s' loses key '%s' to the player's rekey of '%s' — cursor only")
                :format(name, tostring(cfgKey), owner))
            return nil
        end
        return cfgKey
    end

    local function fill(node, path, list)
        for _, opt in ipairs(list) do
            local when = opt.when and function() return Core.condition.check(opt.when) end or nil
            local name = path .. ">" .. (opt.folder or opt.fidget or opt.scenario)

            -- Configure mode is the ONE build that keeps hidden entries: hiding is done by clicking a
            -- row, so a row that vanished from the tree could never be clicked again to unhide. They
            -- come through marked (see Menu.send) and render struck out.
            if configure or not prefs.sceneHidden[name] then
                if opt.folder then
                    da_trie.add(node, name, keyFor(path, name, opt.key), when, opt.label or opt.folder)
                    fill(name, name, opt.options or {})
                else
                    -- Explicit `fidget =` vs `scenario =`, never a bare id, so a fidget and a scenario
                    -- sharing a name can't silently collide.
                    local target     = opt.fidget or opt.scenario
                    local isScenario = opt.scenario ~= nil

                    da_trie.addOpt(node, name, keyFor(path, name, opt.key),
                        function()
                            if isScenario then
                                Core.queue.play(opt.scenario)
                            else
                                Core.queue.play(scenario.id, opt.fidget)
                            end
                        end,
                        when, opt.label or target)
                end
            end
        end
    end

    -- Exit is registered BEFORE the scenario's own rows, and that order is the whole point.
    --
    -- da_trie rejects the LATER of two rows sharing a key. Appended last, exit lost every collision:
    -- 27 fidget rows across lib/ were keyed "x", so in those scenarios the exit row simply never
    -- made it into the trie and the only way out was the cursor. Registered first, exit always wins,
    -- and a config that reaches for "x" gets a hard error at build time naming the culprit — which
    -- is how a reserved key should behave.
    --
    -- x is the RIGHT key to reserve: it's the one you tapped to open this menu.
    da_trie.addOpt(IN, "exit", EXIT_KEY, function() Core.queue.exit() end, nil, "Exit")

    fill(IN, base, (state and state.menu) or {})
    return IN
end

-- ===================== open / close =====================

-- Where the cursor lands when a cursor session opens: just under the menu's BOTTOM edge, hovering
-- nothing, with the whole list above it.
--
-- The bottom is the only edge that doesn't move. The menu is anchored bottom-left (`--anchor-left`,
-- `--anchor-bottom` in style.css) and grows UPWARD as it gains rows, so its top edge lands somewhere
-- different for every folder — which is why this used to be measured by the page after layout and
-- posted back. That worked, but you saw it work: the pointer appeared, then jumped.
--
-- Anchored to the bottom instead, the spot is a constant and can be set BEFORE the menu is drawn. No
-- measure, no round-trip, no jump — and the same spot every single time, which is the thing muscle
-- memory actually wants.
--
-- DEFAULT_POS mirrors the two CSS anchors (--anchor-left, --anchor-bottom) and must be kept in step
-- with them. Once the player drags the menu somewhere, `prefs.pos` replaces it and the cursor
-- follows — a park point bolted to the old corner would be worse than none.
local DEFAULT_POS = { x = 0.66, y = 0.12 }

local function cursorPark()
    local p = prefs.pos or DEFAULT_POS
    -- Just inside the left edge, and just BELOW the bottom one. Below, not inside: with hints off
    -- the last row sits ~10px from the bottom, and parking on a row would arm it.
    local x = math.min(math.max(p.x + 0.02, 0.0), 1.0)
    local y = math.min(math.max((1.0 - p.y) + 0.02, 0.0), 1.0)
    return x, y
end

local function applyFocus()
    if openWithCursor then
        SetNuiFocus(true, true)
        -- keepInput lets the game keep reading input underneath, which the plain cursor session
        -- needs (it opens on a HELD key and DisableAllControlActions eats the release). Configure
        -- is not a hold — it's a sit-down session where you TYPE the key you want a row to have, and
        -- those keystrokes must not also reach the game.
        SetNuiFocusKeepInput(not configure)
        SetCursorLocation(cursorPark())
    else
        SetNuiFocus(true, false)
        SetNuiFocusKeepInput(false)
    end
end

Menu.open = function(opts)
    opts = opts or {}
    openWithCursor = opts.cursor or false
    configure      = opts.configure or false

    -- A fresh fetch: the world moved since the last open. Everything downstream (every scenario's
    -- `when`, every menu row's) then reads the same 250ms-warm cache in one sweep.
    Core.condition.evict()

    currentTrie = Menu.resolve()

    da_mode.activate(MODE)
end

Menu.close = function() da_mode.deactivate(MODE) end

Menu.send = function(fresh)
    da_ui.send("anims_trie", {
        trie      = da_trie.get(currentTrie, { prune = true }),
        cursor    = openWithCursor,
        configure = configure,
        fresh     = fresh and true or false,
        -- Only configure mode ever sees a hidden row, and it needs to know WHICH rows those are to
        -- strike them out. Outside configure the build already dropped them, so there's nothing to
        -- mark and the map is dead weight.
        -- Whichever menu is on screen marks from its OWN namespace. The scene's rows and folders are
        -- named by path and share one table, so both slots get it.
        hidden    = configure and (sceneBase and prefs.sceneHidden or prefs.hidden) or nil,
        hiddenTags = configure and (sceneBase and prefs.sceneHidden or prefs.hiddenTags) or nil,
        -- The star next to each row in configure mode. A SET, not the ordered list — the UI only
        -- needs to know whether a row is starred, and the order is the build's business.
        --
        -- Never sent for the in-scenario menu, and its ABSENCE is what tells the UI not to offer a
        -- star at all: favouriting is for the root menu's scenarios. These rows are fidgets and
        -- transitions belonging to the run you're in — a "favourite" that only exists while you're
        -- sat in a chair isn't one, and it has nowhere to appear (the Favorites folder is built from
        -- scenario ids, which a fidget hasn't got).
        favorites = (configure and not sceneBase) and (function()
            local set = {}
            for _, id in ipairs(prefs.favorites) do set[id] = true end
            return set
        end)() or nil,
        -- Sent on EVERY open, not just configure: `hints` changes how the normal menu draws, and
        -- `pos` is where the menu IS.
        settings  = prefs.settings,
        pos       = prefs.pos,
    })
end

-- A cursor session keeps the game reading input underneath (keepInput), so it has to swallow that
-- input itself for as long as the menu is up. Two things depend on it: the menu may have opened on a
-- HELD X, whose release must not reach the game (X is INPUT_SWITCH_SHOULDER), and the mouse the
-- player is aiming at rows with would otherwise also be swinging the camera.
--
-- It hangs off the MODE, not off the keybind, so it covers every way in — tap, hold, or `/anims
-- menu --cursor` — rather than only the gesture that happened to start it. Which gesture that is
-- became a SETTING (`swapPress`), so the keybind is the wrong place to know about it.
local function runCursorSession()
    Citizen.CreateThread(function()
        while da_mode.isActive(MODE) do
            DisableAllControlActions(0)
            Citizen.Wait(0)
        end
    end)
end

da_mode.register({
    name        = MODE,
    priority    = 10,
    disableGame = true,
    onActivate  = function()
        applyFocus()
        -- Configure sets keepInput(false), so the game is already deaf and there's nothing to eat.
        if openWithCursor and not configure then runCursorSession() end
        Menu.send(true)
    end,
    onDeactivate = function()
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
        da_ui.send("anims_trie", { state = false })
        openWithCursor = false
        configure      = false
    end,
    onPrimary = function() applyFocus() end,
})

-- ===================== NUI =====================

da_ui.events({
    -- Drill into a submenu: re-render at that node, keep the menu open.
    ["anims_menu"] = function(d)
        currentTrie = d.menu
        Menu.send(false)
    end,

    ["anims_option"] = function(d)
        Menu.close()
        da_trie.run(d.menu, d.option)
    end,

    ["anims_close"] = function() Menu.close() end,

    -- Configure mode affordances. Each one writes a pref, REBUILDS (the overlay is applied during
    -- the build, so a rekey that displaces another row only shows up once the tree is rebuilt), and
    -- re-renders. `key = nil` on a rekey means "drop my override", not "no key".
    -- `Menu.resolve()`, never `Menu.build()`: build() only ever rebuilds the ROOT tree, so an edit
    -- made from the in-scenario menu wrote its pref and then re-sent the untouched scenario trie —
    -- which is exactly why a hide showed as struck-out and changed nothing, and a rekey didn't take.
    -- resolve() rebuilds whichever tree is on screen. currentTrie is left alone: it may be a folder
    -- inside that tree, and the rebuild re-creates it.
    ["anims_hide"] = function(d)
        if sceneBase then Menu.hideScene(d.id, d.on) else Menu.hide(d.id, d.on) end
        Menu.resolve() Menu.send(false)
    end,
    ["anims_hideTag"] = function(d)
        if sceneBase then Menu.hideScene(d.tag, d.on) else Menu.hideTag(d.tag, d.on) end
        Menu.resolve() Menu.send(false)
    end,
    -- A rekey means "this key, in THIS folder". The same scenario sits in its home tag and in
    -- Favorites, and giving it "2" in Favorites must not move it to "2" under Stand — so which menu
    -- the row was rekeyed from decides which namespace the key lands in.
    ["anims_rekey"] = function(d)
        if sceneBase then
            -- `x` opens this menu and Exit owns it. Refused at the WRITE, so it never persists and
            -- the re-render puts the old key straight back.
            if d.menu == IN and d.key == EXIT_KEY then
                log.warn("anims: 'x' is reserved for Exit — pick another key")
            else
                Menu.rekeyScene(d.id, d.key)
            end
        elseif d.menu == FAV_TAG then Menu.rekeyFav(d.id, d.key)
        else Menu.rekey(d.id, d.key) end
        Menu.resolve() Menu.send(false)
    end,
    ["anims_rekeyTag"] = function(d)
        if sceneBase then Menu.rekeyScene(d.tag, d.key) else Menu.rekeyTag(d.tag, d.key) end
        Menu.resolve() Menu.send(false)
    end,

    ["anims_favorite"] = function(d) Menu.favorite(d.id, d.on) Menu.resolve() Menu.send(false) end,

    -- The settings page. No rebuild: a setting changes how the menu BEHAVES, not what's in it.
    ["anims_setting"] = function(d) Menu.setting(d.name, d.value) Menu.send(false) end,

    -- Dragged to a new home, or right-clicked back to the default one. No re-send either way: the
    -- page has already moved itself, and echoing the position back would only fight the drag.
    ["anims_pos"] = function(d)
        if d.reset then Menu.resetPos() else Menu.setPos(d.x, d.y) end
    end,
})

-- ===================== input =====================

-- X lives on the baseline Game keymap, so any `disableGame` mode suppresses it.
--
-- The map addGameKey takes is keyed BY EVENT NAME — { justPressed = fn, justReleased = fn } — not
-- the flat { key, event, fn } shape the controller uses internally; addGameKey expands it into that
-- itself. A map carrying neither pressed/justPressed/released/justReleased is rejected outright.
--
-- `modifiers` is a map of modifier -> REQUIRED STATE, and an absent modifier is UNCONSTRAINED, not
-- "must be up". So the binding spells out `alt = false`: without it, the ALT+X configure binding
-- below would fire this one too.
--
-- Both gestures hang off ONE justPressed. trackShortPress fires on release inside the window,
-- trackLongPress fires when the window elapses with the key still down — so a press resolves to
-- exactly one of them.
local MENU_KEY = "x"
local PRESS_MS = 150

-- Which gesture opens which menu. Read at PRESS time, not at bind time, so flipping a setting takes
-- effect on the next press rather than the next restart.
local function cursorOnTap()  return prefs.settings.swapPress == true end
local function cursorOnHold() return not cursorOnTap() end

-- Long press OFF: X has one gesture and no deadline. Hold it as long as you like; the menu opens
-- when you LET GO, and it's always the tap menu.
--
-- da_control.trackShortPress can't express this — it gives up once its window elapses, which is the
-- whole point of it. Here there is no window, so the release is waited for directly. isPressed reads
-- the disabled control state too, so a key held while some other mode suppresses input is still seen.
local function openOnRelease()
    Citizen.CreateThread(function()
        while da_control.isPressed({ MENU_KEY })[MENU_KEY] do Citizen.Wait(0) end
        Menu.open({ cursor = cursorOnTap() })
    end)
end

local function bindKeys()
    -- Which gesture is the keyboard menu and which the cursor menu is the `swapPress` setting, and
    -- whether there are two gestures at all is `longPress`. The code here doesn't decide either — it
    -- asks, on every press.
    da_mode.addGameKey(MENU_KEY, {
        modifiers   = { alt = false },
        justPressed = function()
            if not prefs.settings.longPress then return openOnRelease() end

            da_control.trackShortPress(MENU_KEY, function()
                Menu.open({ cursor = cursorOnTap() })
            end, PRESS_MS)

            da_control.trackLongPress(MENU_KEY, function()
                Menu.open({ cursor = cursorOnHold() })
            end, PRESS_MS)
        end,
    })

    -- ALT + X: the same menu in CONFIGURE mode — star a row, hide it, retype its key, open Settings.
    -- A TAP, not a hold: ALT+X is already a deliberate two-key chord, and nothing else is bound to
    -- it, so there's no second gesture for a hold to disambiguate from. Always a cursor session
    -- regardless of swapPress — configure is click-driven by nature.
    da_mode.addGameKey(MENU_KEY, {
        modifiers   = { alt = true },
        justPressed = function()
            Menu.open({ cursor = true, configure = true })
        end,
    })
end

-- da_xanims is retired, so X is unconditionally ours — the `anims_keys` convar that used to gate
-- this is gone. Keep it gated only if you bring da_xanims back up alongside; two resources binding
-- the same game key both fire.
Citizen.CreateThread(function()
    loadPrefs()
    bindKeys()
    log.info("anims: menu bound to '" .. MENU_KEY .. "' — tap for keyboard, hold for cursor")
end)

AddEventHandler("onResourceStop", function(res)
    if res == GetCurrentResourceName() then da_mode.deactivate(MODE) end
end)
