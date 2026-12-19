-- Propósito: Retira referencias a instancias visuales destruidas.
return function(context)
    local NextUI = context.NextUI
    function NextUI:_IsAlive(inst)
        -- Nota: gethui puede alojar una GUI viva fuera del DataModel; Destroy deja sus instancias sin padre.
        return inst ~= nil and inst.Parent ~= nil
    end
    function NextUI:_Prune()
        local function keep(list, get)
            local w = 0
            for i = 1, #list do
                local e = list[i]
                local inst = get(e)
                if self:_IsAlive(inst) then
                    w = w + 1
                    list[w] = e
                end
            end
            for i = #list, w + 1, -1 do
                list[i] = nil
            end
        end
        keep(self._binds, function(e)
            return e[1]
        end)
        keep(self._glass, function(e)
            return e[1]
        end)
        keep(self._glassLayers, function(e)
            return e[1]
        end)
        keep(self._tips, function(e)
            return e.label
        end)
        keep(self._index, function(e)
            return e.frame
        end)
        keep(self._scrollers, function(e)
            return e.holder
        end)
        local ps, pw = self._paints, 0
        for i = 1, #ps do
            local p = ps[i]
            if not p[2] or self:_IsAlive(p[2]) then
                pw = pw + 1
                ps[pw] = p
            end
        end
        for i = #ps, pw + 1, -1 do
            ps[i] = nil
        end
        local connections, count = self._conns, 0
        for _, connection in ipairs(connections) do
            if connection.Connected then
                count += 1
                connections[count] = connection
            end
        end
        for index = #connections, count + 1, -1 do
            connections[index] = nil
        end
    end
end
