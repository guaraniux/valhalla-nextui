-- Propósito: Verifica columnas mixtas, selección condicionada y tarjetas de interruptor sin superficie exterior.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local create = require("./support/GuiEnvironment")
for _, size in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment = create(table.unpack(size))
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    local window = ui:CreateWindow({ Title = "Test", Glass = false, Logo = false })
    local section = window:AddTab({ Title = "Test" }):AddSection({ Title = "Test", Side = "Full" })
    ui:SetFlag("active", false)
    local group = section:AddButtonGroup({
        Values = { "one", "two" },
        Flag = "method",
        Default = "one",
        SelectionWhen = "active",
    })
    local frame
    for _, child in ipairs(group.Gui:GetChildren()) do
        if child.ClassName == "Frame" then
            frame = child
            break
        end
    end
    local slider
    for _, child in ipairs(frame:GetChildren()) do
        if child.ClassName == "Frame" and child.ZIndex == 1 then
            slider = child
        end
    end
    assert(slider and not slider.Visible and group:Get() == "one")
    local function findLabel(node)
        if node.ClassName == "TextLabel" and node.Text:lower() == "one" then
            return node
        end
        for _, child in ipairs(node:GetChildren()) do
            local found = findLabel(child)
            if found then
                return found
            end
        end
    end
    local first = assert(findLabel(group.Gui))
    local inactiveColor = first.TextColor3
    first.Parent.MouseEnter:Fire()
    first.Parent.MouseLeave:Fire()
    assert(first.TextColor3 == inactiveColor, "Hover cannot activate the stored method when selection is suppressed")
    ui:SetFlag("active", true)
    assert(slider.Visible)
    group:Set("two")
    assert(group:Get() == "two" and ui.Flags.method == "two")
    ui:SetFlag("active", false)
    assert(not slider.Visible and group:Get() == "two", "Visual deselection must retain the stored method")
    local row = section:AddColumns({ Columns = 2, Name = "Mixed" })
    local count = row.Columns[1]:AddNumberInput({ Title = "Count", Min = 1, Max = 100, Default = 10 })
    local toggle = row.Columns[2]:AddToggle({ Title = "Panel", Style = "Switch", Default = true })
    local a, b = count.Gui, toggle.Gui
    -- Nota: El doble de GUI no calcula AutomaticSize; se simula el resultado publicado por el motor.
    local function automaticHeight(index, height)
        local column = row.Columns[index].Gui
        assert(column.AutomaticSize == environment.Enum.AutomaticSize.Y)
        column.Size = environment.UDim2.new(column.Size.X.Scale, column.Size.X.Offset, 0, height)
        column:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    end
    automaticHeight(1, 40)
    automaticHeight(2, 40)
    assert(a.Parent.Parent == row.Gui and b.Parent.Parent == row.Gui)
    assert(a.AbsolutePosition.X < b.AbsolutePosition.X and math.abs(a.AbsolutePosition.Y - b.AbsolutePosition.Y) < 0.01)
    assert(row.Gui.AbsoluteSize.Y >= a.AbsoluteSize.Y and row.Gui.AbsoluteSize.Y >= b.AbsoluteSize.Y)
    assert(row.Columns[1].Gui.BackgroundTransparency == 1 and row.Columns[2].Gui.BackgroundTransparency == 1)
    local more = row.Columns[2]:AddToggle({ Title = "More", Style = "Switch" })
    automaticHeight(2, 86)
    assert(row.Gui.AbsoluteSize.Y >= a.AbsoluteSize.Y + more.Gui.AbsoluteSize.Y)
    more.Gui:Destroy()
    automaticHeight(2, 40)
    assert(row.Gui.AbsoluteSize.Y >= a.AbsoluteSize.Y)
    local cards = section:AddToggleRow({ Cards = false, Items = { { Title = "Action", Icon = "user", Card = true } } })
    assert(cards.Controls[1].Gui.Parent.BackgroundTransparency == 1)
    local icon
    for _, node in ipairs(cards.Controls[1].Gui:GetChildren()) do
        if node.ClassName == "Frame" and node.Size.X.Offset == 32 then
            icon = node
        end
    end
    assert(icon, "Card formatting can keep its icon container without an outer card")
    assert(not pcall(function()
        section:AddColumns({ Columns = 0 })
    end))
    window.Gui:Destroy()
    ui:Destroy()
end
print(
    "Columns passed: mixed controls, shared height, transparent layout, native icon cards and conditional group selection."
)
