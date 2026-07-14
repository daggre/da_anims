-- da_anims facade: the stateless stub each consuming resource includes
-- (`@da_anims/anims_cl.lua`). Every method forwards to the controller in da_anims via exports.
-- Carries no state itself.
--
-- Two things to know:
--
-- 1. This file is listed in da_anims's OWN fxmanifest. It has to be — an `@da_anims/...` include
--    only resolves for files the resource declares. Inside da_anims's runtime the controller then
--    overwrites `da_anims` with the in-process API (see src/core/api_cl_ctl.lua), because scenario
--    configs carry real hook FUNCTIONS and functions don't marshal across an export hop.
--
-- 2. `args` must be plain serializable data — no functions, no closures. That holds even for a
--    same-client caller, because the facade -> controller hop is a msgpack boundary, not just the
--    network one.
local Anims = {}

Anims.play        = function(scenarioId, stateId, args) return exports.da_anims:animsPlay(scenarioId, stateId, args) end
Anims.exit        = function() return exports.da_anims:animsExit() end
Anims.cancel      = function() return exports.da_anims:animsCancel() end
Anims.forceStop   = function() return exports.da_anims:animsForceStop() end
Anims.state       = function() return exports.da_anims:animsState() end
Anims.releaseProp = function(name) return exports.da_anims:animsReleaseProp(name) end

_ENV.da_anims = Anims
