-- Weapon inspection, gun tricks, tracking. Tier 3 of the port (issue 10).
--
-- This is the file that made the weapon-CATEGORY keywords real. da_xanims answered "is that a
-- longarm?" from 250 lines of hand-listed weapon hashes that went stale every time a weapon was
-- added; issue 06 deletes them and derives the categories from `dat.weapon`'s groups instead
-- (see condition_cl_ctl). `hasPrimaryRevolver`, `hasPrimaryLongarm`, `hasPrimaryKnife` are the
-- gates below, and they cost nothing to keep true.
--
-- ===================== the fission =====================
--
-- Every inspection scenario upstream has TWO idles:
--
--   idle_a        base_idle_pose   you hold the gun still
--   idle_exhibit  base_sweep       you turn it over, looking at it   <- also a loop, also parked in
--
-- and one key toggles between them. Two idles in one scenario is exactly what the rework outlawed:
-- `UpdateCurrentIdle` picked which one a fidget returned to with `next(animLib.idles)` — an
-- ARBITRARY hash key. So each pair FISSIONS into two sibling scenarios joined by a transition, per
-- the PRD. The `_sweep` siblings carry no `menu`: you don't pick "the sweeping version of examining
-- a revolver" out of a folder, you're already examining one and you start turning it over.
--
-- Four families (revolver, pistol, longarm male, longarm female) × the same five or seven
-- scenarios. It's one machine with different dicts, so it's built once, below.

local INSPECT = "weapon"   -- the menu folder

-- One inspection family: pose <-> sweep, plus clean and aim (each of which is its own pose/sweep
-- pair), plus the longarms' "flipped" grip. Every edge is a transition state declared on the source
-- — the directed graph from the PRD, generated rather than typed out sixteen times.
local function inspectionFamily(prefix, dict, when, opts)
    opts = opts or {}
    local flip = opts.flip

    local LOCO      = Flag.DontSuppressLoco
    local LOCO_LOOP = Flag.LoopLoco

    -- `mode` is one of the four grips. Each one is a pose scenario and a sweep scenario.
    --   pose:  <anim>_idle_pose   sweep: <anim>_sweep   bridge out: <anim>_exit
    local function ids(mode) return prefix .. "_" .. mode, prefix .. "_" .. mode .. "_sweep" end

    -- The menu offered from any of this family's idles: the other grips, and the toggle to the
    -- pose/sweep twin of the one you're in.
    local function crossMenu(mode, twin)
        local menu = {
            { fidget = "to_twin", key = ({ base = "e", aim = "s", clean = "w", flipped = "f" })[mode],
              label = ({ base = "Examine", aim = "Inspect Sights", clean = "Clean With Rag",
                         flipped = "Flip Longarm" })[mode] },
        }
        if mode ~= "base"  then menu[#menu + 1] = { fidget = "to_base",  key = "e", label = "Examine" } end
        if mode ~= "clean" then menu[#menu + 1] = { fidget = "to_clean", key = "w", label = "Clean With Rag" } end
        if mode ~= "aim"   then menu[#menu + 1] = { fidget = "to_aim",   key = "s", label = "Inspect Sights" } end
        if flip and mode ~= "flipped" then
            menu[#menu + 1] = { fidget = "to_flip", key = "f", label = "Flip Longarm" }
        end
        -- The toggle's target is the twin scenario, so it can't share `mode`'s key with itself.
        menu[1].fidget = "to_twin"
        return menu
    end

    -- A transition state: play the bridging anim, land on the target's idle.
    local function bridge(to, anim)
        return { role = "transition", to = to,
                 anims = { { dict = dict, anim = anim, flag = LOCO } } }
    end

    -- `sweeping` picks which of the pair's two loops this scenario parks in.
    local function build(mode, sweeping, menuKey, label, exitAwait)
        local poseId, sweepId = ids(mode)
        local id   = sweeping and sweepId or poseId
        local twin = sweeping and poseId  or sweepId

        local loop = sweeping and (mode .. "_sweep") or (mode .. "_idle_pose")
        if mode == "clean" then loop = "clean_loop" end

        local states = {
            enter = {
                role  = "enter",
                anims = { { dict = dict, anim = mode .. "_enter", blendIn = 1.0, flag = LOCO } },
                next  = "idle",
            },
            idle = {
                role  = "idle",
                anims = { { dict = dict, anim = loop, flag = LOCO_LOOP, blendIn = 1.0 } },
                menu  = crossMenu(mode, twin),
            },
            -- Every exit ends on the same base_exit — you lower the gun the same way whatever you
            -- were doing with it. Upstream spelled that as `exit` -> `exit_2`, a two-state chain.
            exit = {
                role  = "exit",
                anims = {
                    { at = 0,   dict = dict, anim = mode .. "_exit", flag = LOCO },
                    { at = 900, dict = dict, anim = "base_exit",     flag = LOCO },
                },
                await = exitAwait or 1000,
            },

            to_twin  = bridge(twin, mode .. "_exit"),
            to_base  = bridge(prefix .. "_base",  mode .. "_exit"),
            to_clean = bridge(prefix .. "_clean", mode .. "_exit"),
            to_aim   = bridge(prefix .. "_aim",   mode .. "_exit"),
        }
        if flip then states.to_flip = bridge(prefix .. "_flipped", mode .. "_exit") end

        -- The twin toggle inside a mode plays the mode's OWN pose/sweep anim, not an exit — you
        -- don't lower the gun to start turning it over.
        states.to_twin.anims = { { dict = dict, anim = mode .. "_idle_pose", flag = LOCO } }
        if mode == "clean" then states.to_twin = nil end

        -- Trim the edges that point at yourself.
        if mode == "base"    then states.to_base  = nil end
        if mode == "clean"   then states.to_clean = nil end
        if mode == "aim"     then states.to_aim   = nil end
        if mode == "flipped" then states.to_flip  = nil end

        -- Drop any menu entry whose target we just trimmed.
        local kept = {}
        for _, opt in ipairs(states.idle.menu) do
            if states[opt.fidget] then kept[#kept + 1] = opt end
        end
        states.idle.menu = kept

        da_anims.scenario(id, {
            -- The sweep twins are transition-only: no `menu` key, so they never show in the folder.
            name   = label,
            menu   = (not sweeping and menuKey) and { [INSPECT] = { key = menuKey } } or nil,
            when   = when,
            dict   = dict,
            states = states,
        })
    end

    build("base",  false, "e", opts.examine or "Examine Weapon")
    build("base",  true,  nil, opts.examine or "Examine Weapon")
    build("clean", false, "w", "Clean With Rag", 3000)
    build("aim",   false, "s", "Inspect Sights")
    build("aim",   true,  nil, "Inspect Sights")
    if flip then
        build("flipped", false, "f", "Flip Longarm")
        build("flipped", true,  nil, "Flip Longarm")
    end
end

-- The gates. `hasSecondaryWeapon = false` throughout: you can't examine a gun with a rifle in your
-- other hand.
inspectionFamily("revolver", "mech_inspection@weapons@shortarms@cattleman@base",
    { hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryRevolver = true,
      hasSecondaryWeapon = false },
    { examine = "Examine Revolver" })

inspectionFamily("pistol", "mech_inspection@weapons@shortarms@volcanic@base",
    { hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryPistol = true,
      hasSecondaryWeapon = false },
    { examine = "Examine Pistol" })

-- Men and women hold a rifle differently, so they're two families over two dicts — and the pair
-- shares one key, which the trie allows precisely because both carry a condition (`isMale`) and
-- exactly one of them can ever be in the menu.
inspectionFamily("longarm_male", "mech_inspection@weapons@longarms@carbine@base",
    { isMale = true, hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryLongarm = true,
      hasSecondaryWeapon = false },
    { examine = "Examine Longarm", flip = true })

inspectionFamily("longarm_female", "mp_mech_inspection@female@weapons@longarms@repeater_evans@base",
    { isMale = false, hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryLongarm = true,
      hasSecondaryWeapon = false },
    { examine = "Examine Longarm", flip = true })

-- ===================== gun tricks =====================
--
-- Six "idles" upstream, one per trick, each a copy of the same four native calls with ONE number
-- changed — and six idles in one scenario is the thing the rework outlawed. Here it's one scenario
-- with one idle and six fidgets, and the number is data.
--
-- No animation at all: the trick is a native emote task, so it's an event, which is what an event
-- row is legitimately for.
local TWIRL = `KIT_EMOTE_TWIRL_GUN`

local SET_EMOTE      = 0xCBCFFF805F1B4596
local START_EMOTE    = 0xB31A277C1AC7B7FF
local SET_VARIATION  = 0x01F661BB9C71B465
local COMMIT_EMOTE   = 0x408CF580C5E96D49

local function twirl(index, alt)
    return function(ctx)
        local ped = ctx.run.ped
        Citizen.InvokeNative(SET_EMOTE, ped, TWIRL)
        Citizen.InvokeNative(START_EMOTE, ped, 4, 1, TWIRL, 1, alt, 0, 0, 0)
        Citizen.InvokeNative(SET_VARIATION, ped, 4, N_0xf4601c1203b1a78d(TWIRL, index))
        Citizen.InvokeNative(COMMIT_EMOTE, ped, 4)
    end
end

local function stopTwirl(ctx)
    Citizen.InvokeNative(SET_EMOTE, ctx.run.ped, 0)
end

local TRICKS = {
    { id = "spin_reverse",  key = "r", label = "Reverse Spin",      index = 0, alt = 1 },
    { id = "spin_up",       key = "w", label = "Spin Up",           index = 1, alt = 1 },
    { id = "spin_up_rev",   key = "q", label = "Reverse Spin Up",   index = 2, alt = 0 },
    { id = "flips",         key = "f", label = "Alternating Flips", index = 3, alt = 0 },
    { id = "shoulder_toss", key = "t", label = "Shoulder Toss",     index = 4, alt = 0 },
    { id = "figure_eight",  key = "e", label = "Figure Eight Toss", index = 5, alt = 0 },
}

do
    local states = {
        enter = { role = "enter", anims = {}, await = false, next = "idle" },
        idle  = {
            role   = "idle",
            anims  = {},
            -- The first trick starts with the scenario; picking another swaps it.
            events = { { at = 0, run = twirl(0, 1) } },
            menu   = {},
        },
        exit  = { role = "exit", anims = {}, events = { { at = 0, run = stopTwirl } } },
    }

    for i, t in ipairs(TRICKS) do
        states[t.id] = {
            role   = "fidget",
            anims  = {},
            await  = false,
            events = { { at = 0, run = twirl(t.index, t.alt) } },
        }
        states.idle.menu[i] = { fidget = t.id, key = t.key, label = t.label }
    end

    da_anims.scenario("guntrick", {
        name = "Twirl Gun",
        menu = { [INSPECT] = { key = "t" } },
        when = { hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryShortarm = true,
                 hasSecondaryWeapon = false },
        states = states,
    })
end

-- ===================== the rest =====================

-- Upstream this sat on `squat`/"z", the same key as the unarmed `inspect_tracks`, and one of the
-- two silently lost — the trie only lets two options share a key when BOTH are conditioned, and
-- inspect_tracks has no condition at all. It gets its own key.
da_anims.scenario("longarm_crouch_track", {
    name = "Inspect Tracks (Rifle)",
    menu = { squat = { key = "x" } },
    when = { hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryLongarm = true,
             hasSecondaryWeapon = false },
    dict = "amb_camp@world_camp_lenny_guard@crouch_tracks@male_a",

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "@stand_enter_withprop", anim = "enter_back_rf", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
            guard = { canRun = false, canJump = false, canClimb = false },
            menu  = {
                { fidget = "a_a", key = "g", label = "Scan Ground"          },
                { fidget = "a_b", key = "s", label = "Stand, Look Around"   },
                { fidget = "a_c", key = "e", label = "Examine consistency"  },
                { fidget = "a_d", key = "a", label = "Look Left"            },
                { fidget = "a_e", key = "d", label = "Look Back Right"      },
                { fidget = "a_f", key = "b", label = "Clear Brush"          },
                { fidget = "a_g", key = "w", label = "Stand, Look Front"    },
            },
        },
        a_a = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_a" } } },
        a_b = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_b" } } },
        a_c = { role = "fidget", anims = { { dict = "@idle_a", anim = "idle_c" } } },
        a_d = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_d" } } },
        a_e = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_e" } } },
        a_f = { role = "fidget", anims = { { dict = "@idle_b", anim = "idle_f" } } },
        a_g = { role = "fidget", anims = { { dict = "@idle_c", anim = "idle_g" } } },
        exit = {
            role  = "exit",
            anims = { { dict = "@stand_exit_withprop", anim = "exit_front" } },
            await = 1200,
        },
    },
})

da_anims.gesture("knife_slash", "Cut Front", { [INSPECT] = "x" }, {
    dict = "ai_gestures@arthur@standing@to_horse", anim = "horse_cut_free_knife",
    await = 1000, flag = Flag.DontSuppressLoco,
    when = { hasWeapon = true, hasPrimaryWeapon = true, hasPrimaryKnife = true,
             hasSecondaryWeapon = false },
})
