-- Propósito: Verifica traducción y renombrado de navegación colapsada y subpestañas.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local createProvider = require("./support/LocalizationProvider")

local function find(node, predicate)
    if predicate(node) then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local found = find(child, predicate)
        if found then
            return found
        end
    end
end

for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    for _, icon in ipairs({ "settings", false }) do
        local environment = createEnvironment(table.unpack(resolution))
        local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
        nextUI.TitleCase, nextUI.ThemeSweep = false, false
        local provider = createProvider()
        nextUI:SetLocalization(provider)
        local window = nextUI:CreateWindow({ Title = "Example", Glass = false, Logo = false, Collapsed = true })
        local tab = window:AddTab({
            TitleKey = "example.tab",
            Icon = icon or nil,
            MainNameKey = "example.main",
        })
        local label = find(window.Gui, function(node)
            return node:IsA("TextLabel")
                and node.Parent
                and node.Parent:IsA("TextButton")
                and node.Parent.Parent
                and node.Parent.Parent:IsA("ScrollingFrame")
        end)
        window:SetSidebar(false)
        assert(label.Text == "Configuración", "Initially collapsed navigation must restore its full title")
        for _, code in ipairs({ "en", "es", "en" }) do
            window:SetSidebar(true)
            provider:change(code)
            if icon then
                assert(not label.Visible)
            else
                assert(label.Text == (code == "en" and "S" or "C"))
            end
            window:SetSidebar(false)
            assert(
                label.Text == provider:translate("example.tab"),
                "Expanded navigation must restore translated titles"
            )
        end
        window:SetSidebar(true)
        tab:SetTitle("Renamed settings")
        window:SetSidebar(false)
        assert(label.Text == "Renamed settings", "SetTitle must respect the collapsed state")
        provider:change("es")
        local details = tab:AddSubTab({ TitleKey = "example.details", Icon = "info-circle", Badge = "New" })
        details:Select()
        local strip = find(window.Gui, function(node)
            return node.Name == "SubTabs"
        end)
        local detailLabel = find(strip, function(node)
            return node:IsA("TextLabel") and node.Text == "Detalles"
        end)
        assert(detailLabel)
        local oldWidth = detailLabel.Parent.Size.X.Offset
        provider:change("en")
        assert(detailLabel.Text == "Detailed settings", "Subtab strips must translate with the selected page")
        assert(detailLabel.Parent.Size.X.Offset > oldWidth, "Translated subtab buttons must remeasure text and badges")
        assert(find(strip, function(node)
            return node:IsA("TextLabel") and node.Text == "Overview"
        end))
        details:SetTitle("A much longer details title")
        assert(detailLabel.Text == "A much longer details title")
        assert(detailLabel.Parent.Size.X.Offset > oldWidth)
        assert(nextUI:Destroy())
        provider:change("es")
        assert(next(provider.listeners) == nil)
    end
end
print("Navigation localization passed: initial collapse, language switches, icons, renames, subtab widths and cleanup.")
