-- Propósito: Exporta, aplica y guarda valores de controles.
return function(context)
    local HttpService = context.HttpService
    local NextUI = context.NextUI
    local Cache = context.Cache

    local function encode(value)
        if typeof(value) == "Color3" then
            return { __t = "Color3", r = value.R, g = value.G, b = value.B }
        end
        if typeof(value) == "EnumItem" then
            return { __t = "Enum", e = tostring(value.EnumType):gsub("^Enum%.", ""), n = value.Name }
        end
        if type(value) == "table" then
            local result = {}
            for key, item in pairs(value) do
                result[key] = encode(item)
            end
            return result
        end
        return value
    end

    local function readValue(option, fallback)
        if not option or type(option.Get) ~= "function" then
            return fallback
        end
        local values = table.pack(option:Get())
        if values.n > 1 then
            return { table.unpack(values, 1, values.n) }
        end
        return values[1]
    end

    local function decode(value)
        if type(value) ~= "table" then
            return value
        end
        if value.__t == "Nil" then
            return nil
        end
        if value.__t == "Color3" then
            return Color3.new(value.r, value.g, value.b)
        end
        if value.__t == "Enum" then
            local enumName = tostring(value.e):gsub("^Enum%.", "")
            return Enum[enumName][value.n]
        end
        local result = {}
        for key, item in pairs(value) do
            result[key] = decode(item)
        end
        return result
    end

    -- Nota: Estos valores se pueden persistir sin crear archivos desde la biblioteca.
    function NextUI:RegisterValue(flag, getter, setter)
        assert(
            type(flag) == "string" and type(getter) == "function" and type(setter) == "function",
            "Invalid registered value"
        )
        self.Options[flag] = {
            Get = getter,
            Set = function(_, value)
                local result = setter(value)
                if result == false then
                    return false
                end
                self:SetFlag(flag, getter())
                return true
            end,
        }
        self:SetFlag(flag, getter())
    end

    function NextUI:ExportConfig()
        local data = {}
        local keys = {}
        for key in pairs(self.Flags) do
            keys[key] = true
        end
        for key in pairs(self.Options) do
            keys[key] = true
        end
        for key in pairs(keys) do
            if type(key) == "string" and key:sub(1, 1) ~= "_" then
                local option = self.Options[key]
                local value = readValue(option, self.Flags[key])
                data[key] = value == nil and { __t = "Nil" } or encode(value)
            end
        end
        return data
    end

    function NextUI:ApplyConfig(data)
        if type(data) ~= "table" then
            return false, { "Expected a config table" }
        end
        if self._applyingConfig then
            return false, { "A config is already being applied" }
        end
        local keys, failures = {}, {}
        for key in pairs(data) do
            if type(key) ~= "string" then
                return false, { "Config keys must be strings" }
            end
            table.insert(keys, key)
        end
        table.sort(keys)
        self._applyingConfig = true
        self._configErrors = failures
        for _, key in ipairs(keys) do
            local option = self.Options[key]
            if option and type(option.Set) == "function" then
                self._configKey = key
                local ok, result = pcall(function()
                    local value = decode(data[key])
                    local current = readValue(option, self.Flags[key])
                    if current ~= nil and value ~= nil and typeof(current) ~= typeof(value) then
                        error("Value type does not match registered option", 0)
                    end
                    return option:Set(value)
                end)
                if not ok or result == false then
                    table.insert(failures, key .. ": " .. tostring(result))
                end
            end
        end
        self._configKey, self._configErrors, self._applyingConfig = nil, nil, false
        self:_Emit("ConfigApplied", #failures == 0, failures)
        return #failures == 0, failures
    end

    function NextUI:SetCacheFolder(folder)
        local normalized = tostring(folder or ""):gsub("\\", "/"):gsub("/+$", "")
        if normalized ~= "" then
            Cache.dir = normalized
        end
        return Cache.dir
    end

    function NextUI:SaveConfig(name)
        if not writefile then
            return false
        end
        local encoded, content = pcall(function()
            return HttpService:JSONEncode(self:ExportConfig())
        end)
        if not encoded then
            return false
        end
        pcall(function()
            if makefolder and not isfolder(self.ConfigFolder) then
                makefolder(self.ConfigFolder)
            end
        end)
        local ok = pcall(writefile, self.ConfigFolder .. "/" .. name .. ".json", content)
        if ok then
            self:RefreshConfigs(name)
        end
        return ok
    end

    function NextUI:UpdateConfig(name)
        return self:SaveConfig(name)
    end

    function NextUI:RefreshConfigs(select)
        local names = self:ListConfigs()
        for _, dd in ipairs(self._configLists) do
            pcall(function()
                local keep = select or dd:Get()
                dd:Refresh(names)
                for _, n in ipairs(names) do
                    if n == keep then
                        dd:Set(n, true)
                        break
                    end
                end
            end)
        end
    end

    function NextUI:UniqueConfigName(base)
        local existing = {}
        for _, n in ipairs(self:ListConfigs()) do
            existing[n:lower()] = true
        end
        if not existing[base:lower()] then
            return base
        end
        local i = 1
        while existing[(base .. " (" .. i .. ")"):lower()] do
            i = i + 1
        end
        return base .. " (" .. i .. ")"
    end

    function NextUI:CreateConfig(name)
        name = tostring(name or ""):match("^%s*(.-)%s*$")
        name = name:gsub("[^%w _%-]", "")
        if name == "" then
            name = "Config"
        end
        name = self:UniqueConfigName(name)
        if self:SaveConfig(name) then
            return name
        end
        return nil
    end

    function NextUI:ListConfigs()
        local names = {}
        if not (listfiles and isfolder) then
            return names
        end
        pcall(function()
            if isfolder(self.ConfigFolder) then
                for _, path in ipairs(listfiles(self.ConfigFolder)) do
                    local n = tostring(path):match("([^/\\]+)%.json$")
                    if n then
                        table.insert(names, n)
                    end
                end
            end
        end)
        table.sort(names)
        return names
    end

    function NextUI:DeleteConfig(name)
        if not (delfile and isfile) then
            return false
        end
        local path = self.ConfigFolder .. "/" .. name .. ".json"
        if not isfile(path) then
            return false
        end
        local ok = pcall(delfile, path)
        if ok then
            self:RefreshConfigs()
        end
        return ok
    end

    function NextUI:LoadConfig(name)
        if not (readfile and isfile) then
            return false
        end
        local path = self.ConfigFolder .. "/" .. name .. ".json"
        if not isfile(path) then
            return false
        end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(path))
        end)
        if not ok then
            return false
        end
        return self:ApplyConfig(data)
    end
end
