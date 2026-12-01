-- Propósito: Conecta y protege el traductor inyectado.
return function(context)
    local NextUI = context.NextUI
    local catalogs = { es = require("locales.es"), en = require("locales.en") }
    local provider, disconnectProvider, unregisterCatalogs
    local function detach()
        local disconnect, unregister = disconnectProvider, unregisterCatalogs
        provider, disconnectProvider, unregisterCatalogs = nil, nil, nil
        for _, dispose in ipairs({ disconnect, unregister }) do
            local ok, message = pcall(dispose)
            if not ok then
                warn("[NextUI][Localization] " .. tostring(message))
            end
        end
    end
    NextUI:On("Destroying", detach)

    function NextUI:SetLocalization(value)
        assert(type(value) == "table", "Localization provider must be a table")
        for _, method in ipairs({ "registerNamespace", "translate", "getLanguage", "subscribe" }) do
            assert(type(value[method]) == "function", "Localization provider requires " .. method)
        end
        if value == provider then
            return
        end
        local unregister = value:registerNamespace("ui", catalogs)
        assert(type(unregister) == "function", "Namespace registration must return a disposer")
        local ok, disconnect = pcall(value.subscribe, value, function()
            self:RefreshLocalization()
        end)
        if not ok or type(disconnect) ~= "function" then
            unregister()
            error(ok and "Subscription must return a disposer" or disconnect, 2)
        end
        detach()
        provider, disconnectProvider, unregisterCatalogs = value, disconnect, unregister
        self._localizer = nil
        self:RefreshLocalization()
    end
    -- Nota: Hook de localización; traduce etiquetas visibles sin cambiar los IDs internos.
    function NextUI:SetLocalizer(localizer)
        detach()
        self._localizer = type(localizer) == "function" and localizer or nil
        self:RefreshLocalization()
    end

    function NextUI:RefreshLocalization()
        if self._refreshingLocalization then
            return false
        end
        self._refreshingLocalization = true
        self:_Emit("LocalizationChanged")
        self._refreshingLocalization = false
        return true
    end

    function NextUI:Translate(key, values, fallback)
        if provider then
            local ok, text = pcall(provider.translate, provider, key, values, fallback)
            if ok and type(text) == "string" and text ~= "" and text ~= key then
                return text
            end
        end
        if key:sub(1, 3) == "ui." then
            return self:Localize(key:sub(4), fallback, values)
        end
        return tostring(fallback or key)
    end

    function NextUI:Localize(key, fallback, values)
        local defaultText = tostring(fallback == nil and key or fallback)
        if provider then
            local ok, text = pcall(provider.translate, provider, "ui." .. key, values, fallback)
            if ok and type(text) == "string" and text ~= "" and text ~= "ui." .. key then
                return text
            end
        end
        if type(self._localizer) ~= "function" then
            if fallback == nil then
                local value = catalogs.en
                for part in key:gmatch("[^%.]+") do
                    value = type(value) == "table" and value[part] or nil
                end
                defaultText = type(value) == "string" and value or defaultText
            end
            return (
                defaultText:gsub("{([%w_]+)}", function(name)
                    if type(values) == "table" and values[name] ~= nil then
                        return tostring(values[name])
                    end
                    return "{" .. name .. "}"
                end)
            )
        end
        local ok, translated = pcall(self._localizer, key, defaultText, values)
        if ok and type(translated) == "string" and translated ~= "" then
            return translated
        end
        return defaultText
    end
end
