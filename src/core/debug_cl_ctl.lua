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

        -- `playing` is a live IsEntityPlayingAnim, so a row we think is up but the engine already
        -- evicted (ADR-0013: a new upper-body row evicts the last) shows as playing=false here.
        line("  layers (%d):", #s.layers)
        for _, l in ipairs(s.layers) do
            line("    [%s] %s / %s  actor=%s  playing=%s",
                l.playing and "LIVE" or "dead", l.dict, l.anim,
                tostring(l.actor or "player"), tostring(l.playing))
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
