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

-- ===================== preferences =====================

-- Stored in da_lib kvp, client-side: no framework dependency and no round-trip. The honest
-- trade-off is that prefs are PER-MACHINE — a different PC gets defaults.
local prefs = { hidden = {}, keys = {}, hiddenTags = {} }

local function loadPrefs()
    local saved = kvp.decode(PREF_KEY)
    if type(saved) ~= "table" then return end
    prefs.hidden     = saved.hidden     or {}
    prefs.keys       = saved.keys       or {}
    prefs.hiddenTags = saved.hiddenTags or {}

    -- Pruned on load: a pref for a scenario that no longer exists is dropped, so RENAMING a
    -- scenario orphans the pref instead of silently hiding the wrong thing.
    for id in pairs(prefs.hidden) do
        if not Core.get(id) then prefs.hidden[id] = nil end
    end
    for id in pairs(prefs.keys) do
        if not Core.get(id) then prefs.keys[id] = nil end
    end
end

local function savePrefs() kvp.encode(PREF_KEY, prefs) end

Menu.resetPrefs = function()
    prefs = { hidden = {}, keys = {}, hiddenTags = {} }
    savePrefs()
    log.info("anims: menu preferences reset")
end

Menu.hide   = function(id, on) prefs.hidden[id] = on and true or nil savePrefs() end
Menu.rekey  = function(id, key) prefs.keys[id] = key savePrefs() end
Menu.hideTag = function(tag, on) prefs.hiddenTags[tag] = on and true or nil savePrefs() end
Menu.prefs  = function() return prefs end

-- ===================== the root tree =====================

-- Rebuilt from the registry each open, so a condition change (or a pref change) is reflected
-- without any cache to invalidate.
Menu.build = function()
    da_trie.clear(ROOT)
    da_trie.addRoot(ROOT, ROOT_LABEL)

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

        da_trie.add(parent, tag, cfg.key,
            cfg.when and function() return Core.condition.check(Core.condition.gate(cfg.when)) end or nil,
            cfg.label or tag)
        built[tag] = true
        return true
    end

    for _, id in ipairs(Core.list()) do
        local s = Core.get(id)

        -- `menu = { stand = { key = "t" } }` — the tag names the folder, the key is the leaf's.
        local placement = s.menu
        local isTest = id:sub(1, 6) == "_test_"

        if placement and not isTest and (configure or not prefs.hidden[id]) then
            for tag, opt in pairs(placement) do
                -- A player's rekey WINS over the config key. It can't hard-error: the displaced
                -- scenario simply loses its key and stays reachable by cursor.
                local key = prefs.keys[id] or opt.key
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
end

-- Pick and build the tree to show: the in-scenario list if the run settles somewhere, the root
-- otherwise. `open()` and the debug/test export both go through this, so what a test asserts on is
-- literally what the player would see.
Menu.resolve = function()
    local run = Core.run.current
    local scenario, state = nil, nil
    if run then scenario, state = Core.queue.destination(run) end

    if scenario and state then return Menu.buildScenario(scenario, state) end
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
    local IN = "animsScenario"
    da_trie.clear(IN)
    -- Titled with the scenario the player is PARKED in ("Sitting on a Chair"), which is the only
    -- title here that can't come from the tag tree — there's no tag involved, it's a live run.
    da_trie.addRoot(IN, scenario and scenario.name or ROOT_LABEL)

    local function fill(node, list)
        for _, opt in ipairs(list) do
            local when = opt.when and function() return Core.condition.check(opt.when) end or nil

            if opt.folder then
                -- Trie nodes are keyed by name globally, so a folder's node name is qualified by
                -- its parent — two scenarios may both offer a "songs" folder.
                local child = node .. ">" .. opt.folder
                da_trie.add(node, child, opt.key, when, opt.label or opt.folder)
                fill(child, opt.options or {})
            else
                -- Explicit `fidget =` vs `scenario =`, never a bare id, so a fidget and a scenario
                -- sharing a name can't silently collide.
                local target     = opt.fidget or opt.scenario
                local isScenario = opt.scenario ~= nil

                da_trie.addOpt(node, target, opt.key,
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

    fill(IN, (state and state.menu) or {})
    return IN
end

-- ===================== open / close =====================

-- Where the cursor lands when a cursor session opens.
--
-- It has to be the MENU's corner of the screen, not the middle of it — but the menu's top edge
-- depends on how many rows it has, and the only thing that knows that is the page, after layout. So
-- this is just a coarse "over by the menu" so the pointer doesn't flash across the screen; the UI
-- measures the real spot and posts `anims_cursor` back on the same frame it renders.
local CURSOR_PARK = { x = 0.82, y = 0.62 }

local function applyFocus()
    if openWithCursor then
        SetNuiFocus(true, true)
        SetNuiFocusKeepInput(true)
        SetCursorLocation(CURSOR_PARK.x, CURSOR_PARK.y)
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
        hidden    = configure and prefs.hidden or nil,
        hiddenTags = configure and prefs.hiddenTags or nil,
    })
end

da_mode.register({
    name        = MODE,
    priority    = 10,
    disableGame = true,
    onActivate  = function()
        applyFocus()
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

    -- The UI measured the rendered menu and is telling us where to park the pointer: just above the
    -- first row, hovering nothing. Only a cursor session has a pointer to place.
    ["anims_cursor"] = function(d)
        if not openWithCursor or not d.x or not d.y then return end
        -- +0.0: Lua 5.4 keeps 0 and 1 as INTEGERS, and the native wants floats.
        SetCursorLocation(d.x + 0.0, d.y + 0.0)
    end,

    -- Configure mode affordances.
    ["anims_hide"]  = function(d) Menu.hide(d.id, d.on) Menu.build() Menu.send(false) end,
    ["anims_rekey"] = function(d) Menu.rekey(d.id, d.key) Menu.build() Menu.send(false) end,
    ["anims_hideTag"] = function(d) Menu.hideTag(d.tag, d.on) Menu.build() Menu.send(false) end,
})

-- ===================== input =====================

-- X lives on the baseline Game keymap, so any `disableGame` mode suppresses it.
--
-- The map addGameKey takes is keyed BY EVENT NAME — { justPressed = fn, justReleased = fn } — not
-- the flat { key, event, fn } shape the controller uses internally; addGameKey expands it into that
-- itself. A map carrying neither pressed/justPressed/released/justReleased is rejected outright.
--
-- `modifiers` is a map of modifier -> REQUIRED STATE, and an absent modifier is UNCONSTRAINED, not
-- "must be up". So the binding spells out `alt = false`: ALT is da_xinteracts' key (it long-presses
-- LALT to raise the interact dots), and without the constraint an ALT hold meant to reach the
-- interacts would open the anims menu underneath them.
--
-- Both gestures hang off ONE justPressed. trackShortPress fires on release inside the window,
-- trackLongPress fires when the window elapses with the key still down — so a press resolves to
-- exactly one of them.
local MENU_KEY = "x"
local PRESS_MS = 150

-- The hold OPENS the cursor menu; it does not hold it open. Releasing X leaves the menu up and you
-- CLICK what you want — release-to-fire made every glance at the menu a commitment, and the only
-- way to back out was to find a patch of screen with no row under it.
--
-- So the session just suppresses game input for as long as the menu is up. The player is holding X
-- when it opens and will let go a moment later, and that release must not reach the game (X is
-- INPUT_SWITCH_SHOULDER) — DisableAllControlActions eats it. Escape or a click off the menu closes.
local function runCursorSession()
    Citizen.CreateThread(function()
        while da_mode.isActive(MODE) do
            DisableAllControlActions(0)
            Citizen.Wait(0)
        end
    end)
end

local function bindKeys()
    da_mode.addGameKey(MENU_KEY, {
        modifiers   = { alt = false },
        justPressed = function()
            -- Tap: keyboard menu. Keys select, arrows move, Enter fires, Escape closes.
            da_control.trackShortPress(MENU_KEY, function()
                Menu.open({ cursor = false })
            end, PRESS_MS)

            -- Hold: cursor menu. Hover moves the highlight, releasing X fires what's under it.
            da_control.trackLongPress(MENU_KEY, function()
                Menu.open({ cursor = true })
                runCursorSession()
            end, PRESS_MS)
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
