-- Propósito: Conecta y protege el traductor inyectado.
return function(context)
    local NextUI = context.NextUI
    -- Nota: Hook de localización; traduce etiquetas visibles sin cambiar los IDs internos.
    function NextUI:SetLocalizer(localizer)
        self._localizer = type(localizer) == "function" and localizer or nil
        self:RefreshLocalization()
    end

    function NextUI:RefreshLocalization()
        self:_Emit("LocalizationChanged")
    end

    function NextUI:Localize(key, fallback)
        local defaultText = tostring(fallback == nil and key or fallback)
        if type(self._localizer) ~= "function" then
            return defaultText
        end
        local ok, translated = pcall(self._localizer, key, defaultText)
        if ok and type(translated) == "string" and translated ~= "" then
            return translated
        end
        return defaultText
    end
end
