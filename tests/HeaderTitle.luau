-- Propósito: Verifica títulos de navegación estables, sin secciones del scroll ni solapamiento con la búsqueda.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")

local function find(node, name)
    if node.Name == name then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local result = find(child, name)
        if result then
            return result
        end
    end
end

for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    for _, variant in ipairs({ {}, { Collapsible = false }, { Search = false }, { ThemePicker = false } }) do
        local environment = createEnvironment(table.unpack(resolution))
        local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
        nextUI.TitleCase = false
        nextUI.ThemeSweep = false
        local options = table.clone(variant)
        options.Title, options.Glass, options.Logo = "Example", false, false
        local window = nextUI:CreateWindow(options)
        local title = find(window.Gui, "PageTitle")
        assert(title and title.Text == "" and title.RichText == false)
        assert(title.Position.X.Offset == (options.Collapsible == false and 18 or 52))
        local home = window:AddTab("Home")
        assert(title.Text == "Home")
        local settings = window:AddTab("Settings")
        local section = settings:AddSection({ Title = "Section marker", Collapsible = true })
        section:AddLabel("Content")
        settings:Select()
        assert(title.Text == "Settings")
        settings._page.CanvasPosition = environment.Vector2.new(0, 500)
        section:Collapse()
        section:Expand()
        assert(title.Text == "Settings")
        settings:SetTitle("Options <literal> & text")
        assert(title.Text == "Options <literal> & text")
        home:SetTitle("Start")
        assert(title.Text == "Options <literal> & text")
        local details = settings:AddSubTab("Details")
        details:Select()
        assert(title.Text == "Details")
        details:SetTitle("Updated details")
        assert(title.Text == "Updated details")
        details._page.CanvasPosition = environment.Vector2.new(0, 200)
        assert(title.Text == "Updated details")
        home:Select()
        assert(title.Text == "Start")
        settings:Select()
        assert(title.Text == "Updated details")
        window:SetSidebar(true)
        window:SetSidebar(false)
        assert(title.Text == "Updated details")
        window:SetSidebar(resolution[3])
        if options.Search ~= false then
            local search = find(title.Parent, "TextBox")
            assert(search)
            window:FocusSearch()
            assert(title.AbsolutePosition.X + title.AbsoluteSize.X <= search.Parent.AbsolutePosition.X)
            assert(title.Text == "Updated details")
        end
        assert(nextUI:Destroy())
    end
end

print(
    "Header title passed: tabs, sub-tabs, renames, scroll stability, search geometry, optional controls and PC/mobile."
)
