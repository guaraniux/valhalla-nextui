-- Propósito: Provee suscripciones públicas y aísla errores de los observadores.
return function(context)
    local nextUI = context.NextUI
    local listeners = {}

    function nextUI:On(eventName, callback)
        assert(type(eventName) == "string" and type(callback) == "function", "Expected an event name and callback")
        assert(not self._destroyed and not self._destroying, "NextUI instance is closing")
        local entries = listeners[eventName] or {}
        listeners[eventName] = entries
        local entry = { callback = callback, connected = true }
        table.insert(entries, entry)
        return function()
            entry.connected = false
            local index = table.find(entries, entry)
            if index then
                table.remove(entries, index)
            end
        end
    end

    function nextUI:_Emit(eventName, ...)
        local entries = table.clone(listeners[eventName] or {})
        for _, entry in ipairs(entries) do
            if entry.connected then
                local ok, message = pcall(entry.callback, ...)
                if not ok then
                    warn("[NextUI] " .. eventName .. ": " .. tostring(message))
                end
            end
        end
    end

    function nextUI:OnDestroy(callback)
        return self:On("Destroying", callback)
    end

    context.clearListeners = function()
        for _, entries in pairs(listeners) do
            for _, entry in ipairs(entries) do
                entry.connected = false
            end
        end
        table.clear(listeners)
    end
end
