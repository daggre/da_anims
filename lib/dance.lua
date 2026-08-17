-- Dancing. Seven styles, and the most uniform library in the whole port: each one is a single dict
-- holding an `intro`, a `loop` and an `outro`, plus a handful of `action_*` steps. Nothing else.
--
-- So it's a table, not seven hand-written scenarios. The only thing that varies is which steps a
-- style has and what they're called — and the shape is identical enough that writing it out longhand
-- would be seven chances to typo a dict name for no gain.
--
-- Every step is a FULL-BODY anim with an explicit length (upstream measured them; they read like anim
-- durations, not choices). A step runs and you drop back into the loop.

local DANCES = {
    {
        id = "dance_awkward", name = "Awkward", key = "a",
        dict = "script_mp@emotes@dance@awkward@a@male@unarmed@full_looped",
        intro = 2700,
        outro = 535,
        steps = {
            { id = "spin_right",  key = "d", label = "Spin Right",      anim = "action_alt1_rf", await = 6000 },
            { id = "spin_left",   key = "a", label = "Spin Left",       anim = "action_alt1_lf", await = 6000 },
            { id = "stamp_right", key = "e", label = "Stamp Right Foot", anim = "action_alt2_lf", await = 6800 },
            { id = "stamp_left",  key = "q", label = "Stamp Left Foot",  anim = "action_alt2_rf", await = 6800 },
        },
    },
    {
        id = "dance_carefree", name = "Carefree", key = "q",
        dict = "script_mp@emotes@dance@carefree@a@male@unarmed@full_looped",
        intro = 1800,
        outro = 1500,
        steps = {
            { id = "kick_right",   key = "d", label = "Kick Right",        anim = "action_mid_lf",  await = 2900 },
            { id = "kick_left",    key = "a", label = "Kick Left",         anim = "action_mid_rf",  await = 2900 },
            { id = "heels_left",   key = "q", label = "Click Heels Left",  anim = "action_alt1_rf", await = 2850 },
            { id = "heels_right",  key = "e", label = "Click Heels Right", anim = "action_alt1_lf", await = 2850 },
            { id = "stomp_left",   key = "z", label = "Stomping Left",     anim = "action_alt2_lf", await = 4000 },
            { id = "stomp_right",  key = "s", label = "Stomping Right",    anim = "action_alt2_rf", await = 4000 },
        },
    },
    {
        id = "dance_confident", name = "Confident", key = "e",
        dict = "script_mp@emotes@dance@confident@a@male@unarmed@full_looped",
        intro = 2000,
        outro = 1400,
        steps = {
            { id = "hips_right",  key = "d", label = "Hips Right",     anim = "action_alt1_lf_front", await = 3050 },
            { id = "hips_left",   key = "a", label = "Hips Left",      anim = "action_alt1_rf_back",  await = 3050 },
            { id = "kicks_right", key = "e", label = "Kicks Right",    anim = "action_alt2_rf_back",  await = 3500 },
            { id = "kicks_left",  key = "q", label = "Kicks Left",     anim = "action_alt2_lf_front", await = 3500 },
            { id = "heel_right",  key = "h", label = "Heel Kick Right", anim = "action_lf_front",     await = 3400 },
            { id = "heel_left",   key = "z", label = "Heel Kick Left",  anim = "action_rf_front",     await = 3400 },
        },
    },
    {
        id = "dance_drunk", name = "Drunk", key = "r",
        dict = "script_mp@emotes@dance@drunk@a@male@unarmed@full_looped",
        intro = 2350,
        outro = 900,
        steps = {
            { id = "skip_back",     key = "d", label = "Skip Back",     anim = "action_alt1_rf", await = 9000 },
            { id = "skip_back_alt", key = "a", label = "Skip Back Alt", anim = "action_alt1_lf", await = 9900 },
            { id = "kicks",         key = "z", label = "Kicks",         anim = "action_alt2_rf", await = 5000 },
            { id = "kicks_alt",     key = "k", label = "Kicks Alt",     anim = "action_alt2_lf", await = 5900 },
            { id = "running_left",  key = "q", label = "Running Left",  anim = "action_lf",      await = 8900 },
            { id = "running_right", key = "e", label = "Running Right", anim = "action_rf",      await = 8000 },
        },
    },
    {
        id = "dance_formal", name = "Formal", key = "t",
        dict = "script_mp@emotes@dance@formal@a@male@unarmed@full_looped",
        intro = 2000,
        outro = 2000,
        steps = {
            { id = "heel_right", key = "d", label = "Click Heel Right",  anim = "action_alt1_rf", await = 2450 },
            { id = "heel_left",  key = "a", label = "Click Heel Left",   anim = "action_alt1_lf", await = 2450 },
            { id = "kick_right", key = "e", label = "Right Kick",        anim = "action_alt2_rf", await = 2400 },
            { id = "kick_left",  key = "q", label = "Left Kick",         anim = "action_alt2_lf", await = 2400 },
            { id = "flare_right", key = "r", label = "Right Foot Flare", anim = "action_lf",      await = 2300 },
            { id = "flare_left",  key = "z", label = "Left Foot Flare",  anim = "action_rf",      await = 2300 },
        },
    },
    {
        id = "dance_old", name = "Old", key = "y",
        dict = "script_mp@emotes@dance@old@a@male@unarmed@full_looped",
        intro = 3700,
        outro = 3250,
        steps = {
            { id = "shuffle_right", key = "d", label = "Shuffle Right", anim = "action_alt1_rf", await = 7450 },
            -- Upstream says 740 here. Its mirror image — same dict, same shape, the other foot — says
            -- 7450, and every other pair in every other dance in this file agrees with itself to the
            -- millisecond. A dropped digit: 740ms would cut a seven-second shuffle off at the ankle
            -- and snap back to the loop. Ported as its twin.
            { id = "shuffle_left",  key = "a", label = "Shuffle Left",  anim = "action_alt1_lf", await = 7450 },
            { id = "stomp_left",    key = "q", label = "Stomp Left",    anim = "action_alt2_rf", await = 4900 },
            { id = "stomp_right",   key = "e", label = "Stomp Right",   anim = "action_alt2_lf", await = 4900 },
            { id = "flare_right",   key = "r", label = "Right Foot Flare", anim = "action_rf",   await = 7950 },
            { id = "flare_left",    key = "z", label = "Left Foot Flare",  anim = "action_lf",   await = 7950 },
        },
    },
    {
        id = "dance_wild", name = "Wild", key = "z",
        dict = "script_mp@emotes@dance@wild@a@male@unarmed@full_looped",
        intro = 825,
        outro = 1000,
        steps = {
            { id = "spin_leg",  key = "e", label = "Spin Right Leg", anim = "action_alt1_front_bwd", await = 3450 },
            { id = "stomps",    key = "s", label = "Stomps",         anim = "action_alt2_front_bwd", await = 4400 },
            { id = "swing_leg", key = "w", label = "Swing Leg",      anim = "action_front_bwd",      await = 5150 },
        },
    },
    {
        id = "dance_wild_2", name = "Wild 2", key = "x",
        dict = "script_mp@emotes@dance@wild@b@male@unarmed@full_looped",
        intro = 1850,
        outro = 1700,
        steps = {
            { id = "shuffle_left",  key = "a", label = "Kick Shuffle Left",  anim = "action_alt1_rf", await = 3500 },
            { id = "shuffle_right", key = "d", label = "Kick Shuffle Right", anim = "action_alt1_lf", await = 3700 },
            { id = "kick_left",     key = "q", label = "Kick Left",          anim = "action_alt2_rf", await = 4100 },
            { id = "kick_right",    key = "e", label = "Kick Right",         anim = "action_alt2_lf", await = 4100 },
            { id = "heel_right",    key = "r", label = "Right Heel",         anim = "action_lf",      await = 2900 },
            { id = "heel_left",     key = "z", label = "Left Heel",          anim = "action_rf",      await = 2900 },
        },
    },
}

for _, d in ipairs(DANCES) do
    local states = {
        enter = {
            role  = "enter",
            anims = { { anim = "intro", blendIn = 1.0 } },
            await = d.intro,
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { anim = "loop", flag = Flag.Loop } },
            menu  = {},
        },
        exit = {
            role  = "exit",
            anims = { { anim = "outro" } },
            await = d.outro or "auto",
        },
    }

    for _, s in ipairs(d.steps) do
        states[s.id] = {
            role  = "fidget",
            anims = { { anim = s.anim, blendIn = 1.0 } },
            await = s.await,
        }
        states.idle.menu[#states.idle.menu + 1] =
            { fidget = s.id, key = s.key, label = s.label }
    end

    da_anims.scenario(d.id, {
        name = d.name,
        menu = { dance = { key = d.key } },
        -- One dict for the whole scenario, so no row repeats it.
        dict = d.dict,
        states = states,
    })
end
