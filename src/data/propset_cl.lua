-- Propsets: model + bone + offsets for an attachable prop, named so a config never repeats them.
--
-- Sex variants are DATA. A `female` sub-table is an OVERRIDE layered over the base entry (so it
-- only states what differs), and the entity registry applies it at attach time — which is how
-- `IsPedMale` leaves the config files entirely.
--
-- A nested table that isn't `female` is a named variant, addressed by a dotted path from a row:
-- `attach = "Ledger.FemaleGrab"`.

Propset.Pencil = {
    objectHash = `p_pencil01x`,
    bone       = "PH_R_Hand",
    fadeIn     = true,
    female = { position = vec3(-0.01, -0.01, 0.0) },
}

Propset.Ledger = {
    objectHash = `p_cs_ledgersmall01x`,
    bone       = "PH_L_Hand",
    fadeIn     = true,
    -- The grab pose the female enter/exit anims need. A variant, not a sex override — the timeline
    -- moves the prop into it at a specific offset and back out again.
    FemaleGrab = {
        objectHash = `p_cs_ledgersmall01x`,
        bone       = "PH_L_Hand",
        fadeIn     = true,
        position   = vec3(0.0, 0.075, 0.0),
    },
}
