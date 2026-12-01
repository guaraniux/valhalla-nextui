-- Propósito: Enlaza textos y metadatos al idioma y libera sus observadores.
return function(context)
    local nextUI = context.NextUI
    local bindings = {}
    local sequence = 0

    function nextUI:BindLocalization(owner, callback)
        assert(owner and type(callback) == "function", "Expected an owner and callback")
        assert(not self._destroyed and not self._destroying, "NextUI instance is closing")
        sequence = sequence + 1
        local entry = { callback = callback, order = sequence }
        local connection
        local function disconnect()
            bindings[entry] = nil
            if connection then
                connection:Disconnect()
                connection = nil
            end
        end
        entry.disconnect = disconnect
        bindings[entry] = true
        connection = owner.Destroying:Connect(disconnect)
        local ok, message = pcall(callback)
        if not ok then
            disconnect()
            error(message, 2)
        end
        return disconnect
    end

    nextUI:On("LocalizationChanged", function()
        local snapshot = {}
        for entry in pairs(bindings) do
            table.insert(snapshot, entry)
        end
        table.sort(snapshot, function(a, b)
            return a.order < b.order
        end)
        for _, entry in ipairs(snapshot) do
            if bindings[entry] then
                local ok, message = pcall(entry.callback)
                if not ok then
                    warn("[NextUI][Localization] " .. tostring(message))
                end
            end
        end
    end)
    nextUI:On("Destroying", function()
        for entry in pairs(table.clone(bindings)) do
            entry.disconnect()
        end
    end)

    function nextUI:Message(key, fallback, values)
        assert(type(key) == "string" and key ~= "", "Message requires a key")
        return { __nextUIText = true, key = key, fallback = fallback, values = values }
    end

    function nextUI:ResolveText(value)
        if type(value) == "table" and value.__nextUIText then
            return self:Translate(value.key, value.values, value.fallback)
        end
        return tostring(value == nil and "" or value)
    end

    context.bindText = function(owner, property, message)
        nextUI:BindLocalization(owner, function()
            owner[property] = nextUI:ResolveText(message)
        end)
    end

    context.optionText = function(options, field, fallback)
        if options[field .. "Key"] then
            local original = options._localizationFallbacks and options._localizationFallbacks[field]
            local text = original and original.value or options[field]
            if original and original.value == nil then
                text = nil
            end
            return nextUI:Message(options[field .. "Key"], text or fallback, options[field .. "Values"])
        end
        return options[field] or fallback
    end

    context.localizeOptions = function(options)
        if type(options) ~= "table" or options.__nextUIText then
            return options
        end
        local result = table.clone(options)
        result._localizationFallbacks = table.clone(options._localizationFallbacks or {})
        for _, field in ipairs({ "Title", "Name", "Description", "Placeholder", "ListeningText", "SubTitle", "Content" }) do
            if options[field .. "Key"] then
                if not result._localizationFallbacks[field] then
                    result._localizationFallbacks[field] = { value = options[field] }
                end
                result[field] = nextUI:ResolveText(context.optionText(options, field))
            end
        end
        return result
    end

    context.bindOption = function(owner, options, field, setter)
        if options[field .. "Key"] then
            -- Nota: Conserva el respaldo original, no la traducción calculada al construir.
            local message = context.optionText(options, field)
            return nextUI:BindLocalization(owner, function()
                setter(nextUI:ResolveText(message))
            end)
        end
        return nil
    end
end
