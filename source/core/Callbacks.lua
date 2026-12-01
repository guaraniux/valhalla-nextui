-- Propósito: Aísla callbacks y registra errores de configuración.
return function(context)
    local NextUI = context.NextUI
    local function safe(fn, ...)
        if fn then
            local ok, err = pcall(fn, ...)
            if not ok then
                if NextUI._configErrors then
                    table.insert(NextUI._configErrors, tostring(NextUI._configKey) .. ": " .. tostring(err))
                end
                warn("[NextUI] " .. tostring(err))
            end
        end
    end

    context.safe = safe
end
