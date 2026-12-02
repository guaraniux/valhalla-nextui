-- Propósito: Comprueba construcción y composición de ventanas en geometrías PC y móvil.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local createEnvironment = require("./support/GuiEnvironment")
local function snapshot(node)
    local result = { class = node.ClassName, name = node.Name }
    for _, name in ipairs({
        "Text",
        "Visible",
        "Size",
        "Position",
        "AnchorPoint",
        "BackgroundColor3",
        "BackgroundTransparency",
    }) do
        local value = node[name]
        if value ~= nil then
            result[name] = tostring(value)
        end
    end
    result.children = {}
    for _, child in ipairs(node:GetChildren()) do
        table.insert(result.children, snapshot(child))
    end
    return result
end
local output = {}
for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment, services = createEnvironment(table.unpack(resolution))
    local path = process.args[1] or "dist/nextui.lua"
    local nextUI = luau.load(fs.readFile(path), { environment = environment, injectGlobals = true })()
    nextUI.TitleCase = false
    local window = nextUI:CreateWindow({ Title = "Example", SubTitle = "Footer", Glass = false, MobileButton = "Auto" })
    local home = window:AddTab("Home", "home")
    local settings = window:AddTab("Settings", "settings")
    local general = settings:AddSection({ Title = "General", Side = "Full", Collapsible = true })
    local toggle = general:AddToggle({ Title = "Enabled", Flag = "example.enabled", Default = true })
    general:AddSlider({ Title = "Amount", Flag = "example.amount", Default = 25, Min = 0, Max = 100 })
    general:AddKeybind({ Title = "Menu", Default = environment.Enum.KeyCode.G, MenuKey = true, Required = true })
    general:AddButtonGroup({ Title = "Language", Values = { "Español", "English" }, Default = "Español" })
    local sub = settings:AddSubTab("Details", "info-circle")
    sub:AddSection({ Title = "Extra" }):AddLabel("Content")
    window._intro = nil
    window:Toggle(true)
    window:SetSidebar(true)
    assert(window:IsSidebarCollapsed())
    window:SetSidebar(false)
    assert(not window:IsSidebarCollapsed())
    window:SetStars(false)
    assert(not window:GetStars())
    window:SetStars(true)
    assert(window:GetStars())
    settings:Select(sub)
    settings:SelectMain()
    general:Collapse()
    assert(general:IsCollapsed())
    general:Expand()
    toggle:Set(false)
    assert(toggle:Get() == false)
    home:Select()
    window:SetSubTitle("Updated footer")
    assert((window.MobileButton ~= nil) == resolution[3])
    services.UserInputService.InputBegan:Fire(
        { KeyCode = environment.Enum.KeyCode.G, UserInputType = environment.Enum.UserInputType.Keyboard },
        false
    )
    assert(not window.Visible)
    services.UserInputService.InputBegan:Fire(
        { KeyCode = environment.Enum.KeyCode.G, UserInputType = environment.Enum.UserInputType.Keyboard },
        false
    )
    assert(window.Visible)
    if window.MobileButton then
        local input = {
            UserInputType = environment.Enum.UserInputType.Touch,
            Position = environment.Vector2.new(350, 300),
        }
        window.MobileButton.InputBegan:Fire(input)
        services.UserInputService.InputEnded:Fire(input)
        assert(not window.Visible)
        window:Toggle(true)
    end
    window:FocusSearch()
    local entry = { window = snapshot(window.Gui), config = nextUI:ExportConfig() }
    output[#output + 1] = entry
    window:OpenStyleSettings()
    entry.styles = snapshot(window.Gui)
    window:Toggle(false)
    window:Toggle(true)
    window:OpenFavorites()
    entry.favorites = snapshot(window.Gui)
    nextUI:_Prune()
    assert(nextUI:Destroy())
end
local json = serde.encode("json", output)
local function canonical(value)
    if type(value) ~= "table" then
        return serde.encode("json", value)
    end
    local keys, entries = {}, {}
    for key in pairs(value) do
        table.insert(keys, key)
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    for _, key in ipairs(keys) do
        table.insert(entries, serde.encode("json", tostring(key)) .. ":" .. canonical(value[key]))
    end
    return "{" .. table.concat(entries, ",") .. "}"
end
local digest = serde.hash("sha256", canonical(output))
if process.args[3] then
    fs.writeFile(process.args[3], serde.encode("json", { referenceRelease = "v1.3.5-valhalla.17", sha256 = digest }))
elseif not process.args[1] then
    local reference = serde.decode("json", fs.readFile("tests/fixtures/window-composition.json"))
    assert(digest == reference.sha256, "GUI composition differs from the approved reference")
end
if process.args[2] then
    fs.writeFile(process.args[2], json)
end
print(
    "Window composition passed: PC/mobile construction, tabs, sections, sidebar, stars, controls, styles, favorites and shutdown."
)
