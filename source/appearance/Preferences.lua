-- Propósito: Expone los valores de apariencia para perfiles y observadores.
return function(context)
    local nextUI = context.NextUI

    function nextUI:GetAppearance()
        return { theme = self.ThemeName, glass = self:GetGlass(), glassBlur = self.GlassBlur ~= false }
    end

    function nextUI:BindAppearanceFlags(flags)
        flags = flags or {}
        local themeFlag = flags.theme or "nextui.theme"
        local glassFlag = flags.glass or "nextui.glass"
        local blurFlag = flags.glassBlur or "nextui.glassBlur"
        self:RegisterValue(themeFlag, function()
            return self.ThemeName
        end, function(value)
            return self:SetTheme(value, true)
        end)
        self:RegisterValue(glassFlag, function()
            return self:GetGlass()
        end, function(value)
            assert(type(value) == "boolean", "Glass must be boolean")
            self:SetGlass(value)
        end)
        self:RegisterValue(blurFlag, function()
            return self.GlassBlur ~= false
        end, function(value)
            assert(type(value) == "boolean", "Glass blur must be boolean")
            self:SetGlassBlur(value)
        end)
        if self._appearanceDisconnect then
            self._appearanceDisconnect()
        end
        self._appearanceDisconnect = self:On("AppearanceChanged", function(appearance)
            self:SetFlag(themeFlag, appearance.theme)
            self:SetFlag(glassFlag, appearance.glass)
            self:SetFlag(blurFlag, appearance.glassBlur)
        end)
    end
end
