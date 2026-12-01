-- Propósito: Formatea la identidad nativa del ejecutor para sus distintas superficies.
return function(context)
    local nextUI = context.NextUI
    return function(options)
        local info = nextUI:GetExecutorInfo()
        if not info.name then
            return options and options.UnknownText or nextUI:Localize("executorUnknown", "Not detected")
        end
        return info.name .. (info.version and (" · " .. info.version) or "")
    end
end
