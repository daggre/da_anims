-- Shared internals for the da_anims controller. Every `*_cl_ctl.lua` file runs in this one
-- runtime and hangs its module off `Core`; nothing outside da_anims touches this table
-- (the public surface is the facade — see api_cl_ctl.lua).
log.debug("Initializing da_anims controller...")

local Core = {
    registry   = {},   -- scenarioId -> normalized scenario
    order      = {},   -- registration order, for stable listing
    tags       = {},   -- tag -> { parent, key, label, when } — the menu tree (src/data/tag_cl.lua)
    run        = nil,  -- the one active run (issue 02)
    nextRunId  = 1,
    nextActId  = 1,    -- activationId: globally monotonic, one per state entry
}

-- Animation flags, built from da_lib's canonical AF_ table so the names can't drift.
-- Configs read this as the global `Flag` (Flag.Loop, Flag.MoveHighLoop, ...).
local Flag = {}
for _, f in ipairs(dat.flags.anim) do
    Flag[f.name] = f.value                                -- AF_LOOPING, AF_UPPERBODY, ...
end
Flag.Loop             = Flag.AF_LOOPING
Flag.HoldLastFrame    = Flag.AF_HOLD_LAST_FRAME
Flag.NotInterruptable = Flag.AF_NOT_INTERRUPTABLE
Flag.UpperBody        = Flag.AF_UPPERBODY
Flag.Secondary        = Flag.AF_SECONDARY
Flag.UpperBodyTags    = Flag.AF_UPPERBODY_TAGS
-- Keeps the locomotion under the anim — you walk around while examining a revolver. Every
-- weapon-inspection anim in the base library carries it.
Flag.DontSuppressLoco = Flag.AF_DONT_SUPPRESS_LOCO
Flag.LoopLoco         = Flag.AF_LOOPING | Flag.AF_DONT_SUPPRESS_LOCO

-- The layered combos every config actually uses. `Move*` = an upper-body row that leaves the
-- player in control; `*High` adds UPPERBODY_TAGS (drops the lower spine).
Flag.Move         = Flag.UpperBody | Flag.Secondary
Flag.MoveLoop     = Flag.Move | Flag.Loop
Flag.MoveHigh     = Flag.Move | Flag.UpperBodyTags
Flag.MoveHighLoop = Flag.MoveHigh | Flag.Loop

-- Per ADR-0013 a ped holds one full-body row + one upper-body row, so the registry validator
-- has to know which kind a row is. A row carrying UPPERBODY is a layer; anything else is primary.
Core.isLayerFlag = function(flag)
    return (tonumber(flag) or 0) & Flag.UpperBody ~= 0
end

-- A LOOPING row has no natural end, so its "length" is one cycle, not a duration you can be cut
-- short of. Anything reasoning about whether an `await` truncates an anim has to skip these, or a
-- perfectly healthy idle loop reads as a 13-second truncation.
Core.isLoopFlag = function(flag)
    return (tonumber(flag) or 0) & Flag.AF_LOOPING ~= 0
end

-- ADR-0013: a ped holds one full-body row + one upper-body row. Two rows of the SAME kind firing
-- at the same instant on the same actor means one immediately evicts the other and silently
-- vanishes — that's a config bug, so refuse it. Rows that supersede each other over TIME are the
-- intended pattern (it's how banjo_sit's five-state scaffold collapses into one state), so only an
-- exact offset collision is an error.
Core.validateLayers = function(scenarioId, state)
    local seen = {}   -- actor -> at -> { primary = rowIndex, layer = rowIndex }
    local ok = true

    for i, row in ipairs(state.anims) do
        local actor = row.actor or "player"
        local kind  = Core.isLayerFlag(row.flag) and "layer" or "primary"

        seen[actor] = seen[actor] or {}
        seen[actor][row.at] = seen[actor][row.at] or {}
        local slot = seen[actor][row.at]

        if slot[kind] then
            log.error(("anims: scenario '%s': state '%s': anim rows %d and %d are both %s rows on " ..
                "'%s' at the same offset (%dms) — a ped holds one full-body and one upper-body row, " ..
                "so one of these would be silently evicted (ADR-0013)")
                :format(scenarioId, state.id, slot[kind], i, kind, actor, row.at))
            ok = false
        else
            slot[kind] = i
        end
    end
    return ok
end

Core.nextActivation = function()
    local id = Core.nextActId
    Core.nextActId = id + 1
    return id
end

_ENV.Flag = Flag
_ENV.AnimsCore = Core

-- The wildcard, for configs: `when = { onMount = allow }` means "mounted or not, don't care". It
-- exists because every scenario is gated by the default-deny list (see condition_cl_ctl), so
-- opting a single key OUT of that list needs a word. Resource-local global, like da_xanims'.
_ENV.allow = da_condition.allow

-- Propset definitions (hash + bone + offsets, with sex variants) live in src/data/. Declared here
-- so the entity registry can resolve a name against it even before any propset file has loaded.
_ENV.Propset = _ENV.Propset or {}
