# tools/ — offline scenario lint

Catches the boring config failures **without a game restart**: it loads `lib/*.lua` with a stubbed
`da_anims` API and re-runs the registry's own checks (roles, one idle, rows with a dict and an anim,
menu targets that exist, `when` keys that are real keywords) plus the trie's key-collision rule
(two options may share a key only if BOTH carry a condition).

It is not a substitute for `testrun @anim` — it never touches the game. It just means a typo costs
five seconds instead of a refresh, a restart, and a client test run.

```bash
cd "resources/[da]"
T=$(mktemp -d); mkdir -p "$T/lib"
for f in da_anims/lib/*.lua da_anims/src/data/tag_cl.lua da_anims/src/data/music_cl.lua; do
    python3 da_anims/tools/dehash.py "$f" "$T/lib/$(basename "$f")"
done
lua5.4 da_anims/tools/lint_scenarios.lua "$T"/lib/tag_cl.lua "$T"/lib/music_cl.lua "$T"/lib/*.lua
```

`tag_cl.lua` and `music_cl.lua` go first because the configs read them at load: banjo.lua and
guitar.lua call `Music.install` to get their song timelines and menu folders.

`dehash.py` exists because `` `weapon_unarmed` `` (FiveM's hash literal) is not Lua and stock `lua5.4`
won't parse it — it rewrites those to a number, leaving strings and comments alone.

**Keep the keyword list in sync.** The lint's `KNOWN` table mirrors `src/core/condition_cl_ctl.lua`;
if you add a condition keyword there and not here, the lint will reject a config the game accepts.
