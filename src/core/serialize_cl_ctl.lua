-- Turn an AUTHORED config back into the Lua a person would have written.
--
-- The authored config (`s.raw`), never the normalized scenario. Normalization is lossy in exactly
-- the ways an author cares about: it resolves "@base" to an absolute dict, flattens `defaults` onto
-- every row, and lays the whole default-deny list over `when`. Serializing THAT would emit a config
-- stuffed with keys nobody typed and dict names nobody wants to read.
--
-- The output is the anim editor's deliverable, so it has to be Lua someone is happy to keep: preset
-- flag names rather than raw bits, `allow` as the bare identifier the configs use, keys in the order
-- the library files are written in, and short rows on one line.
local Core = AnimsCore

local IND        = "    "
local INLINE_MAX = 96          -- a table longer than this reads better one key per line

-- ===================== the context model =====================
--
-- Every value is rendered IN A CONTEXT that says what it is — a scenario, a state, an anim row —
-- because the same key means different things in different places (`menu` on a scenario is a
-- placement map, `menu` on a state is a list of entries; `props` on a scenario declares, on a state
-- it acts). The context decides key order and the special spellings; a value with no context
-- renders generically (alphabetical keys, plain literals), which never drops a field.

-- Key order per context, matching how the library files read. A key not listed is still emitted —
-- sorted, after the known ones. The serializer never silently drops a field.
local ORDER = {
    scenario = { "name", "menu", "when", "requires", "dict", "defaults", "props", "actors",
                 "effects", "states" },
    state    = { "role", "next", "nextBlendIn", "to", "await", "loop", "when", "guard", "effects",
                 "onAbort", "onEnd", "menu", "anims", "props", "events" },
    anim     = { "at", "dict", "anim", "hold", "flag", "clearLayers", "blendIn", "blendOut", "rate",
                 "ikFlags", "taskFilter", "actor", "when" },
    prop     = { "at", "prop", "spawn", "attach", "detach", "discard", "fadeIn", "expression",
                 "dict", "anim", "loop", "stayInAnim", "when" },
    event    = { "at", "lookup", "kind", "radius", "into", "onFail", "run", "when" },
    menu     = { "fidget", "scenario", "folder", "key", "label", "when", "options" },
}

-- What context a key's VALUE renders in, given the context of the table that holds it. "x[]" means
-- an array whose elements are each an "x". nil means generic.
local function childCtx(parentCtx, k)
    if k == "when" then return "when" end
    -- Every value in a `when` map is a when-value, whatever keyword it hangs on — this is what
    -- keeps `allow` bare instead of quoted.
    if parentCtx == "when" then return "when" end
    if parentCtx == "scenario" then
        if k == "states" then return "states" end          -- a MAP of states, sorted by role
        return nil                                          -- menu here is a placement map; props declare
    end
    if parentCtx == "state" then
        if k == "anims"  then return "anim[]"  end
        if k == "props"  then return "prop[]"  end
        if k == "events" then return "event[]" end
        if k == "menu"   then return "menu[]"  end
        return nil
    end
    if parentCtx == "menu" and k == "options" then return "menu[]" end
    return nil
end

-- Roles in the order a reader wants to meet them: how you get in, where you live, what you can do
-- there, how you get out. `pairs` over the states map would emit them in hash order.
local ROLE_RANK = { enter = 1, idle = 2, fidget = 3, transition = 4, exit = 5 }

-- ===================== scalars =====================

local RESERVED = {
    ["and"] = true, ["break"] = true, ["do"] = true, ["else"] = true, ["elseif"] = true,
    ["end"] = true, ["false"] = true, ["for"] = true, ["function"] = true, ["goto"] = true,
    ["if"] = true, ["in"] = true, ["local"] = true, ["nil"] = true, ["not"] = true, ["or"] = true,
    ["repeat"] = true, ["return"] = true, ["then"] = true, ["true"] = true, ["until"] = true,
    ["while"] = true,
}

local function key(k)
    if type(k) == "string" and not RESERVED[k] and k:match("^[%a_][%w_]*$") then return k end
    return ("[%q]"):format(tostring(k))
end

local function str(v)
    return '"' .. v:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

local function num(v)
    if math.type(v) == "integer" then return tostring(v) end
    -- Keep a whole float looking like a float: `blendIn = 3.0` is the house spelling, and "%.14g"
    -- would render it as a bare `3`.
    if v == math.floor(v) and math.abs(v) < 1e15 then return ("%.1f"):format(v) end
    return ("%.6g"):format(v)
end

-- A 3-vector, spelled `vec3(x, y, z)` — the house style for an inline attach `position`/`rotation`.
-- The value arrives two ways: a real `vector3` (a hand-written config, or the runtime), or an
-- `{ x, y, z }` table (the editor's config, which crossed NUI as plain data). Both render the same.
local function vec3Text(v)
    return ("vec3(%s, %s, %s)"):format(num(v.x or 0.0), num(v.y or 0.0), num(v.z or 0.0))
end

local function isVecTable(v)
    if type(v) ~= "table" then return false end
    local n = 0
    for k in pairs(v) do
        if k ~= "x" and k ~= "y" and k ~= "z" then return false end
        n = n + 1
    end
    return n > 0
end

-- Preset names first, most-composite first, so a value that happens to be
-- UPPERBODY|SECONDARY|UPPERBODY_TAGS|LOOPING comes back as `Flag.MoveHighLoop` — what the author
-- typed — and not the four raw bits it decomposes into.
local PRESETS = {
    "MoveHighLoop", "MoveHigh", "MoveLoop", "Move",
    "LoopLoco", "DontSuppressLoco", "UpperBodyTags", "UpperBody", "Secondary",
    "NotInterruptable", "HoldLastFrame", "Loop",
}

local function flagText(v)
    if type(v) ~= "number" then return nil end
    if v == 0 then return "0" end

    for _, name in ipairs(PRESETS) do
        if Flag[name] == v then return "Flag." .. name end
    end

    -- No preset is an exact match: spell it as the AF_* bits it's made of (all of them are on the
    -- Flag table), which still beats a magic number a reader has to decode.
    local parts, rest = {}, v
    for _, f in ipairs(dat.flags.anim) do
        if f.value ~= 0 and (rest & f.value) == f.value then
            parts[#parts + 1] = "Flag." .. f.name
            rest = rest & ~f.value
        end
    end
    if rest ~= 0 then parts[#parts + 1] = tostring(rest) end
    return table.concat(parts, " | ")
end

-- `ikFlags` stays a plain number: nothing in the library uses it yet and there are no AIK_* globals
-- to spell one with — dat.flags.ik carries the names, but only as data. Emitting a name here would
-- emit Lua that doesn't run.

-- A `when` value is `true`, `false`, or the wildcard — the string "allow", bound to a global of
-- that name. Configs write it bare, so it round-trips bare.
local function whenValue(v)
    if v == "allow" then return "allow" end
    return nil
end

-- ===================== tables =====================

local render   -- forward

-- The ordered key list for a map: the context's known keys in reading order, then anything the
-- context doesn't know about, alphabetically.
local function orderedKeys(t, ctx)
    local known, out, seen, rest = ORDER[ctx] or {}, {}, {}, {}
    for _, k in ipairs(known) do
        if t[k] ~= nil then out[#out + 1] = k; seen[k] = true end
    end
    for k in pairs(t) do
        if not seen[k] then rest[#rest + 1] = k end
    end
    table.sort(rest, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(rest) do out[#out + 1] = k end
    return out
end

local function stateKeys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    table.sort(out, function(a, b)
        local ra = ROLE_RANK[(type(t[a]) == "table" and t[a].role) or false] or 9
        local rb = ROLE_RANK[(type(t[b]) == "table" and t[b].role) or false] or 9
        if ra ~= rb then return ra < rb end
        return tostring(a) < tostring(b)
    end)
    return out
end

local function isComment(text) return text:sub(1, 2) == "--" end

-- One `k = v` pair. A function is hand-written Lua and cannot round-trip through a UI, so it comes
-- back as a comment naming itself rather than as a silent omission.
local function pair(k, v, indent, parentCtx)
    if type(v) == "function" then
        return ("-- %s = <function> — a hand-written hook; the editor cannot represent it"):format(key(k))
    end

    local text
    if k == "flag" and type(v) == "number" then
        text = flagText(v)
    else
        text = render(v, indent, childCtx(parentCtx, k))
    end
    return ("%s = %s"):format(key(k), text)
end

-- Lay rendered pieces out as one line if they fit, otherwise one per line. A piece that is itself
-- multi-line, or a comment (which would swallow everything after it), forces the block form.
local function layout(parts, indent)
    local inline = true
    for _, p in ipairs(parts) do
        if p:find("\n", 1, true) or isComment(p) then inline = false break end
    end
    if inline then
        local one = "{ " .. table.concat(parts, ", ") .. " }"
        if #one + #indent <= INLINE_MAX then return one end
    end

    local inner = indent .. IND
    local lines = { "{" }
    for _, p in ipairs(parts) do
        lines[#lines + 1] = inner .. p .. (isComment(p) and "" or ",")
    end
    lines[#lines + 1] = indent .. "}"
    return table.concat(lines, "\n")
end

render = function(v, indent, ctx)
    local t = type(v)
    if t == "string"  then return (ctx == "when" and whenValue(v)) or str(v) end
    if t == "number"  then return num(v) end
    if t == "boolean" then return tostring(v) end
    if t == "nil"     then return "nil" end
    if t == "vector3" then return vec3Text(v) end
    if t == "function" then
        -- Only reachable as an array element (pair() catches keyed ones); same treatment.
        return "-- <function> — a hand-written hook; the editor cannot represent it"
    end

    -- An { x, y, z } table is an inline attach vector authored in the editor — spell it vec3(...),
    -- the house style, not a bare `{ x = …, y = … }` map.
    if isVecTable(v) then return vec3Text(v) end

    if next(v) == nil then return "{}" end
    local inner = indent .. IND
    local parts = {}

    local elemCtx = ctx and ctx:match("^(.*)%[%]$")
    if elemCtx or (#v > 0 and ctx ~= "states") then
        -- An array: each element in the element context (nil for a generic array).
        for _, item in ipairs(v) do
            parts[#parts + 1] = render(item, inner, elemCtx)
        end
    elseif ctx == "states" then
        -- A map keyed by state NAME, so childCtx can't route it — the value's context is always
        -- "state", whatever the key is called.
        for _, k in ipairs(stateKeys(v)) do
            parts[#parts + 1] = key(k) .. " = " .. render(v[k], inner, "state")
        end
    else
        for _, k in ipairs(orderedKeys(v, ctx)) do
            parts[#parts + 1] = pair(k, v[k], inner, ctx)
        end
    end

    return layout(parts, indent)
end

-- ===================== the entry point =====================

-- `cfg` is an AUTHORED config — one the editor built, or `Core.get(id).raw`.
Core.serialize = function(id, cfg)
    if type(id) ~= "string" or type(cfg) ~= "table" then
        return nil, "serialize needs a string id and a table config"
    end

    local parts = {}
    for _, k in ipairs(orderedKeys(cfg, "scenario")) do
        parts[#parts + 1] = pair(k, cfg[k], IND, "scenario")
    end

    local lines = { ('da_anims.scenario("%s", {'):format(id) }
    for _, p in ipairs(parts) do
        lines[#lines + 1] = IND .. p .. (isComment(p) and "" or ",")
    end
    lines[#lines + 1] = "})"
    return table.concat(lines, "\n")
end
