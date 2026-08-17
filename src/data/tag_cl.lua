-- The menu's TAG TREE: where each tag hangs, what key opens it, what it's called.
--
-- A scenario says only which tag it belongs to (`menu = { lean_front = { key = "r" } }`). It does
-- NOT say where that tag lives — that's a menu-layout question, and it's answered once, here.
--
-- The tree is why this file has to exist at all. The first six ported scenarios used flat tags
-- (`stand`, `work`, `horseback`) and a submenu key derived from the tag's first letter. That falls
-- apart the moment the real library arrives: `stand`, `squat`, `sit` and `signal_*` all want "s",
-- and `lean_front`/`lean_back`/`lean_left`/`lean_right` are four folders that should be ONE folder
-- with four rooms. da_xanims had this tree (src/menu.lua); it just kept it in a second, parallel
-- structure that the configs couldn't see.
--
-- `when` on a tag gates the whole subtree. It's laid over the same default-deny list every scenario
-- gets, so `gesture` saying `hasWeapon = allow` is what lets you wave with a gun in your hand.
-- (Pruning already hides a folder whose scenarios are all filtered out — this is for the folder
-- that should be hidden even when something inside it would technically play.)

da_anims.tags({
    -- ===== root =====
    -- The player's own folder. Nothing is declared into it from a config — it's filled from the
    -- favourites overlay in their prefs (menu_cl_ctl), and it PRUNES ITSELF AWAY when they haven't
    -- starred anything, which is why it can sit here unconditionally.
    --
    -- Keyed "1" for two reasons: no root tag uses a digit, and da_trie sorts rows by key, so a digit
    -- puts the folder a player actually uses at the TOP of the list instead of alphabetically buried.
    -- (The scenarios inside it are auto-keyed 1-9 as well. Different folder, different keyspace.)
    favorites = { key = "1", label = "Favorites" },

    stand     = { key = "s", label = "Stand" },
    sit       = { key = "t", label = "Sit"   },
    squat     = { key = "e", label = "Squat",
                  when = { hasWeapon = allow, hasPrimaryWeapon = allow, hasSecondaryWeapon = allow } },
    lean      = { key = "q", label = "Lean" },
    work      = { key = "w", label = "Work" },
    music     = { key = "g", label = "Music",
                  when = { onMount = allow, isRunning = false } },
    hostage   = { key = "h", label = "Hostage",
                  when = { onMount = allow } },
    -- Upstream this folder ALSO wanted "w", the same key as `work` — a collision the old menu
    -- resolved by hash order. It gets its own key here, and the folder only exists when there's
    -- something in your hand to inspect.
    weapon    = { key = "v", label = "Weapon",
                  when = { hasWeapon = true, hasPrimaryWeapon = true, hasSecondaryWeapon = false } },
    horseback = { key = "b", label = "Horseback",
                  when = { onMount = true } },

    -- Everything you do with your hands while still walking around. The `allow`s are the point:
    -- a gesture is an upper-body layer, so a weapon or a horse doesn't stop it.
    gesture   = { key = "a", label = "Gesture",
                  when = { onMount = allow, hasWeapon = allow,
                           hasPrimaryWeapon = allow, hasSecondaryWeapon = allow } },

    -- ===== lean =====
    lean_front = { parent = "lean", key = "w", label = "Front" },
    lean_back  = { parent = "lean", key = "s", label = "Back"  },
    lean_left  = { parent = "lean", key = "a", label = "Left"  },
    lean_right = { parent = "lean", key = "d", label = "Right" },

    -- ===== smoke (tier 4) =====
    -- Upstream hung these straight off the root as `cigarette` / `cigar` / `pipe`. They're one
    -- thing you do, with three things in your hand, so they're one folder with three rooms — and
    -- the folder prunes itself away when you're carrying none of them.
    smoke     = { key = "k", label = "Smoke" },
    cigarette = { parent = "smoke", key = "c", label = "Cigarette" },
    cigar     = { parent = "smoke", key = "g", label = "Cigar"     },
    pipe      = { parent = "smoke", key = "p", label = "Pipe"      },

    -- ===== food (tier 4) =====
    -- Upstream spelled this tag `food_&_drink`, which is a label wearing an id's clothes. Eating a
    -- snack works in the saddle (it's an upper-body layer), so the folder says so once here rather
    -- than every scenario in it repeating `onMount = allow`.
    food = { key = "f", label = "Food & Drink", when = { onMount = allow } },

    -- ===== the bar (tier 4) =====
    -- Upstream hung `bar`, `bartender` and `patron` off the root as three separate folders. Two of
    -- them are the same place seen from opposite sides of the counter, so they're rooms.
    bar       = { key = "p", label = "Bar" },
    bartender = { parent = "bar", key = "b", label = "Behind the Bar" },
    patron    = { parent = "bar", key = "p", label = "At the Bar"     },

    -- ===== dance (tier 4) =====
    dance   = { key = "d", label = "Dance" },

    -- ===== animals (tier 4) =====
    -- The whole folder only exists when you ARE one, which is what the `when` says. Upstream hung
    -- `consume`, `rest`, `play`, `vocalize` and `environment` straight off the root, where they meant
    -- nothing to a person and cluttered the menu for everybody.
    --
    -- Every key inside is opened up, because an animal breaks all the human rules: it has no hands
    -- and no weapons, a horse is permanently "mounted" as far as the game is concerned, and a chicken
    -- flapping is a sprint.
    animal      = { key = "n", label = "Animal",
                    when = { isAnimal = true, onMount = allow, isSprinting = allow,
                             isSwimming = allow, hasWeapon = allow,
                             hasPrimaryWeapon = allow, hasSecondaryWeapon = allow } },
    consume     = { parent = "animal", key = "e", label = "Eat & Drink" },
    rest        = { parent = "animal", key = "r", label = "Rest"        },
    play        = { parent = "animal", key = "p", label = "Play"        },
    vocalize    = { parent = "animal", key = "v", label = "Vocalize"    },
    environment = { parent = "animal", key = "g", label = "Ground"      },

    -- ===== medical (tier 4) =====
    -- The injuries are things you're WEARING, not things you're doing, so they get their own room
    -- rather than sitting next to "Bandage" as if they were peers.
    medical = { key = "m", label = "Medical" },
    injured = { parent = "medical", key = "i", label = "Injured" },

    -- ===== work =====
    fire = { parent = "work", key = "f", label = "Fire" },

    -- ===== gesture =====
    talk_positive       = { parent = "gesture", key = "a", label = "Talk (Positive)",
                            when = { onMount = allow } },
    talk_negative       = { parent = "gesture", key = "d", label = "Talk (Negative)",
                            when = { onMount = allow } },
    react               = { parent = "gesture", key = "r", label = "React",
                            when = { onMount = allow } },
    greet               = { parent = "gesture", key = "g", label = "Greet",
                            when = { onMount = allow } },
    wave                = { parent = "gesture", key = "w", label = "Wave",
                            when = { onMount = allow } },
    salute              = { parent = "gesture", key = "s", label = "Salute",
                            when = { onMount = allow } },
    signal_left         = { parent = "gesture", key = "z", label = "Signal Left",
                            when = { onMount = allow } },
    signal_right        = { parent = "gesture", key = "x", label = "Signal Right",
                            when = { onMount = allow, hasWeapon = allow,
                                     hasPrimaryWeapon = allow, hasSecondaryWeapon = allow } },
    rock_paper_scissors = { parent = "gesture", key = "m", label = "Rock Paper Scissors",
                            when = { onMount = allow } },
})
