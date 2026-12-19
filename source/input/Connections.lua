-- Propósito: Registra conexiones para su liberación al cerrar.
return function(context)
    local NextUI = context.NextUI
    local function connect(signal, fn, owner)
        local c = signal:Connect(fn)
        table.insert(NextUI._conns, c)
        if owner then
            owner.Destroying:Connect(function()
                c:Disconnect()
            end)
        end
        return c
    end

    context.connect = connect
end
