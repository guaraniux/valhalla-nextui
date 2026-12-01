-- Propósito: Compone la ventana principal con sus componentes especializados.
return function(context)
    local NextUI = context.NextUI
    local installDialog = require("windows.Dialog")(context)
    local installGui = require("windows.Gui")(context)
    local installViewport = require("windows.Viewport")(context)
    local installSidebar = require("windows.Sidebar")(context)
    local installFrame = require("windows.Frame")(context)
    local installBackground = require("windows.Background")(context)
    local installStars = require("windows.Stars")(context)
    local installInteraction = require("windows.Interaction")(context)
    local installHost = require("windows.popups.Host")(context)
    local installThemePicker = require("windows.popups.ThemePicker")(context)
    local installStyleSettings = require("windows.popups.StyleSettings")(context)
    local installFavorites = require("windows.popups.Favorites")(context)
    local installHeaderButtons = require("windows.HeaderButtons")(context)
    local installVisibility = require("windows.Visibility")(context)
    local installSearch = require("windows.Search")(context)
    local installNavigation = require("windows.Navigation")(context)
    local installMobileButton = require("windows.MobileButton")(context)
    local installIntro = require("windows.Intro")(context)
    function NextUI:CreateWindow(o)
        o = context.localizeOptions(o or {})
        if o.ToggleKey then
            self.ToggleKeys = { o.ToggleKey }
        end
        if o.ToggleKeys then
            self.ToggleKeys = o.ToggleKeys
        end
        if type(o.Themes) == "table" then
            self:AddThemes(o.Themes)
        end
        if o.Theme then
            self._wantTheme = o.Theme
            self:SetTheme(o.Theme)
        end
        if o.Glass ~= nil then
            self:SetGlass(o.Glass)
        end
        local scope = { o = o }
        installGui(scope)
        installViewport(scope)
        local win =
            { Tabs = {}, Visible = false, Gui = scope.gui, _main = scope.main, _scale = scope.scale, _intro = true }
        scope.win = win
        scope.main.Visible = false
        table.insert(self.Windows, win)
        installSidebar(scope)
        installFrame(scope)
        installBackground(scope)
        installStars(scope)
        scope.setCollapsed(o.Collapsed == true or (o.Responsive ~= false and scope.startFit.X < 640), true)
        installInteraction(scope)
        installHost(scope)
        installThemePicker(scope)
        installStyleSettings(scope)
        installFavorites(scope)
        installHeaderButtons(scope)
        installVisibility(scope)
        installDialog(win, scope.main)
        installSearch(scope)
        installNavigation(scope)
        installMobileButton(scope)
        installIntro(scope)
        return win
    end
end
