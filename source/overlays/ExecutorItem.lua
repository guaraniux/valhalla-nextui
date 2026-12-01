-- Propósito: Añade identidad y versión del ejecutor como elemento nativo del indicador.
return function(context)
    local nextUI = context.NextUI
    return function(watermark)
        function watermark:AddExecutor(options)
            options = options or {}
            local item = self:Add(nil, function()
                local info = nextUI:GetExecutorInfo()
                if not info.name then
                    return options.UnknownText or nextUI:Localize("executorUnknown", "Not detected")
                end
                local version = info.version and (" · " .. info.version) or ""
                return info.name .. version
            end)
            local function updateLabel()
                if not self._dead then
                    item:SetName(options.Name or nextUI:Localize("executor", "Executor"))
                    item._refresh()
                end
            end
            updateLabel()
            local disconnect = nextUI:On("LocalizationChanged", updateLabel)
            local remove = item.Remove
            local removed = false
            function item:Remove()
                if removed then
                    return
                end
                removed = true
                disconnect()
                remove(self)
            end
            return item
        end
    end
end
