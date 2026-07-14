-- The guard (issue 07). `AnimUtil.MonitorIdleAnim`, owned by the ACTIVATION rather than a
-- module-level `IsHolding` global.
--
-- Two things change beyond the rewrite:
--
-- 1. It is tied to `activationId`, so a stale guard thread from a finished run cannot ragdoll the
--    player midway through the NEXT scenario. The old one keyed on a global holding the dict+anim
--    strings, which two scenarios could easily share.
-- 2. On break it ends the run through the run's own cleanup with `reason = "guard"`. It does NOT
--    reach into a prop table and detach by hand — that was a second, divergent copy of the cleanup
--    logic, and it's why props leaked when a guard broke.
--
-- Guards handle CONTINUOUS violations. `lookup` rows (Phase 2) handle point-in-time checks. Both,
-- doing different jobs — don't collapse them.
local Core = AnimsCore

local Guard = {}
Core.guard = Guard

local IS_PED_LASSOED        = 0x9682F850056C9ADE
local IS_PED_BEING_HOGTIED  = 0xD453BB601D4A606E
local IS_PED_HOGTIED        = 0x3AA24CCC0D451379
local IS_PED_BEING_GRAPPLED = 0x3BDFCF25B58B0415
local IS_PED_CLIMBING_LADDER= 0x59643424B68D52B5
local IS_PED_ENTERING_TRANS = 0x1D46B417F926D34D
local IS_PED_CROUCHED       = 0xD5FE956C70FF370B

local function native(hash, ped) return Citizen.InvokeNative(hash, ped) end

-- Returns: violated?, settleMs, stumble?  (stumble = ragdoll them; otherwise just drop out)
local function violation(cfg, ped)
    local hasWeapon, weaponHash = GetCurrentPedWeapon(ped)

    if IsPedDeadOrDying(ped) then return true, 0, false end

    if IsPedFalling(ped) or native(IS_PED_LASSOED, ped)
        or native(IS_PED_BEING_HOGTIED, ped) or native(IS_PED_HOGTIED, ped) then
        return true, 0, true
    end
    if native(IS_PED_BEING_GRAPPLED, ped) then return true, 0, false end

    if cfg.canSprint == false and IsPedSprinting(ped) then return true, 100, true end
    if cfg.canRun == false and IsPedSprinting(ped)     then return true, 100, true end
    if cfg.canRun == false and IsPedRunning(ped)       then return true, 400, true end

    if not cfg.allowWeapon and ((hasWeapon and weaponHash ~= `weapon_unarmed`) or IsPedInMeleeCombat(ped)) then
        return true, 0, false
    end
    if cfg.canJump == false and IsPedJumping(ped) then return true, 140, true end
    if cfg.canClimb == false and (IsPedClimbing(ped) or native(IS_PED_CLIMBING_LADDER, ped)
        or IsPedVaulting(ped)) then
        return true, 400, true
    end
    if cfg.canRide == false and (IsPedOnMount(ped) or IsPedSittingInAnyVehicle(ped)
        or IsPedOnVehicle(ped) or native(IS_PED_ENTERING_TRANS, ped)) then
        return true, 0, true
    end
    if cfg.canCrouch == false and native(IS_PED_CROUCHED, ped) then return true, 0, false end

    return false
end

-- Arm the guard for one activation. Returns immediately; the thread dies on its own when the
-- activation is superseded — the absence of the thread is the check, so nothing else has to know.
Guard.arm = function(run, state)
    local cfg = state.guard
    if not cfg then return end

    local activationId = run.activationId
    run.guardArmed = cfg

    Citizen.CreateThread(function()
        while run.activationId == activationId do
            local ped = run.ped
            if not DoesEntityExist(ped) then return end

            if cfg.speed and cfg.speed < 1.0 then SetPedMaxMoveBlendRatio(ped, cfg.speed) end

            local broke, settle, stumble = violation(cfg, ped)
            if broke then
                if settle > 0 then Citizen.Wait(settle) end
                if run.activationId ~= activationId then return end   -- exited during the settle

                if stumble then
                    local cutoff = GetGameTimer() + 3000
                    while not CanPedRagdoll(ped) and GetGameTimer() < cutoff do
                        Citizen.Wait(0)
                        ClearPedTasksImmediately(ped)
                    end
                    SetPedToRagdoll(ped, 2000, 2000, 0, false, false, false)
                end

                -- One cleanup path. The guard states WHY and hands off; it does not tear anything
                -- down itself.
                Core.run.finish("guard", { dropProps = cfg.dropProps ~= false })
                return
            end

            Citizen.Wait(100)
        end
    end)
end
