-- Animals. Thirty-four scenarios across eight species — and the thing to understand before reading
-- any of it is that THERE IS NO SECOND PED HERE. These are not animals you animate; they are what the
-- player currently IS. Every one is gated on `isAnimal` plus a species, and the species is a model
-- lookup (`dat.animal`, vendored into da_lib — see data/animal.lua).
--
-- So it's the plainest library in the port: an idle and some fidgets, no props anywhere, and the only
-- side effects are eating and drinking, which are `effects` now rather than a hook with a sleep in it.
-- Which makes it a TABLE. Writing thirty scenarios longhand would be thirty chances to typo a dict.
--
-- THE ONE THING THAT NEEDED A DECISION. `isDog` deliberately includes wolves and coyotes — a wolf can
-- use the dog animations, and upstream meant that. But it means several scenarios are visible to the
-- same ped AT ONCE, and upstream gave them the same keys: for a wolf, `dog_resting` and `wolf_resting`
-- were both "r", `dog_sleeping` and `wolf_sleeping` were both "s", and `dog_eat_ground` and
-- `coyote_eating_ground` were both "e". Whichever one you got was decided by Lua's hash order. Three
-- keys moved (coyote's Eat Meat -> m, wolf's Sleep -> x, wolf's Rest -> c) so that every option a
-- given animal can see has a key of its own. The overlapping CONDITIONS are left exactly as found.

-- ===================== the species =====================
--
-- A model lookup, once per condition compute. `isRaptor` is the three birds of prey together, because
-- an eagle, a hawk and an owl drink from a puddle the same way.
da_anims.conditions({
    isChicken = function(d) return d.model == `a_c_chicken_01` end,
    isEagle   = function(d) return d.model == `a_c_eagle_01` end,
    isHawk    = function(d) return d.model == `a_c_hawk_01` end,
    isOwl     = function(d) return d.model == `a_c_owl_01` end,
    isRaptor  = function(d) return d.model == `a_c_eagle_01`
                                or d.model == `a_c_hawk_01`
                                or d.model == `a_c_owl_01` end,
    isRaccoon = function(d) return d.model == `a_c_raccoon_01` end,
    isCat     = function(d) return dat.animal.Cat[d.model] == true end,
    isCoyote  = function(d) return dat.animal.Coyote[d.model] == true end,
    isWolf    = function(d) return dat.animal.Wolf[d.model] == true end,
    isHorse   = function(d) return dat.animal.Horse[d.model] == true end,
    -- Deliberately wide: a wolf and a coyote are dogs as far as the animations are concerned.
    isDog     = function(d) return dat.animal.Dog[d.model] == true end,
})

-- ===================== the shape of an animal scenario =====================
--
-- `<base>@stand_enter/enter`, `<base>@base/base` on a loop, `<base>@stand_exit/exit`, and a handful of
-- fidgets out of `<base>@idle*`. Twenty-seven of the thirty fit this exactly; the three that don't are
-- written out at the bottom.

local ANIMALS = {
    { id = "chicken_sleep", name = "Sleep", tag = "rest", key = "s",
      when = { isChicken = true },
      base = "amb_creatures_bird@world_chicken_sleeping",
      exitAwait = 200,
      fidgets = {
          { id = "wiggle", key = "w", label = "Wiggle", dict = "@idle_a", anim = "idle_a" },
      },
    },
    { id = "chicken_rest", name = "Rest", tag = "rest", key = "r",
      when = { isChicken = true },
      base = "amb_creatures_bird@world_chicken_resting",
      exitAwait = 200,
      fidgets = {
          { id = "look_left", key = "z", label = "Look Left", dict = "@idle_a", anim = "idle_a" },
          { id = "look_quick", key = "q", label = "Look Around Quick", dict = "@idle_a", anim = "idle_b" },
          { id = "look_around", key = "a", label = "Look Around", dict = "@idle_a", anim = "idle_c" },
      },
    },
    { id = "chicken_eat", name = "Eat", tag = "consume", key = "e",
      when = { isChicken = true },
      base = "amb_creatures_bird@world_chicken_eating",
      exitAwait = 200, hunger = 5,
      fidgets = {
          { id = "peck_reach", key = "q", label = "Peck Reach", dict = "@idle", anim = "idle_a" },
          { id = "peck_slow", key = "w", label = "Peck Slow", dict = "@idle", anim = "idle_b" },
          { id = "wander_a", key = "a", label = "Walk and Eat", dict = "@wander", anim = "wander_a" },
          { id = "wander_b", key = "s", label = "Walk and Eat B", dict = "@wander", anim = "wander_b" },
          { id = "wander_c", key = "d", label = "Walk and Eat C", dict = "@wander", anim = "wander_c" },
      },
    },
    { id = "chicken_drink", name = "Drink", tag = "consume", key = "d",
      when = { isChicken = true, isSwimming = allow },
      base = "amb_creatures_bird@world_chicken_eating",
      exitAwait = 200, drink = true, enterNext = "drink_reach",
      fidgets = {
          { id = "drink_reach", key = "q", label = "Drink Reach", dict = "@idle", anim = "idle_a" },
          { id = "drink_slow", key = "w", label = "Drink Slow", dict = "@idle", anim = "idle_b" },
      },
    },
    { id = "eagle_drink", name = "Drink", tag = "consume", key = "d",
      when = { isRaptor = true, isSwimming = allow },
      base = "amb_creatures_bird@world_eagle_drink_ground",
      drink = true,
      fidgets = {
          { id = "look_drink", key = "a", label = "Look Around Drink", dict = "@idle", anim = "idle_a" },
      },
    },
    { id = "eagle_eat", name = "Eat", tag = "consume", key = "e",
      when = { isRaptor = true, isSwimming = allow },
      base = "amb_creatures_bird@world_eagle_eating_ground",
      hunger = 10,
      fidgets = {
          { id = "long_chomps", key = "e", label = "Long Chomps", dict = "@idle", anim = "idle_a" },
          { id = "quick_bite", key = "b", label = "Quick Bite", dict = "@idle", anim = "idle_b" },
          { id = "tear", key = "t", label = "Tear", dict = "@idle", anim = "idle_c" },
      },
    },
    { id = "eagle_perch", name = "Perch", tag = "environment", key = "q",
      when = { isEagle = true },
      base = "amb_creatures_bird@world_eagle_on_perch",
      perch = true,
      fidgets = {
          { id = "look_around", key = "a", label = "Look Around", dict = "@idle", anim = "idle_a" },
          { id = "shake_head", key = "s", label = "Shake Head", dict = "@idle", anim = "idle_b" },
      },
    },
    { id = "raccoon_eating", name = "Eat", tag = "consume", key = "e",
      when = { isRaccoon = true },
      base = "amb_creature_mammal@world_raccoon_eating_ground",
      hunger = 10,
      fidgets = {
          { id = "chomp", key = "c", label = "Chomp", dict = "@idle", anim = "idle_a" },
      },
    },
    { id = "coyote_howl", name = "Howl Standing", tag = "vocalize", key = "h",
      when = { isCoyote = true },
      base = "amb_creature_mammal@world_coyote_howling",
      exitAwait = 200,
      fidgets = {
          { id = "howl_left_up", key = "a", label = "Howl Left Up", dict = "@idle", anim = "idle_a" },
          { id = "howl_up_right", key = "d", label = "Howl Up Right", dict = "@idle", anim = "idle_b" },
          { id = "look_left_howl", key = "e", label = "Look Left, Howl Up Right", dict = "@idle", anim = "idle_c" },
          { id = "howl_up_left", key = "q", label = "Howl Up Left", dict = "@idle0", anim = "idle_d" },
          { id = "front_then_left", key = "w", label = "Front Then Left Up", dict = "@idle0", anim = "idle_e" },
      },
    },
    { id = "coyote_howl_sitting", name = "Howl Sitting", tag = "vocalize", key = "z",
      when = { isCoyote = true },
      base = "amb_creature_mammal@world_coyote_howling_sitting",
      exitAwait = 500,
      fidgets = {
          { id = "howl_forward", key = "h", label = "Howl Up Forward", dict = "@idle", anim = "idle_a" },
          { id = "glance_howl", key = "a", label = "Glance Left, Howl", dict = "@idle", anim = "idle_b" },
          { id = "up_right", key = "d", label = "Up Slight Right", dict = "@idle", anim = "idle_c" },
          { id = "long_up_left", key = "w", label = "Front, Long Up Left", dict = "@idle0", anim = "idle_d" },
      },
    },
    { id = "big_cat_drinking", name = "Drink", tag = "consume", key = "w",
      when = {},
      base = "amb_creature_mammal@world_big_cat_drinking",
      enterNext = "look_left", catLoop = true,
      fidgets = {
          { id = "look_left", key = "a", label = "Look Left", dict = "@idle_a", anim = "idle_a" },
          { id = "look_snarl", key = "b", label = "Look Right Snarl", dict = "@idle_a", anim = "idle_b" },
      },
    },
    { id = "dog_eat_ground", name = "Eat Kibble", tag = "consume", key = "e",
      when = { isDog = true },
      base = "amb_creature_mammal@world_dog_eating_ground",
      exitAwait = 1000, hunger = 20,
      fidgets = {
          { id = "nibble", key = "g", label = "Nibble On Ground", dict = "@idle_a", anim = "idle_a" },
          { id = "chomp", key = "h", label = "Nibble and Chomp", dict = "@idle_a", anim = "idle_b" },
          { id = "swallow", key = "s", label = "Swallow a Bite", dict = "@idle_a", anim = "idle_c" },
      },
    },
    { id = "dog_drinking", name = "Drink", tag = "consume", key = "d",
      when = { isDog = true },
      base = "amb_creature_mammal@world_dog_drink_ground",
      exitAwait = 2200, drink = true,
      fidgets = {
          { id = "lap_a", key = "a", label = "Lap", dict = "@idle", anim = "idle_a" },
          { id = "lap_b", key = "s", label = "Lap Again", dict = "@idle", anim = "idle_b" },
      },
    },
    { id = "dog_roll_ground", name = "Roll On Ground", tag = "play", key = "r",
      when = { isDog = true },
      base = "amb_creature_mammal@world_dog_roll_ground",
      fidgets = {
          { id = "roll_over", key = "r", label = "Roll Over", dict = "@idle", anim = "idle_a" },
          { id = "rub_face", key = "f", label = "Rub Face", dict = "@idle", anim = "idle_b" },
          { id = "itch_back", key = "b", label = "Itch Back", dict = "@idle", anim = "idle_c" },
      },
    },
    { id = "dog_sitting", name = "Sit", tag = "rest", key = "z",
      when = { isDog = true },
      base = "amb_creature_mammal@world_dog_sitting",
      exitAwait = 600,
      fidgets = {
          { id = "yawn", key = "y", label = "Yawn", dict = "@idle", anim = "idle_a" },
          { id = "sniff", key = "s", label = "Sniff", dict = "@idle", anim = "idle_b" },
          { id = "whine", key = "w", label = "Whine", dict = "@idle", anim = "idle_c" },
      },
    },
    { id = "dog_digging", name = "Dig", tag = "environment", key = "d",
      when = { isDog = true },
      base = "amb_creature_mammal@world_dog_digging",
      fidgets = {
          { id = "two_paws", key = "t", label = "Two Paws At Once", dict = "@idle", anim = "idle_a" },
          { id = "dig", key = "d", label = "Dig Dig Dig!", dict = "@idle", anim = "idle_b" },
          { id = "smell", key = "s", label = "Smell It", dict = "@idle", anim = "idle_c" },
      },
    },
    { id = "horse_drink_trough", name = "Drink Trough", tag = "consume", key = "d",
      when = { isHorse = true },
      base = "amb_creature_mammal@prop_horse_drink_trough",
      drink = true,
      fidgets = {
          { id = "drink", key = "d", label = "Drink", dict = "@idle0", anim = "idle_a" },
          { id = "drink_left", key = "a", label = "Drink Left", dict = "@idle0", anim = "idle_b" },
          { id = "drink_stretch", key = "s", label = "Drink Stretch", dict = "@idle0", anim = "idle_c" },
          { id = "lick", key = "q", label = "Lick", dict = "@idle0", anim = "idle_d" },
      },
    },
    { id = "horse_drink_ground", name = "Drink River", tag = "consume", key = "r",
      when = { isHorse = true },
      base = "amb_creature_mammal@world_horse_drink_ground",
      drink = true,
      fidgets = {
          { id = "drink", key = "d", label = "Drink", dict = "@idle", anim = "idle_a" },
      },
    },
    { id = "horse_grazing", name = "Graze", tag = "consume", key = "g",
      when = { isHorse = true },
      base = "amb_creature_mammal@world_horse_grazing",
      hunger = 10,
      fidgets = {
          { id = "graze", key = "w", label = "Graze", dict = "@idle", anim = "idle_a" },
          { id = "graze_left", key = "d", label = "Graze Left", dict = "@idle", anim = "idle_b" },
          { id = "yank_grass", key = "y", label = "Yank Grass", dict = "@idle", anim = "idle_c" },
          { id = "look_front_left", key = "q", label = "Look Front Left", dict = "@idle0", anim = "idle_d" },
          { id = "look_right", key = "e", label = "Look Right", dict = "@idle", anim = "idle_e" },
      },
    },
    { id = "horse_resting", name = "Rest", tag = "rest", key = "r",
      when = { isHorse = true },
      base = "amb_creature_mammal@world_horse_resting",
      fidgets = {
          { id = "look_back", key = "e", label = "Look Back Right", dict = "@idle", anim = "idle_a" },
          { id = "rest", key = "r", label = "Rest", dict = "@idle", anim = "idle_b" },
      },
    },
    { id = "horse_sleep", name = "Sleep", tag = "rest", key = "s",
      when = { isHorse = true },
      base = "amb_creature_mammal@world_horse_sleeping",
      fidgets = {},
    },
    { id = "horse_wallow_shake", name = "Wallow Shake", tag = "play", key = "w",
      when = { isHorse = true },
      base = "amb_creature_mammal@world_horse_wallow_shake",
      fidgets = {
          { id = "scratch_cheek", key = "s", label = "Scratch Cheek On Leg", dict = "@idle", anim = "idle_a" },
      },
    },
    { id = "wolf_sniffing_ground", name = "Sniffing Ground", tag = "environment", key = "g",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_sniffing_ground",
      exitAwait = 800,
      fidgets = {},
    },
    { id = "wolf_howling_sitting", name = "Sitting Howl", tag = "vocalize", key = "z",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_howling_sitting",
      exitAwait = 500,
      fidgets = {
          { id = "howl", key = "w", label = "Howl", dict = "@idle", anim = "idle_a" },
          { id = "look_left_howl", key = "a", label = "Look Left, Howl Right", dict = "@idle", anim = "idle_b" },
          { id = "howl_2", key = "c", label = "Howl Again", dict = "@idle", anim = "idle_c" },
          { id = "look_right_howl", key = "d", label = "Look Right, Howl Left", dict = "@idle0", anim = "idle_d" },
      },
    },
    { id = "wolf_eating", name = "Eat Carcass", tag = "consume", key = "b",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_eating",
      hunger = 10,
      fidgets = {
          { id = "tear_guts", key = "g", label = "Tear Guts", dict = "@idle", anim = "idle_a" },
          { id = "rip_chew", key = "e", label = "Rip and Chew", dict = "@idle", anim = "idle_b" },
          { id = "big_rip", key = "b", label = "Big Rip", dict = "@idle", anim = "idle_c" },
          { id = "ferocious_paw", key = "f", label = "Ferocious Paw", dict = "@ripping", anim = "wolf_ripping_a" },
      },
    },
    { id = "wolf_eat_corpse", name = "Eat Vicious", tag = "consume", key = "v",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_eat_corpse",
      hunger = 10,
      fidgets = {
          { id = "two_bites", key = "b", label = "Two Bites", dict = "@idle", anim = "idle_a" },
          { id = "yank", key = "y", label = "Yank", dict = "@idle", anim = "idle_b" },
          { id = "growl", key = "g", label = "Growl", dict = "@idle", anim = "idle_c" },
          { id = "use_paw", key = "q", label = "Use Paw", dict = "@idle0", anim = "idle_d" },
      },
    },
    { id = "wolf_howling", name = "Howl", tag = "vocalize", key = "h",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_howling",
      fidgets = {
          { id = "left", key = "a", label = "Left", dict = "@idle", anim = "idle_a" },
          { id = "right", key = "d", label = "Right", dict = "@idle", anim = "idle_b" },
          { id = "look_left_howl", key = "e", label = "Look Left, Howl Right", dict = "@idle", anim = "idle_c" },
          { id = "front", key = "w", label = "Front", dict = "@idle0", anim = "idle_d" },
          { id = "look_right_howl", key = "q", label = "Look Right, Howl Left", dict = "@idle0", anim = "idle_e" },
      },
    },
    { id = "wolf_mark_territory", name = "Smelling", tag = "environment", key = "s",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_mark_territory",
      exitAwait = 300, exitAnim = "exit_left",
      fidgets = {
          { id = "high", key = "q", label = "High", dict = "@idle", anim = "idle_a" },
          { id = "middle", key = "a", label = "Middle", dict = "@idle", anim = "idle_b" },
          { id = "low", key = "z", label = "Low", dict = "@idle", anim = "idle_c" },
      },
    },
    { id = "wolf_sleeping", name = "Sleep", tag = "rest", key = "x",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_sleeping",
      fidgets = {
          { id = "shift_a", key = "a", label = "Shift", dict = "@idle", anim = "idle_a" },
          { id = "shift_b", key = "s", label = "Shift Again", dict = "@idle", anim = "idle_b" },
          { id = "adjust", key = "d", label = "Adjust Head", dict = "@idle", anim = "idle_c" },
      },
    },
    { id = "wolf_resting", name = "Rest", tag = "rest", key = "c",
      when = { isWolf = true },
      base = "amb_creature_mammal@world_wolf_resting",
      fidgets = {
          { id = "shift_a", key = "a", label = "Shift", dict = "@idle", anim = "idle_a" },
          { id = "shift_b", key = "s", label = "Shift Again", dict = "@idle", anim = "idle_b" },
          { id = "settle", key = "d", label = "Settle", dict = "@idle", anim = "idle_c" },
      },
    },}

for _, a in ipairs(ANIMALS) do
    -- Every one of these is gated on actually BEING the animal. `isAnimal` is in the default-deny
    -- list, so a scenario has to say `isAnimal = true` out loud to be reachable at all — which is
    -- exactly right: nothing in here should ever appear to a person.
    local when = { isAnimal = true }
    for k, v in pairs(a.when) do when[k] = v end

    local states = {
        enter = {
            role  = "enter",
            anims = { { dict = a.base .. "@stand_enter", anim = "enter", blendIn = 1.0 } },
            next  = a.enterNext or "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = a.base .. "@base", anim = "base", flag = Flag.Loop } },
            menu  = {},
        },
        exit = {
            role  = "exit",
            anims = { { dict = a.base .. "@stand_exit", anim = a.exitAnim or "exit" } },
            await = a.exitAwait,
        },
    }

    -- Eating and drinking. Upstream both were a hook that slept 1.5 seconds and then called the
    -- framework; the sleep did nothing anyone could see, so what's left is the effect itself, fired
    -- when you settle into the idle — which is the moment you actually start eating.
    if a.hunger then states.idle.effects = { hunger = a.hunger } end
    if a.drink then
        -- Drinking only counts if there is water there to drink. A dog lapping at dry ground is an
        -- animation; it isn't a drink.
        states.idle.events = { { at = 1500, when = { inWater = true },
                                 run = function() API.drink() end } }
    end

    -- The perch has no enter and no exit of its own — an eagle on a branch is just the base pose,
    -- held. Upstream played `@base` for all three, which is a way of saying "there is no motion here".
    if a.perch then
        states.enter.anims = { { dict = a.base .. "@base", anim = "base", blendIn = 1.0 } }
        states.enter.await = 1000
        states.exit.anims  = { { dict = a.base .. "@base", anim = "base" } }
        states.exit.await  = 100
    end

    -- Upstream's big-cat idle carries no Loop flag, alone among every animal idle in the library. A
    -- base pose that plays once and stops is a ped snapping back to standing while the menu still
    -- thinks it's drinking — so it loops, like all its siblings.
    if a.catLoop then
        states.idle.anims = { { dict = a.base .. "@base", anim = "base", flag = Flag.Loop } }
    end

    for _, f in ipairs(a.fidgets) do
        states[f.id] = {
            role  = "fidget",
            anims = { { dict = a.base .. f.dict, anim = f.anim } },
        }
        states.idle.menu[#states.idle.menu + 1] = { fidget = f.id, key = f.key, label = f.label }
    end

    da_anims.scenario(a.id, {
        name   = a.name,
        menu   = { [a.tag] = { key = a.key } },
        when   = when,
        states = states,
    })
end

-- ===================== THE THREE THAT DON'T FIT =====================

-- A chicken flapping. No idle at all — it's a burst, not a state you sit in: start, flap, stop. And it
-- costs a quarter of your stamina, which is the only `changeCore` in the animal library.
local CANTER = "creatures_bird@chicken@normal@canter"

da_anims.scenario("chicken_flap", {
    name = "Flap",
    menu = { play = { key = "f" } },
    when = { isAnimal = true, isChicken = true, isSprinting = allow },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = "creatures_bird@chicken@reaction@canter", anim = "start_fwd_0" } },
            await = 700,
            next  = "flap",
        },
        flap = {
            role    = "fidget",
            anims   = { { dict = CANTER, anim = "move", flag = Flag.Move } },
            effects = { stamina = -25 },
            await   = 230,
            next    = "exit",
        },
        exit = {
            role  = "exit",
            anims = { { dict = CANTER, anim = "stop_r" } },
            await = 50,
        },
    },
})

-- A coyote eating, and looking up from its kill.
--
-- Upstream gave this SIX idles — `idle_a` plus one per direction it could look — and a scenario has
-- exactly one idle, on purpose (the old `next(animLib.idles)` picked one by hash order). Those five
-- were never idles anyway: they were the pose you HOLD while looking, reached through a `*_enter` and
-- left through a `*_exit`. So each direction is one fidget that looks up and goes back to eating —
-- the look, then the return, chained on natural anim ends.
local COYOTE = "amb_creature_mammal@world_coyote_eating_ground"

local LOOKS = {
    { id = "front",     key = "f", label = "Look Front"      },
    { id = "left",      key = "a", label = "Look Left"       },
    { id = "right",     key = "d", label = "Look Right"      },
    { id = "backleft",  key = "q", label = "Look Back Left"  },
    { id = "backright", key = "e", label = "Look Back Right" },
}

local coyoteStates = {
    enter = {
        role  = "enter",
        anims = { { dict = COYOTE .. "@stand_enter", anim = "enter_front", blendIn = 1.0 } },
        next  = "idle",
    },
    idle = {
        role    = "idle",
        anims   = { { dict = COYOTE .. "@base", anim = "base", flag = Flag.Loop } },
        effects = { hunger = 10 },
        menu    = {
            { fidget = "chew",   key = "z", label = "Chew"                },
            { fidget = "tear",   key = "t", label = "Tear Carcass"        },
            { fidget = "growl",  key = "s", label = "Chew, Squat, Growl"  },
        },
    },
    chew  = { role = "fidget", anims = { { dict = COYOTE .. "@idle", anim = "idle_a" } } },
    tear  = { role = "fidget", anims = { { dict = COYOTE .. "@idle", anim = "idle_b" } } },
    growl = { role = "fidget", anims = { { dict = COYOTE .. "@idle", anim = "idle_c" } } },
    exit  = {
        role  = "exit",
        anims = { { dict = COYOTE .. "@stand_exit", anim = "exit_front" } },
        await = 1500,
    },
}

for _, look in ipairs(LOOKS) do
    coyoteStates[look.id] = {
        role  = "fidget",
        anims = { { dict = COYOTE .. "@react_look@enter", anim = look.id .. "_enter" } },
        next  = look.id .. "_back",
    }
    coyoteStates[look.id .. "_back"] = {
        role  = "fidget",
        anims = { { dict = COYOTE .. "@react_look@exit", anim = look.id .. "_exit" } },
    }
    coyoteStates.idle.menu[#coyoteStates.idle.menu + 1] =
        { fidget = look.id, key = look.key, label = look.label }
end

da_anims.scenario("coyote_eating_ground", {
    name   = "Eat Meat",
    -- Upstream keyed this "e", the same key `dog_eat_ground` uses — and `isDog` matches coyotes, so
    -- both were on the menu at once and hash order picked the winner.
    menu   = { consume = { key = "m" } },
    when   = { isAnimal = true, isDog = true },
    states = coyoteStates,
})

-- A dog resting, and a dog asleep — two scenarios, and the way BETWEEN them is a real motion (curling
-- up, and waking back up). So the rows go on the bridge, not in the target's enter: Queue.transition
-- lands on the target's idle and skips its enter, which is issue 12 exactly.
local RESTING  = "amb_creature_mammal@world_dog_resting"
local SLEEPING = "amb_creature_mammal@world_dog_sleeping"

da_anims.scenario("dog_resting", {
    name = "Rest",
    menu = { rest = { key = "r" } },
    when = { isAnimal = true, isDog = true },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = RESTING .. "@stand_enter", anim = "enter_front", blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = RESTING .. "@base", anim = "base", flag = Flag.Loop } },
            menu  = {
                { fidget = "glance_left", key = "a", label = "Glance Left"  },
                { fidget = "look_right",  key = "d", label = "Look Right"   },
                { fidget = "think",       key = "t", label = "Do a Think?"  },
                { fidget = "to_sleep",    key = "s", label = "Go To Sleep"  },
            },
        },
        glance_left = { role = "fidget", anims = { { dict = RESTING .. "@idle", anim = "idle_a" } } },
        look_right  = { role = "fidget", anims = { { dict = RESTING .. "@idle", anim = "idle_b" } } },
        think       = { role = "fidget", anims = { { dict = RESTING .. "@idle", anim = "idle_c" } } },

        -- Curling up to sleep. The motion IS the bridge.
        to_sleep = {
            role  = "transition",
            to    = "dog_sleeping",
            anims = { { dict = RESTING .. "@trans", anim = "resting_trans_sleeping" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = RESTING .. "@stand_exit", anim = "exit_front" } },
        },
    },
})

da_anims.scenario("dog_sleeping", {
    name = "Sleep",
    menu = { rest = { key = "s" } },
    when = { isAnimal = true, isDog = true },

    states = {
        enter = {
            role  = "enter",
            anims = { { dict = SLEEPING .. "@stand_enter", anim = "enter_front_stretch",
                        blendIn = 1.0 } },
            next  = "idle",
        },
        idle = {
            role  = "idle",
            anims = { { dict = SLEEPING .. "@base", anim = "base", flag = Flag.Loop } },
            menu  = {
                { fidget = "shift_a",   key = "a", label = "Shift"             },
                { fidget = "shift_b",   key = "s", label = "Shift Again"       },
                { fidget = "adjust",    key = "d", label = "Adjust Head Right" },
                { fidget = "to_waking", key = "r", label = "Wake Up"           },
            },
        },
        shift_a = { role = "fidget", anims = { { dict = SLEEPING .. "@idle", anim = "idle_a" } } },
        shift_b = { role = "fidget", anims = { { dict = SLEEPING .. "@idle", anim = "idle_b" } } },
        adjust  = { role = "fidget", anims = { { dict = SLEEPING .. "@idle", anim = "idle_c" } } },

        to_waking = {
            role  = "transition",
            to    = "dog_resting",
            anims = { { dict = SLEEPING .. "@trans", anim = "sleeping_trans_resting" } },
        },

        exit = {
            role  = "exit",
            anims = { { dict = SLEEPING .. "@stand_exit", anim = "exit_front_stretch" } },
        },
    },
})
