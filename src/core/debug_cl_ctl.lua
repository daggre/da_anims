-- Debug + admin (issue 09).
--
-- da_xanims had exactly one command — `xanim_force_reset`, which nil'd globals and hoped. With
-- three or four anims stacked there was no way to ask the system what it thought was happening.
--
-- `/anims reset` runs THE SAME cleanup path as a normal run end (Core.run.finish). One cleanup
-- implementation, not two.
local Core = AnimsCore

local function line(fmt, ...) log.info((fmt):format(...)) end

cli.add_cmd("anims", { desc = "Animation scenarios" })

cli.add_subcmd("anims", "state", { desc = "The active run: state, layers, entities, guard",
    fn = function()
        local s = da_anims.state()
        if not s then line("anims: no active run") return end

        line("run %d  scenario=%s  state=%s (%s)  activation=%d",
            s.runId, s.scenario, tostring(s.state), tostring(s.role), s.activationId)
        line("  elapsed=%dms  state=%dms  rows fired=%d pending=%d",
            s.elapsed, s.stateElapsed, s.firedRows or 0, s.pendingRows or 0)
        -- The state we came from overrode this one's arrival blend (`nextBlendIn`). Worth a line:
        -- it's the one playback value that isn't in the config of the state you're looking at.
        if s.forcedBlendIn then
            line("  arrival blendIn forced to %.2f by the previous state's `nextBlendIn`",
                s.forcedBlendIn)
        end

        -- `playing` is a live IsEntityPlayingAnim, so a row we think is up but the engine already
        -- evicted (ADR-0013: a new upper-body row evicts the last) shows as playing=false here.
        line("  layers (%d):", #s.layers)
        for _, l in ipairs(s.layers) do
            line("    [%s] %s / %s  actor=%s  playing=%s  blendIn=%s",
                l.playing and "LIVE" or "dead", l.dict, l.anim,
                tostring(l.actor or "player"), tostring(l.playing),
                l.blendIn and ("%.2f"):format(l.blendIn) or "?")
        end

        line("  entities (%d):", #s.entities)
        for _, e in ipairs(s.entities) do
            line("    %s %s  entity=%s scope=%s bone=%s attached=%s",
                e.kind, e.name, tostring(e.entity), tostring(e.scope),
                tostring(e.bone), tostring(e.attached))
        end

        if s.guard then
            local checks = {}
            for k, v in pairs(s.guard) do checks[#checks + 1] = k .. "=" .. tostring(v) end
            line("  guard: %s", table.concat(checks, " "))
        else
            line("  guard: not armed")
        end
    end,
})

cli.add_subcmd("anims", "cond", { desc = "Every condition keyword, its value and cache age",
    fn = function()
        local values = Core.condition.fetch()
        local names = {}
        for _, n in ipairs(Core.condition.names()) do names[#names + 1] = n end
        table.sort(names)
        for _, n in ipairs(names) do
            line("  %-24s %s", n, tostring(values[n]))
        end
    end,
})

cli.add_subcmd("anims", "props", { desc = "Every registered entity, incl. persistent ones",
    fn = function()
        local n = 0
        for name, p in pairs(Core.entity.propList()) do
            n = n + 1
            line("  prop  %-16s entity=%s scope=%-10s bone=%-14s attached=%s run=%s",
                name, tostring(p.entity), tostring(p.scope), tostring(p.bone),
                tostring(p.attachedTo ~= nil), tostring(p.runId))
        end
        for name, a in pairs(Core.entity.actorList()) do
            n = n + 1
            line("  actor %-16s entity=%s scope=%-10s model=%s",
                name, tostring(a.entity), tostring(a.scope), tostring(a.model))
        end
        if n == 0 then line("anims: no registered entities") end
    end,
})

cli.add_subcmd("anims props", "clear", { desc = "Delete every registered entity",
    fn = function()
        Core.entity.clearAll()
        line("anims: entities cleared")
    end,
})

cli.add_subcmd("anims", "list", { desc = "Registered scenarios and whether `when` passes right now",
    fn = function()
        for _, id in ipairs(Core.list()) do
            local s = Core.get(id)
            local available = (not s.when) or Core.condition.check(s.when)
            local states = 0
            for _ in pairs(s.states) do states = states + 1 end
            line("  %-24s %-28s states=%d  available=%s",
                id, s.name, states, tostring(available))
        end
    end,
})

cli.add_subcmd("anims", "play", { desc = "Queue a state by hand",
    opt = {
        ["scenario"] = { desc = "Scenario id" },
        ["state"]    = { desc = "State id (default: the enter)" },
    },
    fn = function(args)
        if not args.scenario then log.error("anims: /anims play <scenario> [state]") return end
        da_anims.play(args.scenario, args.state)
    end,
})

cli.add_subcmd("anims", "stop", { desc = "Graceful exit (plays the exit anim)",
    fn = function() da_anims.exit() end,
})

-- In game the menu is a short-press X (keyboard) or a hold (cursor). This is the same open,
-- reachable without the keybind — and the only way into `configure`, which has no key of its own.
cli.add_subcmd("anims", "menu", { desc = "Open the menu (root, or the in-scenario list if parked)",
    opt = {
        ["cursor"]    = { desc = "Open with the cursor instead of keyboard focus" },
        ["configure"] = { desc = "Open in configure mode: click an option to hide it" },
    },
    fn = function(args)
        local configure = args.configure ~= nil
        -- Configure is a click-driven mode: hiding an option means clicking it, so it needs the
        -- cursor whether or not the caller asked for one.
        Core.menu.open({ cursor = args.cursor ~= nil or configure, configure = configure })
    end,
})

cli.add_subcmd("anims menu", "reset", { desc = "Clear the player's menu preference overlay",
    fn = function() Core.menu.resetPrefs() end,
})

-- ===================== how long is this anim? =====================
--
-- The question the whole library was guessing at. `GetAnimDuration` needs the dict loaded, so this
-- runs on a thread and streams it in first.
cli.add_subcmd("anims", "len", { desc = "Measure an anim: `len <dict> <anim>`, or `len <scenarioId>` " ..
                                        "for every row in a scenario against its await",
    fn = function(args)
        local a, b = args[1], args[2]
        if not a then line("anims: len <dict> <anim>   |   len <scenarioId>") return end

        Citizen.CreateThread(function()
            -- Two args: a straight measurement.
            if b then
                local ms = Core.timeline.animLength(a, b)
                line(ms and ("%s / %s  =  %dms"):format(a, b, ms)
                        or  ("%s / %s  =  unknown (dict never loaded, or bad anim name?)"):format(a, b))
                return
            end

            -- One arg: the whole scenario, row by row, with the verdict on each state's await.
            local s = Core.get(a)
            if not s then line("anims: no scenario '%s'", a) return end

            line("scenario %s (%s)", s.id, s.name)
            for stateId, st in pairs(s.states) do
                local aw = st.await
                line("  state '%s' (%s)  await=%s", stateId, tostring(st.role),
                    aw == nil and "poll" or tostring(type(aw) == "table" and "auto" or aw))

                for i, row in ipairs(st.anims) do
                    local ms  = Core.timeline.animLength(row.dict, row.anim)
                    local end_ = ms and ((row.at or 0) + ms) or nil
                    local verdict = ""

                    -- The bug this command exists to find: the state ends, stopLayers blends the row
                    -- out, and the row still had a second of animation left to play.
                    if type(aw) == "number" and end_ then
                        local cut = end_ - aw
                        if cut > 150 then
                            verdict = (" <-- CUT %dms EARLY (%d%% of the anim plays)")
                                :format(cut, math.floor((aw - (row.at or 0)) / ms * 100))
                        elseif cut < -400 then
                            verdict = (" <-- waits %dms after the anim ends"):format(-cut)
                        end
                    end

                    line("    row %d  at=%-5d %s / %s  len=%s end=%s%s",
                        i, row.at or 0, row.dict, row.anim,
                        ms and (ms .. "ms") or "?", end_ and (end_ .. "ms") or "?", verdict)
                end
            end
        end)
    end,
})

-- The library-wide version. "We probably did this to a large number of them" — this answers that
-- with a list instead of a hunch.
--
-- The first cut of this command reported 417 rows, and most of them were noise. Two kinds:
--
--   LOOPING rows      A loop has no natural end. Its "length" is one cycle, so being "cut short" of
--                     it is meaningless — an idle's base loop read as a 13-second truncation.
--
--   HANDOFFS          A state whose successor's rows REPLACE the body isn't truncating anything; it's
--                     handing over. banjo_sit's enter is deliberately cut at 80% (the measured figure
--                     from issue 12 — the idle's loop takes over the settle), and the audit called
--                     that a bug.
--
-- What actually reaches the player is the state whose end means CLEANUP: an `exit` (the run finishes
-- and stopLayers blends the row out mid-motion) or a one-shot with nothing after it. Those are the
-- default. `--all` shows the handoffs too, for when you're tuning one on purpose.
cli.add_subcmd("anims", "audit", { desc = "States whose `await` truncates an anim the player sees",
    opt = {
        ["over"] = { desc = "Only report cuts longer than this many ms (default 150)" },
        ["all"]  = { desc = "Include handoffs (enter/fidget states whose successor covers the body)" },
    },
    fn = function(args)
        local over = tonumber(args.over) or 150
        local all  = args.all ~= nil

        Citizen.CreateThread(function()
            line("anims: auditing awaits against measured anim lengths (cuts > %dms)%s",
                over, all and ", including handoffs" or "")

            local hits, checked, skippedLoop, handoffs = 0, 0, 0, 0

            for _, id in ipairs(Core.list()) do
                local s = Core.get(id)
                -- Fixtures aren't content, and neither is whatever the anim editor is holding
                -- half-built in its scratch slot.
                if id:sub(1, 6) ~= "_test_" and id:sub(1, 6) ~= "_edit_" then
                    for stateId, st in pairs(s.states) do
                        local aw = st.await

                        -- Only a NUMBER can be wrong: `auto` measures, the poll waits for the anim,
                        -- `false` is deliberate fire-and-forget. An idle PARKS — its await never ends
                        -- the state, so nothing there is truncated either.
                        if type(aw) == "number" and not st.loop and st.role ~= "idle" then

                            -- Does anything take over when this state ends? An exit means cleanup:
                            -- the run finishes and the row is blended out mid-motion. A state with a
                            -- successor is a handoff — its rows are replaced, not cut.
                            local cleanup = (st.role == "exit")
                                or (st.role ~= "transition" and not st.next and not s.idleId)

                            if cleanup or all then
                                for _, row in ipairs(st.anims) do
                                    if Core.isLoopFlag(row.flag) then
                                        skippedLoop = skippedLoop + 1
                                    else
                                        checked = checked + 1
                                        local ms = Core.timeline.animLength(row.dict, row.anim)
                                        if ms then
                                            local cut = ((row.at or 0) + ms) - aw
                                            if cut > over then
                                                hits = hits + 1
                                                if not cleanup then handoffs = handoffs + 1 end
                                                line("  %-28s %-10s %-8s await=%-6d anim=%-7d CUT %-6d (%d%% plays)  [%s]",
                                                    id, stateId, cleanup and "CLEANUP" or "handoff",
                                                    aw, ms, cut,
                                                    math.floor((aw - (row.at or 0)) / ms * 100), row.anim)
                                            end
                                        end
                                    end
                                    Citizen.Wait(0)   -- streaming dicts; don't hitch the frame
                                end
                            end
                        end
                    end
                end
            end

            line("anims: %d truncated rows out of %d checked (%d looping rows skipped — a loop has " ..
                 "no natural end to be cut short of)", hits, checked, skippedLoop)
            if not all then
                line("anims: these are CLEANUP states — the run ends and the anim is blended out " ..
                     "mid-motion. `--all` also lists handoffs, where the next state's rows take over.")
            elseif handoffs > 0 then
                line("anims: %d of those are handoffs, and many are deliberate (banjo_sit's enter is " ..
                     "cut at 80%% on purpose). Judge those one at a time.", handoffs)
            end
        end)
    end,
})

cli.add_subcmd("anims", "reset", { desc = "Hard cleanup — the same path a normal run end takes",
    fn = function()
        Core.run.finish("interrupted", { dropProps = false })
        Core.entity.clearAll()
        line("anims: reset")
    end,
})

-- `reset` still goes through Run.finish, which does nothing at all when there is no current run —
-- exactly the case you're in when you're stuck. This one doesn't ask: it clears the ped's tasks
-- outright. It's what you type when the animation is playing and the script disagrees.
cli.add_subcmd("anims", "force", { desc = "Force stop — clear the ped's tasks even with no run tracked",
    fn = function()
        Core.run.forceStop()
        line("anims: force stopped")
    end,
})
