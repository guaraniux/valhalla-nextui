-- Propósito: Detecta y normaliza la identidad del ejecutor sin depender de una aplicación.
return function(context)
    local nextUI = context.NextUI
    local cached
    local function normalize(value, maxLength)
        if type(value) == "number" then
            value = tostring(value)
        end
        if type(value) ~= "string" then
            return nil
        end
        value = value:gsub("[%c<>]", ""):match("^%s*(.-)%s*$")
        local length = utf8.len(value)
        if value == "" or not length then
            return nil
        end
        if length > maxLength then
            value = value:sub(1, utf8.offset(value, maxLength + 1) - 1)
        end
        return value
    end
    local function resolve(name)
        return context.genv[name] or _G[name]
    end
    local function detect()
        for _, apiName in ipairs({ "identifyexecutor", "getexecutorname" }) do
            local identifier = resolve(apiName)
            if type(identifier) == "function" then
                local ok, name, version = pcall(identifier)
                if ok then
                    if type(name) == "table" then
                        version = name.Version or name.version or version
                        name = name.Name or name.name
                    end
                    name, version = normalize(name, 32), normalize(version, 20)
                    if name then
                        local getVersion = resolve("getexecutorversion")
                        if not version and type(getVersion) == "function" then
                            local versionOk, value = pcall(getVersion)
                            if versionOk then
                                version = normalize(value, 20)
                            end
                        end
                        return { name = name, version = version }
                    end
                end
            end
        end
        return {}
    end
    function nextUI:GetExecutorInfo(refresh)
        if not cached or refresh == true then
            cached = detect()
        end
        return table.clone(cached)
    end
end
