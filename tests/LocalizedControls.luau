-- Propósito: Verifica etiquetas dinámicas, IDs estables e insignias sin alterar perfiles ni temas.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local environment = createEnvironment(1280, 720, false)
local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
ui.TitleCase, ui.ThemeSweep = false, false
local window = ui:CreateWindow({ Title = "Test", Glass = false, Logo = false })
local section = window:AddTab({ Title = "Test" }):AddSection({ Title = "Test", Side = "Full" })
local labels = { one = "Primero", two = "Segundo" }
local dropdown = section:AddDropdown({
    Title = "Choice",
    Flag = "choice",
    Values = { "one", "two" },
    ValueLabels = labels,
    Default = "one",
})
local function find(node, text)
    if node.Text == text then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local found = find(child, text)
        if found then
            return found
        end
    end
end
assert(find(window.Gui, "Primero") and dropdown:Get() == "one")
dropdown:SetValueLabels({ one = "First", two = "Second" })
assert(find(window.Gui, "First") and ui:ExportConfig().choice == "one")
dropdown:Set("two")
assert(find(window.Gui, "Second") and ui:ExportConfig().choice == "two")
local multi = section:AddDropdown({
    Title = "Multiple",
    Values = { "one", "two" },
    Multi = true,
    ValueLabels = labels,
    Default = { "one", "two" },
})
assert(find(window.Gui, "Primero, Segundo") and #multi:Get() == 2)
local label = section:AddLabel("Initial")
label:Set(ui:Message("ui.none", "Fallback"))
assert(find(window.Gui, "Fallback"))
local row = section:AddToggleRow({
    Cards = true,
    Items = {
        { Title = "Short", Caption = "Role", Style = "Switch" },
        { Title = "A longer title that wraps naturally", Badge = "role", Style = "Checkbox" },
    },
})
for _, toggle in ipairs(row.Controls) do
    local frame = toggle.Gui
    for _, child in ipairs(frame:GetChildren()) do
        if child:IsA("Frame") and (child.Size.X.Offset == 34 or child.Size.X.Offset == 20) then
            assert(child.AnchorPoint.X == 1 and child.Position.X.Offset == -4 and child.Position.Y.Scale == 0.5)
        end
    end
end
local caption = assert(row.Controls[1].Gui:FindFirstChild("CardCaption"))
local content = assert(find(row.Controls[1].Gui, "Short"))
local scale = ui.TextScale or 1
assert(
    caption:IsA("TextLabel")
        and caption.BackgroundTransparency == 1
        and caption.TextSize == math.floor(11 * scale + 0.5)
)
assert(
    content.TextSize == math.floor(13 * scale + 0.5)
        and caption.AbsolutePosition.Y + caption.AbsoluteSize.Y < content.AbsolutePosition.Y
)
ui:Destroy()
print(
    "Localized controls passed: display labels, stable IDs, multi-select, dynamic messages and actual switch/checkbox geometry."
)
