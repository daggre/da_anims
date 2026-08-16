fx_version 'cerulean'
games {'rdr3'}
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

author 'daggre_actual'
description 'Animation scenario system (replaces da_xanims)'
version '1.0.0'
lua54 'yes'

shared_scripts {
    '@da_log/log_sh.lua',
    '@da_lib/features/cli/cli_sh.lua',
    '@da_lib/features/kvp/kvp_sh.lua',
}

client_scripts {
    -- da_lib data the engine and the configs read
    -- keyHash: da_control and the mode controller both resolve key NAMES ("x", "alt") through it,
    -- so the menu's keybinds are dead without it — `dat.keyHash` is nil, not empty.
    '@da_lib/data/key.lua',
    '@da_lib/data/flags_af.lua',
    '@da_lib/data/flags_aik.lua',
    '@da_lib/data/taskFilter.lua',
    '@da_lib/data/animation.lua',
    '@da_lib/data/object.lua',
    '@da_lib/data/ped.lua',
    -- Weapon groups, so the condition batch can answer "is that a longarm?" from DATA rather than
    -- from the 250 lines of hard-coded weapon hashes issue 06 deletes.
    '@da_lib/data/weapon.lua',
    '@da_lib/data/animal.lua',
    -- The interact vocabulary. The condition batch derives its `interact*` / `pickup*` / `farm*`
    -- keyword NAMES from this, so they exist before any resource registers an interact — load
    -- order can't decide whether a keyword is real.
    '@da_lib/data/interact.lua',

    -- da_lib features the engine sits on
    '@da_lib/features/util/util_cl.lua',
    '@da_lib/features/condition/condition_cl.lua',
    -- The interact registry: phase one of the two-phase target check (the keywords that gate the
    -- menu) and phase two (the `lookup` row that resolves the target at fire time).
    '@da_lib/features/interact/interact_cl.lua',
    '@da_lib/features/anim/anim_cl.lua',
    '@da_lib/features/object/object_cl.lua',
    '@da_lib/features/control/control_cl.lua',
    '@da_lib/features/mode/mode_cl.lua',
    '@da_lib/features/trie/trie_cl.lua',
    '@da_lib/features/nui/nui_cl.lua',
    -- The instrument songs are anim timelines played against a networked audio stream.
    '@da_lib/features/audio/audio_cl.lua',

    -- API stack: the condition batch asks the inventory what the player is carrying.
    '@da_lib/features/api/api_sh.lua',
    '@da_lib/features/api/default/default_cl.lua',

    -- The facade. Listed here because an @da_anims/... include only resolves for files
    -- the resource itself declares. In THIS runtime the controller overwrites it with the
    -- in-process API below — scenario hooks are real functions and can't cross an export hop.
    'anims_cl.lua',

    -- Controller. Runs once. Order matters: conditions register their names before the
    -- registry validates `when` keys against them.
    'src/core/core_cl_ctl.lua',
    'src/core/condition_cl_ctl.lua',
    'src/core/entity_cl_ctl.lua',
    'src/core/registry_cl_ctl.lua',
    'src/core/serialize_cl_ctl.lua',
    'src/core/timeline_cl_ctl.lua',
    'src/core/guard_cl_ctl.lua',
    'src/core/run_cl_ctl.lua',
    'src/core/queue_cl_ctl.lua',
    'src/core/api_cl_ctl.lua',
    'src/core/menu_cl_ctl.lua',
    'src/core/debug_cl_ctl.lua',

    -- Propsets (model + bone + offsets), read by the entity registry at attach time.
    'src/data/propset_cl.lua',
    -- The instrument SONG DATA (and the builder that turns a song into a timeline). Loads before
    -- the configs, because banjo.lua and guitar.lua hang the generated states off their own idles.
    'src/data/music_cl.lua',
    -- The menu's tag tree (where each folder hangs, its key, its label). Loads before the configs,
    -- so a scenario naming a tag always finds it declared.
    'src/data/tag_cl.lua',

    -- Scenario configs, compiled in. Plugin scenarios will glob in from plugin/**/lib/ once
    -- there are any; an empty glob is a manifest warning, so it's added with the first plugin.
    'lib/*.lua',
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/script.js',
    -- The 'old' theme: the hand-painted RDR panel from da_xanims. Only that theme's CSS references
    -- them, but a file the stylesheet asks for has to be declared here or the game won't serve it.
    'ui/fonts/RDRLino-Regular.ttf',
    'ui/img/rdr_menu_bg.png',
    'ui/img/rdr_menu_row.png',
    'ui/img/rdr_h_spacer.png',
    'ui/img/chev_r.png',
}

dependencies {
    'da_log',
    'da_lib',
}
