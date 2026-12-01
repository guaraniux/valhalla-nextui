-- Propósito: Registra conexiones para su liberación al cerrar.
return function(context)
    local NextUI = context.NextUI
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(NextUI._conns, c)
        return c
    end

    context.connect = connect
end
