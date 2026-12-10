-- Propósito: Verifica contenedores condicionales, búsqueda, favoritos y conservación de flags en PC y móvil.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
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
    local environment = createEnvironment(table.unpack(resolution))
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    ui.TitleCase, ui.ThemeSweep = false, false
    local window = ui:CreateWindow({ Title = "Test", Logo = false, Glass = false })
    window._intro = nil
    window:Toggle(true)
    local tab = window:AddTab({ Title = "Primary" })
    local section = tab:AddSection({ Title = "Conditional", Side = "Full", VisibleWhen = "enabled" })
    local toggle = section:AddToggle({ Title = "Unique control", Flag = "kept", Default = true })
    assert(section.Gui.Visible == false)
    local grid =
        section:AddInfoGrid({ VisibleWhen = "details", ShowImage = false, Fields = { { Id = "a", Title = "Data" } } })
    local list = section:AddChoiceCards({ VisibleWhen = "details", Items = {} })
    assert(not grid.Gui.Visible and not list.Gui.Visible)
    ui:SetFlag("details", true)
    assert(grid.Gui.Visible and list.Gui.Visible)
    grid:SetVisible(false)
    ui:SetFlag("details", false)
    ui:SetFlag("details", true)
    assert(not grid.Gui.Visible and list.Gui.Visible)
    grid:SetVisible(true)
    local search = find(window.Gui, function(n)
        return n:IsA("TextBox")
    end)
    local results = find(window.Gui, function(n)
        return n.Name == "SearchResults"
    end)
    search.Text = "unique"
    search:GetPropertyChangedSignal("Text"):Fire()
    local function resultCount()
        local count = 0
        for _, child in ipairs(results:GetChildren()) do
            if child:IsA("TextButton") then
                count += 1
            end
        end
        return count
    end
    assert(resultCount() == 0)
    ui:SetFlag("enabled", true)
    assert(section.Gui.Visible and resultCount() == 1)
    section:SetVisible(false)
    assert(resultCount() == 0 and ui:ExportConfig().kept == true)
    ui:SetFlag("enabled", false)
    ui:SetFlag("enabled", true)
    assert(not section.Gui.Visible)
    section:SetVisible(true)
    assert(resultCount() == 1 and toggle:Get())
    tab:AddSection({ Title = "Empty", Side = "Full", VisibleWhen = "never" })
    section:SetVisible(false)
    assert(not section.Gui.Parent.Visible, "An empty section container must not leave a page gap")
    section:SetVisible(true)
    search.Text = ""
    search:GetPropertyChangedSignal("Text"):Fire()
    local other = window:AddTab({ Title = "Other" })
    other:Select()
    search.Text = "unique"
    search:GetPropertyChangedSignal("Text"):Fire()
    assert(resultCount() == 1, "Inactive tabs remain searchable")
    search.Text = ""
    search:GetPropertyChangedSignal("Text"):Fire()
    window:OpenFavorites()
    local input = find(window.Gui, function(n)
        return n:IsA("TextBox") and n ~= search
    end)
    input.Text = "unique"
    input:GetPropertyChangedSignal("Text"):Fire()
    assert(find(window.Gui, function(n)
        return n:IsA("TextLabel") and n.Text == "Unique control" and n.ZIndex >= 33
    end))
    section:SetVisible(false)
    assert(not find(window.Gui, function(n)
        return n:IsA("TextLabel") and n.Text == "Unique control" and n.ZIndex >= 33
    end))
    section:SetVisible(true)
    ui:Destroy()
    ui:SetFlag("enabled", false)
end
print(
    "Container visibility passed: manual/flag composition, hidden ancestors, live search/favorites, empty layout and PC/mobile."
)
