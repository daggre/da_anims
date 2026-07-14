-- Conditions (issue 06).
--
-- ONE batch, id "anims", behind da_lib's local da_condition engine. Local on purpose: the shared
-- cross-resource controller benchmarked 7-10x slower and per-condition funcrefs ~25ms/fetch. Do
-- not revisit (see [[condition-engine]] / the da_lib header).
--
-- Config sites call nothing. They declare `when = { hasBanjo = true }` and the engine calls
-- da_condition.check. `da_condition.allow` is the wildcard.
--
-- Core knows nothing about farming or ranching. Plugins append their own keywords with
-- da_anims.conditions({ name = fn }) — the farming/ranching vocabulary lives with the plugin
-- that owns it. `interact*` keywords arrive with da_interact in Phase 2; until then they are
-- simply absent and interact-gated scenarios don't appear, which is the honest version of
-- today's state (they all silently evaluate false in da_xanims right now).
local Core = AnimsCore

local BATCH = "anims"
local CTIME = 250   -- ms. Press X evicts + fetches fresh; the menu build on release is a cache read.

-- Items the configs ask about. One API.hasItems call per compute, not one per keyword.
local ITEMS = {
    "apple", "pear", "bread", "cannabis", "cigar", "cigarette", "rolledcigarette", "canteen",
    "finetobacco", "goldpan", "matchbook", "pitchfork", "pipe", "pipetobacco", "rake", "shovel",
    "spade", "nails", "splitrail", "oyster", "clam", "guitar", "banjo", "attach_back_guitar",

    -- The bar. `hasBottle` and `hasShot` are composites over these (da_anims/lib/bar.lua) — one
    -- API.hasItems call covers the lot, so a long list costs nothing per keyword.
    "beer", "cola", "gingerale", "sarsparilla",
    "absinthe", "bourbon", "brandy", "bumbo", "cognac", "gin", "rum", "scotch", "spicedrum",
    "tequila", "vodka", "whiskey",
    "champagnebottle", "mead", "winebottle",
    "absintheshot", "bourbonshot", "brandyshot", "cognacshot", "ginshot", "rumshot", "scotchshot",
    "tequilashot", "vodkashot", "whiskeyshot",
}

-- API.hasItems is keyed BY ITEM NAME, and it reads the KEYS of what you hand it
-- (`for itemName in pairs(items)`). Passing the array above meant it saw the keys 1..24 and
-- answered about items called "1".."24" — so every `has_*` keyword was FALSE forever, under the
-- Default adapter (which reports "you have everything") as much as under a real inventory. Nothing
-- item-gated could reach the menu, and nothing said why. Hand it the name-keyed set.
local ITEM_SET = {}
for _, name in ipairs(ITEMS) do ITEM_SET[name] = {} end

-- Extra keywords contributed by plugins: name -> fn(ctx) -> value. `ctx` is the gathered
-- per-compute snapshot below, so a plugin keyword costs no extra natives.
local extra = {}

-- Every keyword the batch can answer. da_condition needs the full name list up front, and the
-- registry validates `when` keys against it — a typo'd condition name is a registration error,
-- not a silently-false scenario.
local names = {}
local function declare(name)
    names[#names + 1] = name
end

local CORE_NAMES = {
    "isDead", "isMale", "inWater", "isSwimming", "onMount", "isRunning", "isSprinting",
    "isMountSprinting", "isAiming", "isAnimal", "isCrouched", "isOnFoot",
    "hasPrimaryWeapon", "hasSecondaryWeapon", "hasWeapon",
    -- What KIND of weapon is in the primary hand. A knife-cleaning scenario and a rifle-inspection
    -- scenario are different animations, so the menu has to be able to ask.
    "hasPrimaryKnife", "hasPrimaryHammer", "hasPrimaryRevolver", "hasPrimaryPistol",
    "hasPrimaryShortarm", "hasPrimaryLongarm", "hasAttachPointRightHip",
}
for _, n in ipairs(CORE_NAMES) do declare(n) end

-- The categories, DERIVED from da_lib's weapon groups. da_xanims carried 250 lines of hand-listed
-- weapon hashes (`WeaponModels.Knives`, `.Longarms`, …) that went stale every time a weapon was
-- added; issue 06 deletes them and re-derives from `dat.weapon`, which is the list the rest of the
-- codebase already maintains.
--
-- Two categories can't come from a group alone and say so out loud:
--   knives  are a SUBSET of group_melee (a machete and a torch are melee too), matched by name
--   hip     is CURATED — what a ped actually wears on the right hip is a sidearm: a revolver, a
--           pistol, or the sawed-off
local LONGARM_GROUPS = {
    [`group_repeater`] = true, [`group_rifle`] = true,
    [`group_sniper`]   = true, [`group_shotgun`] = true,
}

local function weaponGroup(hash)
    local w = dat.lookup.weapon[hash]
    return w and w.group or nil
end

local function weaponName(hash)
    local w = dat.lookup.weapon[hash]
    return w and w.name or nil
end

local function isSidearm(hash)
    local g = weaponGroup(hash)
    return g == `group_revolver` or g == `group_pistol` or weaponName(hash) == "shotgun_sawedoff"
end
for _, item in ipairs(ITEMS) do declare("has_" .. item) end

-- ===================== the interact keywords (Phase 2, da_interact) =====================
--
-- PHASE ONE of the two-phase target check. This gates the MENU: `interactWaterTrough` answers "is
-- there a trough within reach", cheaply, so the scenario appears. It does NOT resolve WHICH trough
-- — the player can open the menu, walk three metres, and then pick the option. The `lookup` row at
-- t=0 does that, at fire time, and it is the authoritative one. Two mechanisms, deliberately.
--
-- These were all DEAD in da_xanims: `GetInteractData()` returns the commented-out zone system's
-- empty tables, so `pickupRake`, `canFarmRake`, `interactWaterTrough`, `turnInBale` and the rest
-- have evaluated FALSE in production the entire time. The scenarios were only ever reachable
-- because da_xinteracts fired `queueAnim` directly, bypassing the check. That's the wart this
-- fixes: one registry, and the dot and the menu entry cannot disagree about whether a trough is
-- there.
--
-- The names come from the vocabulary DATA, not from what happens to be registered — a scenario
-- gated on a trough is valid before any trough exists (it just won't show).
for _, kw in ipairs(dat.interact.keywords()) do declare(kw) end

-- `canFarmX` = the ground admits X, AND you haven't already cleared it. Derived, not registered:
-- the registry knows about the crop, `isInClearedVeg` is a world-state read.
local FARM_TYPES = dat.interact.types.farm
for _, t in ipairs(FARM_TYPES) do declare("canFarm" .. t) end
declare("isInClearedVeg")

-- Gather once per compute; every keyword reads this snapshot.
local function gather()
    local ped = PlayerPedId()
    local d = {
        ped   = ped,
        model = GetEntityModel(ped),
        mount = GetMount(ped),
        items = {},
    }
    d.hasWeap0, d.weap0 = GetCurrentPedWeapon(ped, true, 0)
    d.hasWeap1, d.weap1 = GetCurrentPedWeapon(ped, true, 1)
    _, d.weap2          = GetCurrentPedWeapon(ped, true, 2)   -- the right hip

    -- API.hasItems returns a table keyed by item name; an absent item is an empty table.
    local items = API and API.hasItems and API.hasItems(ITEM_SET)
    if items then
        for name, data in pairs(items) do
            if next(data) ~= nil then d.items[name] = data end
        end
    end
    return d
end

local function computeCore(d, out)
    local ped = d.ped
    out.isDead           = IsEntityDead(ped) == 1
    out.isMale           = IsPedMale(ped) == 1
    out.inWater          = IsEntityInWater(ped) == 1
    out.isSwimming       = IsPedSwimming(ped) == 1
    out.onMount          = IsPedOnMount(ped) == 1
    out.isRunning        = IsPedRunning(ped) == 1
    out.isSprinting      = IsPedSprinting(ped) == 1
    out.isMountSprinting = IsPedSprinting(d.mount) == 1
    out.isAiming         = IsPlayerFreeAiming(PlayerId()) == 1
    out.isAnimal         = Citizen.InvokeNative(0x9A100F1CF4546629, ped) == 1
    -- There is no IsPedDucking in RDR3 — it's an unnamed native. Calling the GTA name nil'd the
    -- WHOLE batch, and because the timeline pcalls each row, every `when` check silently failed
    -- open-ended instead of loudly.
    out.isCrouched       = Citizen.InvokeNative(0xD5FE956C70FF370B, ped) == true
    out.isOnFoot         = IsPedOnFoot(ped) == 1

    out.hasPrimaryWeapon   = (d.hasWeap0 and d.weap0 ~= `weapon_unarmed`) or false
    out.hasSecondaryWeapon = (d.hasWeap1 and d.weap1 ~= `weapon_unarmed`) or false
    out.hasWeapon          = out.hasPrimaryWeapon or out.hasSecondaryWeapon

    local primary = out.hasPrimaryWeapon and d.weap0 or nil
    local group   = primary and weaponGroup(primary) or nil
    local name    = primary and weaponName(primary) or nil

    out.hasPrimaryKnife    = (name ~= nil and name:find("^melee_knife") ~= nil)
    out.hasPrimaryHammer   = (name == "melee_hammer")
    out.hasPrimaryRevolver = (group == `group_revolver`)
    out.hasPrimaryPistol   = (group == `group_pistol`)
    out.hasPrimaryShortarm = out.hasPrimaryRevolver or out.hasPrimaryPistol
    out.hasPrimaryLongarm  = (group ~= nil and LONGARM_GROUPS[group] == true)

    -- Slot 2 is the right hip. Not "do I own a revolver" — "is one hanging there to be drawn".
    out.hasAttachPointRightHip = (d.weap2 ~= nil and isSidearm(d.weap2)) or false

    for _, item in ipairs(ITEMS) do
        out["has_" .. item] = d.items[item] ~= nil
    end
end

-- The interact half of the batch. ONE export hop for the whole nearby set — not one per keyword,
-- which is the funcref design the condition benchmark killed at ~25ms a fetch.
--
-- Every keyword in the vocabulary is written, true or false. An ABSENT keyword and a false one are
-- very different to a `when` check, and "false because no trough is near" must not be spelled the
-- same way as "false because the whole batch errored".
local function computeInteract(out)
    for _, kw in ipairs(dat.interact.keywords()) do out[kw] = false end

    local ok, near = pcall(function() return da_interact.nearby() end)
    if ok and near then
        for kw in pairs(near) do out[kw] = true end
    elseif not ok then
        log.error("anims: da_interact.nearby() failed: " .. tostring(near))
    end

    -- `isInClearedVeg` belongs to da_farming, and da_farming need not be running.
    --
    -- GetResourceState, NOT da_util.dependsOn: `dependsOn` reaches for the `lazy` global, which
    -- lives in a da_lib SHARED script this resource doesn't include — and because the whole batch
    -- is one compute, that nil global didn't fail one keyword, it nil'd EVERY `when` in the
    -- resource. Exactly the failure mode the `conditions` test case exists to catch.
    out.isInClearedVeg = false
    if GetResourceState("da_farming") == "started" then
        local okv, v = pcall(function() return exports.da_farming:IsInClearedVeg() end)
        out.isInClearedVeg = (okv and v) and true or false
    end

    -- The ground admits the tool AND you haven't already cleared it.
    for _, t in ipairs(FARM_TYPES) do
        out["canFarm" .. t] = out[dat.interact.keyword("farm", t)] and not out.isInClearedVeg
    end
end

-- How many times the batch actually recomputed, and what the last one cost. `ctime` is only
-- defensible against numbers: the window has to be long enough that ONE menu open (evict, then a
-- `when` check for every scenario, tag and menu row) runs on ONE snapshot, and short enough that
-- the snapshot is still true. See the `condTiming` case in the `anims` suite.
local stats = { computes = 0, lastMs = 0 }
Core.condStats = function() return { computes = stats.computes, lastMs = stats.lastMs, ctime = CTIME } end
Core.condStatsReset = function() stats.computes = 0 end

local function compute(_miss)
        local t0 = GetGameTimer()
        stats.computes = stats.computes + 1

        -- Compute the whole batch, not just the misses: the natives are cheap next to the
        -- bookkeeping, and every keyword shares one gather().
        local d = gather()
        local out = {}
        computeCore(d, out)

        -- hasProp.<name> — straight off the entity registry (issue 05), so "flick away the
        -- cigarette" is `when = { ["hasProp.cigarette"] = true }` and simply isn't in the menu
        -- when you aren't holding one.
        for _, name in ipairs(Core.entity.propNames()) do
            out["hasProp." .. name] = true
        end

        computeInteract(out)

        for name, fn in pairs(extra) do
            local ok, v = pcall(fn, d)
            if ok then
                out[name] = v
            else
                log.error("anims: condition '" .. name .. "' errored: " .. tostring(v))
                out[name] = false
            end
        end

        stats.lastMs = GetGameTimer() - t0
        return out
end

local function install()
    da_condition.register(BATCH, { ctime = CTIME, names = names, compute = compute })
end
install()

-- ===================== the default-deny list =====================
--
-- A scenario that says nothing about `onMount` must still not fire while mounted. da_xanims did
-- this with `Conditions.Default`, a table merged UNDER every check — and every config in the base
-- lib is written against it, which is why `talk` and `greet` say `onMount = allow` (the wildcard)
-- on scenarios that DO work in the saddle. Without the list those two words mean nothing and every
-- standing scenario shows up on horseback.
--
-- It applies to the SCENARIO GATE only — not to a state, a menu entry, or a timeline row. A row's
-- `when = { isMale = false }` inside a horseback scenario must not inherit `onMount = false` and
-- silently never fire; the gate already decided you're allowed to be here.
local DEFAULT_DENY = {
    onMount          = false,
    isAnimal         = false,
    isSwimming       = false,
    isAiming         = false,
    isSprinting      = false,
    isMountSprinting = false,
    hasWeapon        = false,
    hasPrimaryWeapon = false,
    hasSecondaryWeapon = false,
}

Core.condition = {}

-- The scenario's `when`, laid over the deny list. A key the config states — including
-- `allow` — WINS. Materialized once at registration, so `/anims cond` and the menu both see the
-- real gate rather than a hidden merge happening at check time.
Core.condition.gate = function(when)
    local gate = {}
    for name, want in pairs(DEFAULT_DENY) do gate[name] = want end
    for name, want in pairs(when or {}) do gate[name] = want end
    return gate
end

Core.condition.fetch = function() return da_condition.fetch(BATCH) end
Core.condition.evict = function() da_condition.evict(BATCH) end
Core.condition.check = function(list) return da_condition.eval(BATCH, list) end
Core.condition.names = function() return names end

-- A `when` key must be a keyword we can actually answer, or the scenario silently never fires.
Core.condition.known = function(name)
    if name:find("^hasProp%.") then return true end   -- registry-derived, name is author-chosen
    for _, n in ipairs(names) do
        if n == name then return true end
    end
    return false
end

-- Plugins append keywords. Also used by `requires = "da_resource"` on a scenario, which compiles
-- to a condition rather than a file-presence question (everything ships together now).
Core.condition.add = function(defs)
    for name, fn in pairs(defs) do
        if extra[name] or Core.condition.known(name) then
            log.error("anims: condition '" .. name .. "' is already registered")
        else
            extra[name] = fn
            declare(name)
        end
    end
    install()   -- re-register so da_condition sees the widened name list
end
