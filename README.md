# da_anims

Animation scenario system for RedM. **Over 100 scenarios** across 17 categories, browsable
in game from a keyboard-driven menu, with availability that reacts to what your
character is actually doing.

Replaces [`da_xanims`](https://github.com/daggre/da_xanims) — see
[Migrating from da_xanims](#migrating-from-da_xanims).

---

## For players

Press **X**. A menu opens bottom-right; each row shows a name and the key that picks
it. Press the key to drill into a folder or start a scenario.

| Key | Folder | | Key | Folder |
|---|---|---|---|---|
| `1` | Favorites | | `a` | Gesture |
| `s` | Stand | | `k` | Smoke |
| `t` | Sit | | `f` | Food & Drink |
| `e` | Squat | | `b` | Bar / Horseback |
| `q` | Lean | | `d` | Dance |
| `w` | Work | | `n` | Animal |
| `g` | Music | | `m` | Medical |
| `h` | Hostage | | `v` | Weapon |

Once a scenario is running, **X** reopens the menu in context — from there you can
trigger fidgets, transition to a related scenario, or press **X** again to exit
gracefully (your character plays the exit animation rather than snapping out of it).

Hold **X** instead of tapping it for mouse/cursor navigation.

The menu only lists what is valid right now. Mounted, swimming, holding a longarm, in
the snow, carrying a cigarette — each changes what appears. An empty menu is not a bug.

Star a scenario to put it in **Favorites**, and rebind any key you like; both persist
per player.

---

## Install

Requires [`da_log`](https://github.com/daggre/da_log) and
[`da_lib`](https://github.com/daggre/da_lib).

```cfg
ensure da_log
ensure da_lib
ensure da_anims
```

No framework, database, or inventory system required. If you run VORP, set
`setr framework "VORP"` and the condition engine will ask your inventory what the
player is carrying.

---

## For developers

### Adding a scenario

Every animation is one `da_anims.scenario(id, cfg)` call in a file under `lib/`.
Configs are **data** — no game natives, no callbacks that hand tables back to the
engine. Whole files in `lib/` contain zero functions.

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

`dict = "@enter"` is a suffix of the scenario's `dict`. Anything not starting with `@`
is an absolute dict name; a row with no `dict` uses the scenario's.

**The registry validates at registration and refuses to register on error.** A typo is a
red line in the console naming the scenario, the state and the row — not a nil-index
crash ten seconds into play. If a scenario is missing from the menu, read the console
first.

Full reference: **[docs/CONFIG.md](docs/CONFIG.md)**.

### Authoring in game

[`da_dev`](https://github.com/daggre/da_dev) has an animation editor that previews
scenarios live, wires up props with a placement gizmo, and exports a config you can
paste straight into `lib/`. It is by far the fastest way to build one, and it does not
require knowing any of the above.

### Console commands

`da_anims` registers a CLI tree. In the client console:

| Command | What it shows |
|---|---|
| `anims state` | The active run: state, layers, entities, guard |
| `anims list` | Every registered scenario, and whether its `when` passes right now |
| `anims cond` | Every condition keyword, its current value and cache age |
| `anims props` | Every registered entity, including persistent ones |
| `anims play <id> <state>` | Queue a state by hand |
| `anims stop` | Graceful exit |
| `anims menu reset` | Clear the player's key/favorite overrides |

`anims list` is the one to reach for first — it answers "why isn't this in my menu."

### Exports

The resource exposes a read/control surface for other resources: `animsList`,
`animsMenuTree`, `animsMenuHide`, `animsMenuHideTag`, `animsMenuRekey`,
`animsMenuFavorite`, `animsRegisterLive`, `animsUnregisterLive`, `animsSerialize`, and
more. `animsRegisterLive` registers a scenario at runtime without a restart — it is what
the `da_dev` editor drives.

A scenario can gate itself on another resource being present with
`requires = "da_ranching"`, which compiles to a condition.

---

## Migrating from da_xanims

`da_anims` is a rewrite, not an upgrade — the config format changed. `da_xanims`
kept its menu tree in a structure the configs could not see; here the tree lives in
`src/data/tag_cl.lua` and a scenario only names the tag it belongs to.

Run both and you will get two menus fighting over **X**. Pick one:

```cfg
# ensure da_xanims     <- remove
ensure da_anims
```

`da_xanims` is deprecated and will not receive further work. Existing scenario configs
need porting by hand; `docs/CONFIG.md` is the mapping, and the scenarios in `lib/`
are worked examples of every feature.

---

## Documentation

- **[docs/CONFIG.md](docs/CONFIG.md)** — the scenario config reference
- **[docs/EXIT-AWAITS.md](docs/EXIT-AWAITS.md)** — how exits and awaits resolve

## Support

Questions, bug reports, or help getting set up — the **[da.dev Discord](https://discord.com/invite/JgteBpXGaA)**
is the fastest way to reach me. GitHub issues on this repo work too.

## License

[MIT](LICENSE) © daggre_actual
