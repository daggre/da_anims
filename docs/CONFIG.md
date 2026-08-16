# da_anims — scenario config cheat sheet

Every animation in the library is a **scenario**: one `da_anims.scenario(id, cfg)` call, in a file
under `lib/`. This is the reference for what goes in `cfg`.

Two things to know before anything else:

1. **Configs are data.** No `IsPedMale`, no `GetInteractData`, no hook that returns a table the
   engine reads back. Availability is `when`, sex variants are propset data, steering is `ctx:go()`.
   Whole files (`squat.lua`, `stand.lua`) contain zero functions.
2. **The registry validates at registration and REFUSES to register on error.** A typo is a red line
   in the console naming the scenario, the state and the row — not a nil-index crash ten seconds
   into the game. If a scenario isn't in the menu, check the console first.

---

## The shape

```lua
da_anims.scenario("stand_badass", {
    name = "Thumbs In Beltloops",             -- what the player reads
    menu = { stand = { key = "q" } },         -- which folder, which key
    when = { has_cigarette = true },          -- when it's available
    dict = "amb_misc@world_human_stand_impatient@male_a",

    states = {
        enter = { role = "enter", next = "idle",
                  anims = { { dict = "@enter", anim = "enter" } } },

        idle  = { role = "idle",
                  anims = { { dict = "@base", anim = "base", flag = Flag.Loop } },
                  menu  = { { fidget = "cough", key = "c", label = "Cough" } } },

        cough = { role = "fidget",
                  anims = { { dict = "@idle", anim = "idle_a" } } },

        exit  = { role = "exit",
                  anims = { { dict = "@exit", anim = "exit" } } },
    },
})
```

`dict = "@enter"` is a **suffix** of the scenario's `dict` (the `@` is kept — RDR3 dict names already
use it as a separator). Anything not starting with `@` is an absolute dict name. A row with no `dict`
at all uses the scenario's.

---

## Scenario keys

| key | meaning |
|---|---|
| `name` | Display name. Defaults to the id, which is never what you want a player to read. |
| `menu` | Placement: `{ <tag> = { key = "q" } }`. The tag names the folder (see `src/data/tag_cl.lua`); `root` hangs it off the root menu with no drill-in. A scenario may be placed in more than one folder. |
| `when` | Availability. See **Conditions**. |
| `requires` | `requires = "da_ranching"` — compiles to a condition that the resource is started. |
| `dict` | The default anim dict, and the base for every `"@suffix"`. |
| `defaults` | Row defaults any row may override: `flag`, `ikFlags`, `taskFilter`, `blendIn`, `blendOut`, `rate`. |
| `props` | Prop declarations: `{ banjo = { propset = "Banjo" } }`. |
| `actors` | Ped declarations, for scenarios with a second character. Supported by the engine (a row's `actor` targets one); **nothing in `lib/` uses it yet**, so you'd be the first. |
| `effects` | Applied on entry. See **Effects**. |
| `states` | Required. At least one. |

---

## States and roles

`role` is required and must be one of five. Roles are **explicit** — a state called `exit_front` is
not an exit unless it says so.

| role | what it does when its timeline ends |
|---|---|
| `enter` | Goes to `next`, or the idle. A scenario with only an enter runs it and ends. |
| `idle` | **Parks.** The menu opens from here. **Exactly one per scenario** — more is a registration error. |
| `fidget` | Returns to the idle (or `next`). |
| `transition` | Bridges to **another scenario** — needs `to = "<scenario id>"`. Lands on the target's *idle*; its enter is skipped, and the run (and its props) survive. |
| `exit` | Ends the run. |

### State keys

| key | meaning |
|---|---|
| `role` | Required. |
| `anims` / `props` / `events` | The three timeline tracks. All optional. |
| `await` | How long the **queue** blocks here. See **Timing**. |
| `loop` | `{ from = <ms> }` — a loop region. See **Timing**. |
| `next` | Which state to go to. Defaults to the idle. |
| `nextBlendIn` | Override the `blendIn` of whatever this state hands off to, for that one handoff. See **Timing**. |
| `to` | Transition target scenario. `transition` only. |
| `menu` | The in-scenario menu. Idles mostly. See **Menus**. |
| `when` | Gates the state (a menu entry pointing at it, and `play(id, stateId)`). |
| `guard` | Watch the player and break the run if they misbehave. See **Guards**. |
| `effects` | Applied on entry to this state. |
| `onEnd` | Hook, fired when the state ends. Gets `ctx`. |
| `onAbort` | The **id of a state** to run instead of a hard cancel — a short "get me out of this" sequence for committed states (banjo's 6.6s enter). Not a function. |

---

## Timing — the four numbers

This is the part that most repays understanding. `hold` and `await` were one field in the old system
and that was the root of most of its bugs.

| | |
|---|---|
| **`at`** | *Row* offset in ms from the start of the state. Rows across all three tracks fire in one merged, sorted order. Defaults to `0`. |
| **`hold`** | How long **this anim row** plays. `-1` (the default) = its natural end, or forever if it loops. |
| **`await`** | How long the **state** blocks before the queue advances. Nothing to do with the rows. |
| **`loop`** | Rewind marker. |

A row whose `hold` outlives the state's `await` is **fire-and-forget** — it keeps playing, it's
tracked in the run's layer set, and it's stopped with its own `blendOut` at cleanup.

**`await` has four forms:**

- **a number** — block that many ms.
- **`"auto"`** — **measure the anim and use its real length.** See below.
- **`false`** — advance immediately; the rows keep playing behind you.
- **omitted** — block until the state's *primary* row (the first non-upper-body one) actually
  finishes playing, polled off `IsEntityPlayingAnim`. There's a 30s cutoff so a looping row can't
  block forever.

### `await` is a cutoff, not a delay

Worth saying plainly, because it's the mistake the ported library made ~60 times. When `await`
elapses the state ends — and on a one-shot gesture that means the run finishes and `stopLayers`
blends every row out. **A short `await` truncates the animation.**

da_xanims' `duration` was not that. The same number was handed to `TaskPlayAnim` as the *play*
duration *and* used as the queue wait, with a monitor loop re-tasking the anim whenever it stopped.
Porting those hand-set numbers across as `await` gave them a meaning they never had, which is why a
600ms wave blended out halfway through a two-second animation.

### `await = "auto"` — measure it

```lua
await = "auto"                      -- the anim's real length, minus 250ms
await = { auto = true, trim = 0 }   -- the full natural length
await = { auto = 0.8 }              -- 80% through
```

Reads the primary row's length with `GetAnimDuration` and hands control back **slightly before** the
natural end. That early exit is the house preference: the blend eases you back into player control
instead of pinning you in place through the tail of an exit. `at` is added back on, so a row that
starts 400ms in doesn't finish until 400ms later than its length.

`{ auto = 0.8 }` is the banjo handoff — the idle's loop takes over the last 20% of the sit-down
rather than waiting it out.

If the engine can't measure the anim (a typo'd name), it logs and falls back to the poll rather than
advancing instantly.

**Omitted `await` — the poll.** With no `await` at all the state ends when its **last row** (by offset,
skipping looping rows) finishes playing, so a state is never over while it still has rows on the clock.
Note the asymmetry with `auto`, which measures the **primary** row — "how long is this animation" and
"when is this state over" are different questions, and a multi-row state answers them differently.

> **Measure one yourself:** `/anims len <dict> <anim>`, or `/anims len <scenarioId>` for every row in
> a scenario checked against its `await`. **`/anims audit`** sweeps the whole library and lists every
> state whose `await` cuts its anim short.

**`loop = { from = <ms> }`** makes the state a loop region: after `await` (which is now the **cycle
length**, and must be a number) elapses, the driver rewinds to `from` and replays every row at or
after it. A looping state **never advances the queue** — it parks like an idle until the player picks
something else. This is how an endless instrument style works.

### `nextBlendIn` — the blend depends on where you came from

`blendIn` is declared by the state being **entered**, and one number can't serve two ways in. The idle
below is entered twice: from the slow, weighty `enter` it should ease in *underneath* it, and from a
fidget a second later it should snap straight back on. Author it soft and every return from a fidget
crawls (the fidget's `blendOut` is overtaken by a `blendIn` ramping from nothing, and the ped floats
between poses); author it fast and the enter's last second is stepped on.

So the state you're **leaving** gets to override the arrival blend of the state you're entering:

```lua
enter = {
    role = "enter", await = 7500, next = "idle",
    nextBlendIn = 0.75,             -- the idle eases in under THIS handoff only
    anims = { { dict = "@stand_enter", anim = "enter_back_rf", blendIn = 1.0 } },
},
idle = {
    role  = "idle",
    anims = { { dict = "@base", anim = "base", flag = Flag.Loop, blendIn = 3.0 } },
},                                  -- 3.0 is what the fidget path still gets
```

This is the old `nextBlendInSpeed`. **Any** state may declare it — an enter, an idle handing off to a
fidget, a fidget returning, a `transition` landing on another scenario's idle — and it applies to
whatever that state hands off to:

- **one handoff, then gone.** The next state entered after that clears it, so it can never leak into
  a path it wasn't authored for.
- **arrival rows only** (`at = 0`) — those are the rows cross-fading with the outgoing anim's last
  frame. A row later in the timeline keeps its own `blendIn`.
- a positive number, or a binding.

> **See it:** `/anims state` prints the blend every live layer was played with, and names the forced
> arrival value when one is in play. In the **anim editor** it's the `next blend-in` field — on the
> state card, and again under a `handoff` separator on every anim row of that state (one value, edit
> it from wherever you're working). The arriving state's `at = 0` row shows a dimmed
> `↳ arrives at 0.5 from enter` naming whoever overrides it. Previews are seeded from the predecessor,
> so what you preview is what the player gets. Background in
> [ADR-0014](../docs/adr/0014-anim-playback-blend-and-handoff.md).

---

## The `anims` track

```lua
anims = {
    { at = 0, dict = "@base", anim = "base", flag = Flag.Loop },
    { at = 400, anim = "idle_a", flag = Flag.Move, taskFilter = "headonly_filter" },
}
```

| key | meaning |
|---|---|
| `at` | Offset, ms. Default `0`. |
| `dict` / `anim` | `anim` is required. `dict` falls back to the scenario's. |
| `hold` | Play duration. Default `-1` (natural end). |
| `flag` | Animation flags. See below. |
| `clearLayers` | `true` stops the ped's upper-body layer as this row starts. How a full-body row interrupts a **looping** upper-body one — the two slots are independent, so it otherwise plays on over the top. |
| `blendIn` | Default **3.0**. |
| `blendOut` | Default **0.5**. Positive. |
| `rate` | Playback rate. Default `0.0` (normal). |
| `ikFlags` | `AIK_*` bits, from `da_lib/data/flags_aik.lua`. |
| `taskFilter` | Bone-mask name, e.g. `"headonly_filter"`, `"rightarm_nospine_filter"`. `false` opts a row out of an inherited one. |
| `actor` | Play this row on a declared actor instead of the player. |
| `when` | Gate the row. This is how `isMale` stays out of the config body. |

### Flag presets

Built from `da_lib`'s canonical `AF_*` table, so the names can't drift. Every raw `Flag.AF_*` is also
available.

| preset | what it is |
|---|---|
| `Flag.Loop` | Loop the anim. |
| `Flag.HoldLastFrame` | Freeze on the last frame. |
| `Flag.UpperBody` | Upper body only. |
| `Flag.DontSuppressLoco` | Keep locomotion under the anim — you walk while doing it. |
| `Flag.LoopLoco` | Loop + DontSuppressLoco. |
| `Flag.Move` | Upper-body + secondary: **a layer that leaves the player in control**. |
| `Flag.MoveLoop` | `Move` + Loop. |
| `Flag.MoveHigh` | `Move` + upper-body tags (drops the lower spine). |
| `Flag.MoveHighLoop` | The common one for a layered idle. |

> **One primary + one layer per ped, per instant** (ADR-0013). A row carrying `UpperBody` is a
> *layer*; anything else is *primary*. Two rows of the same kind on the same actor at the same `at`
> means one silently evicts the other — the registry **refuses** it. Rows that supersede each other
> over *time* are fine, and normal.

---

## The `props` track

Declare once on the scenario, then act on it in the timeline:

```lua
props = { banjo = { propset = "Banjo" } },
...
props = {
    { at = 1200, prop = "banjo", attach = "Banjo.SitHoldFemale", when = { isMale = false } },
    { at = 4000, prop = "apple", expression = { add = -0.15 } },
    { at = 9000, prop = "cigarette", detach = { velocity = -1.0, settle = 5000, discard = true } },
}
```

**Declaration:** `{ propset = "Banjo", actor = "<name>", persist = true }`. `persist` makes it
outlive the run (light a cigarette, then play the banjo with it still in your mouth); otherwise it's
scenario-scoped and the transition diff cleans it up.

**Row actions** — these are *exclusive*, one per row:

| key | meaning |
|---|---|
| `spawn` | Put it in the **world**, not a hand: `{ angle = 133.5, dist = 0.708, z = -1.0 }`. |
| `attach` | Into a hand. A propset ref (`"Banjo.SitHoldFemale"`), `true` for the declared default, or a binding. |
| `detach` | Drop/throw it: `{ velocity = -1.0, settle = 5000, discard = true }`. |
| `discard` | Delete it outright. |
| `anim` + `dict` | Play an animation on the **prop itself**. Also takes `loop`, `stayInAnim`. |

**`expression`** is not exclusive — it *rides* whatever else the row did. `0.7` sets the model's DOF
morph, `{ add = -0.15 }` moves it. This is the apple being eaten, the bowl emptying.

> **`detach` + a row-level `discard` is a registration error.** It reads as "throw it, then delete
> it" but the discard wins and the prop vanishes out of the hand — the throw never plays. Nest it:
> `detach = { ..., discard = true }`.

**Propsets** (`src/data/propset_cl.lua`) hold `objectHash`, `bone`, `position`, `rotation`,
`fadeIn`. A `female` sub-table is an **override layered over the base**, applied at attach time — so
sex variants never reach a config. Any other nested table is a named variant, addressed by a dotted
path (`"Ledger.FemaleGrab"`).

---

## The `events` track

Two kinds of row.

**`run = fn(ctx)`** — a side effect at an offset. The engine never reads its return value.

**`lookup`** — resolve a world target *at fire time*:

```lua
events = {
    { at = 0,    lookup = "waterTrough", into = "trough", onFail = "abort" },
    { at = 3000, lookup = "waterTrough",                  onFail = "exit"  },   -- re-verify
    { at = 4000, run = function(ctx) fill(ctx.trough.entity) end },
}
```

| key | meaning |
|---|---|
| `lookup` | An interact type from `da_lib/data/interact.lua`. Validated at registration. |
| `kind` | Defaults to `"interact"`. |
| `radius` | Search radius. |
| `into` | Bind the hit onto `ctx` under this name. No `into` = a pure re-verification. Can't collide with a ctx method. |
| `onFail` | `abort` (nothing played, bail clean) / `exit` (run the exit timeline) / `idle` (back to the idle) / `skip` (carry on). Default `abort`. |

> **Why both this and an `interact*` condition?** The condition gates the **menu** ("a trough is
> near"). But that was true when the menu *opened*, and the player has since walked three metres and
> picked an option. The `lookup` row is the authoritative check. Two mechanisms, deliberately.

### `ctx`

Handed to every hook. Every method self-checks against the activation it was made for — a stale call
is a no-op, never a corruption.

| | |
|---|---|
| `ctx.args` | Plain data from whoever called `play`. |
| `ctx.data` | Scratch owned by the scenario's hooks. The engine never reads it. |
| `ctx.scenario` | The current scenario id. |
| `ctx:go(id)` | Jump to another state. (`goto` is a Lua keyword — hence `go`.) |
| `ctx:exit()` | Play the exit. |
| `ctx:abort()` | Hard stop. |
| `ctx:prop(name)` / `ctx:actor(name)` | Fetch a live entity. |
| `ctx:valid()` | Is this activation still current. |

**Steering is a call, not a return value.** Hooks return nothing.

---

## Menus

**Root placement** is the scenario's `menu` key (above). **In-scenario menus** are a state's `menu` —
fidgets, transitions and folders in *one list sharing one keyspace*, because a player picking an
option doesn't care which kind it is.

```lua
menu = {
    { fidget = "cough",     key = "c", label = "Cough" },
    { scenario = "banjo_song", key = "p", label = "Play a Song" },
    { folder = "songs", key = "f", label = "Songs", options = { ... } },   -- nests to any depth
}
```

Name a `fidget`, a `scenario` or a `folder` — never a bare id, so a fidget and a scenario sharing a
name can't silently collide. **Exit is appended automatically.**

- **`x` is RESERVED** for exit in an in-scenario menu. Don't use it.
- Two entries **may** share a key only if **both** are conditional (the male/female "Serve Bottle"
  pair). One unconditional entry sharing a key is a hard error.
- Keys are optional; the cursor is always a fallback.
- **`label` is optional and you usually want it** — without one the menu shows the raw state id
  (`opt.label or target`), so a fidget called `a_c` reads as "a_c".
- Ids prefixed `_test_` never reach the player's menu.

> **In the anim editor:** the entry lives on the idle, but you edit it from the **fidget's** card —
> `menu key` and `menu label`, with the id shown dimmed as the label you'd get by leaving it blank.
> Typing into either creates the entry on the idle if the fidget isn't on a menu yet (which is how a
> newly added fidget becomes reachable at all); an entry already inside a folder is edited in place.
> The owning state's card lists what its menu offers, one line per option, clicking through to the
> state each names.

---

## Conditions (`when`)

`when = { keyword = true | false | allow }`. Every key is validated at registration — **a typo is an
error, not a silently-false scenario.**

`allow` is a wildcard: "I don't care about this one". It exists because of the **default-deny list**.

> **Default-deny.** A scenario that says nothing about `onMount` still won't fire in the saddle. The
> gate is your `when` laid over: `onMount`, `isAnimal`, `isSwimming`, `isAiming`, `isSprinting`,
> `isMountSprinting`, `hasWeapon`, `hasPrimaryWeapon`, `hasSecondaryWeapon` — all `false`. That's why
> every talk gesture says `onMount = allow`.
>
> It applies to the **scenario gate only** — never to a state, a menu entry, or a timeline row. A
> row's `when = { isMale = false }` inside a horseback scenario must not inherit `onMount = false`.

### The vocabulary

**Player state:** `isDead` `isMale` `inWater` `isSwimming` `onMount` `isRunning` `isSprinting`
`isMountSprinting` `isAiming` `isAnimal` `isCrouched` `isOnFoot`

**Weapons:** `hasWeapon` `hasPrimaryWeapon` `hasSecondaryWeapon` `hasPrimaryKnife` `hasPrimaryHammer`
`hasPrimaryRevolver` `hasPrimaryPistol` `hasPrimaryShortarm` `hasPrimaryLongarm`
`hasAttachPointRightHip` (a sidearm actually hanging there to be drawn)

**Inventory:** `has_<item>` for every item in the list at the top of `condition_cl_ctl.lua` —
`has_cigarette`, `has_banjo`, `has_whiskey`, … Adding an item is one line there.

**Props you're holding:** `hasProp.<name>` — straight off the entity registry, so "flick away the
cigarette" is `when = { ["hasProp.cigarette"] = true }`.

**World / interacts:** the `interact*` / `pickup*` / `farm*` keywords derived from
`da_lib/data/interact.lua`, plus `canFarm<Type>` (the ground admits the tool *and* you haven't
cleared it) and `isInClearedVeg`.

**Plugins** add their own with `da_anims.conditions({ name = function(d) ... end })` — the
farming/ranching vocabulary lives with the plugin that owns it.

Run `/anims cond` in game to dump the live values.

---

## Guards

Continuous violations — the player sprints away, draws a weapon, gets lassoed. On break the run ends
through the *normal* cleanup path (`reason = "guard"`), so nothing leaks.

```lua
guard = { canRun = false, canRide = false, allowWeapon = false, speed = 0.6 },
```

| key | default | meaning |
|---|---|---|
| `canSprint` / `canRun` / `canJump` / `canClimb` / `canRide` / `canCrouch` | allowed | Set `false` to break the run when it happens. |
| `allowWeapon` | `false` | Drawing a weapon breaks the run. |
| `speed` | — | Cap the move-blend ratio (`< 1.0`). |
| `dropProps` | `true` | Drop what you're holding when the guard breaks. |

Death, falling, being lassoed/hogtied/grappled always break the run. Some breaks ragdoll you
(sprinting, jumping, climbing, mounting); others just drop you out.

Guards handle **continuous** violations; `lookup` rows handle **point-in-time** checks. Different
jobs — don't collapse them.

---

## Effects

Declarative. `effects = { stamina = -10, hunger = 15 }` — values are **deltas**.

| key | what it touches |
|---|---|
| `health` `stamina` `deadeye` | The attribute **cores** (the inner rings). |
| `hp` | Actual health. Not the same as the `health` core, and the distinction is real. |
| `hunger` / `thirst` | The **framework's** inventory-side stats, via `API`. |
| `drink = true` | Hands off to `API.drink()`. |

---

## Bindings

Any row value can be a binding instead of a literal — that's how one scenario serves six stews:

```lua
rate   = { from = "args.skill", min = 0.8, max = 1.4, default = 1.0 },
attach = { from = "args.propset", default = "Stew" },     -- -> "Bowl.Cobbler"
```

`from` is a dotted path into the run (`args.*`, `data.*`). `min`/`max` clamp. Non-numeric values are
fine (a propset name is a name, not a quantity) *unless* the binding declares `min`/`max`, which is
an assertion that it wanted a number.

---

## Playing one from code

```lua
da_anims.play(scenarioId, stateId, args)   -- args must be plain serializable data
da_anims.exit()                            -- graceful: plays the exit
da_anims.cancel()                          -- hard stop (honours onAbort)
da_anims.forceStop()                       -- the escape hatch: clears the ped regardless of state
da_anims.state()
da_anims.releaseProp(name)
```

Entering a scenario while one is running **exits the active one first** — a rule of the queue, not a
special case.

---

## Console

| | |
|---|---|
| `/anims menu` | Open the menu (`--cursor`, `--configure`). |
| `/anims list` | Every registered scenario. |
| `/anims play <id> [state]` | Play one. |
| `/anims state` | What's running, and what's *really* on the ped versus what we think is. |
| `/anims cond` | Dump the live condition values. |
| `/anims props` / `/anims props clear` | Live props, and delete them. |
| `/anims stop` | Graceful exit. |
| `/anims reset` | Normal cleanup. |
| `/anims force` | Clear the ped's tasks even with no run tracked — for when you're stuck. |
| `/anims menu reset` | Clear the player's menu preferences (hides, rekeys, favourites, theme). |
| `testrun anims` / `testrun anims_menu` | The da_test suites. |

---

## The five mistakes worth naming

1. **Two idles.** Exactly one, or the registry refuses. Which idle a fidget returned to used to be
   decided by Lua's internal hash order.
2. **`await` where you meant `hold`.** `await` blocks the *queue*; `hold` is how long the *anim*
   plays. A row that outlives its state is legal and often intended.
3. **Two upper-body rows at the same `at`.** One silently evicts the other. Refused at registration.
4. **`detach` + `discard` on one row.** Silently deletes instead of throwing. Nest the discard.
5. **A `when` keyword that doesn't exist.** Now a registration error — but only because it used to be
   a scenario that never appeared and never said why.
