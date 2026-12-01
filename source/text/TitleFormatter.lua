-- Propósito: Aplica la política de capitalización de los títulos.
return function(context)
    local NextUI = context.NextUI
    local TitleSmall = {
        a = true,
        an = true,
        the = true,
        ["and"] = true,
        but = true,
        ["or"] = true,
        nor = true,
        ["for"] = true,
        so = true,
        yet = true,
        as = true,
        at = true,
        by = true,
        ["in"] = true,
        of = true,
        off = true,
        on = true,
        per = true,
        to = true,
        up = true,
        via = true,
        vs = true,
        ["if"] = true,
    }
    local function TC(s)
        if type(s) == "table" and s.__nextUIText then
            return s
        end
        s = tostring(s == nil and "" or s)
        if NextUI.TitleCase == false then
            return s
        end
        local total = 0
        for _ in s:gmatch("%S+") do
            total = total + 1
        end
        local n, force = 0, true
        return (
            s:gsub("%S+", function(w)
                n = n + 1
                local must = force or n == total
                force = w:find("[:?!]$") ~= nil
                if w:find("://", 1, true) or w:find("@", 1, true) or w:find("%a%.%a") then
                    return w
                end
                local idx = 0
                local slash = w:find("/", 1, true) ~= nil
                return (
                    w:gsub("[^%-/]+", function(part)
                        idx = idx + 1
                        if part:find("%u") then
                            return part
                        end
                        local pre, c, rest = part:match("^(%p*)(%l)(.*)$")
                        if not pre then
                            return part
                        end
                        local core = part:lower():gsub("[^%a]", "")
                        if TitleSmall[core] and not (slash or (must and idx == 1)) then
                            return part
                        end
                        return pre .. c:upper() .. rest
                    end)
                )
            end)
        )
    end

    context.TC = TC
end
