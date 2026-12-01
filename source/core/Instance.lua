-- Propósito: Reserva la instancia pública y sus valores iniciales.
return function(context)
    local genv = (getgenv and getgenv()) or _G
    if genv.NextUI and genv.NextUI.Destroy then
        local stopped, result = pcall(genv.NextUI.Destroy, genv.NextUI)
        if not stopped or result == false then
            error("Previous NextUI instance could not be closed", 0)
        end
    end

    local NextUI = {
        Version = context.metadata.version,
        ApiVersion = context.metadata.apiVersion,
        Flags = {},
        Options = {},
        ThemeName = "Rose",
        ThemeOrder = table.clone(context.ThemeOrder),
        ToggleKeys = { Enum.KeyCode.Insert, Enum.KeyCode.RightShift },
        ConfigFolder = "NextUI",
        DataFolder = nil,
        Windows = {},
        _conns = {},
        _glass = {},
        _glassLayers = {},
        _binds = {},
        _paints = {},
        _drops = {},
        _configLists = {},
        _tips = {},
        _index = {},
        _scrollers = {},
        TipLength = 16,
        ButtonTipLength = 22,
        TitleCase = true,
        TextScale = 1.15,
        ThemeSweep = true,
        BlurMode = "Parts",
        BlurSize = 16,
        _wipes = {},
    }

    NextUI.Theme = context.T
    context.NextUI = NextUI
    context.genv = genv
end
