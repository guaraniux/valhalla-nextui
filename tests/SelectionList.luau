-- Propósito: Verifica tarjetas reutilizables, orden, exclusiones, perfiles y geometría compartida.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local function find(node, predicate)
    if predicate(node) then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local result = find(child, predicate)
        if result then
            return result
        end
    end
end
for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment = createEnvironment(table.unpack(resolution))
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    ui.TitleCase, ui.ThemeSweep = false, false
    local window = ui:CreateWindow({ Title = "Test", Logo = false, Glass = false })
    local section = window:AddTab("Test"):AddSection({ Title = "Test", Side = "Full" })
    local clicks = 0
    local items = {
        {
            Id = "a",
            Title = "First",
            Image = "rbxassetid://42",
            Details = "1 vote",
            Badge = { Text = "1234", Tone = "Success" },
        },
        { Id = "b", Title = "Second", Image = "rbxassetid://43", Details = "2 votes" },
    }
    local choice = section:AddChoiceCards({
        Items = items,
        DetailsPosition = "Below",
        Flag = "selected",
        Default = "a",
        Callback = function()
            clicks += 1
        end,
    })
    local priorities = section:AddPriorityList({
        Items = items,
        Flag = "preferences",
        Default = { order = { "b", "a" }, excluded = {
            b = true,
        } },
    })
    assert(choice:Get() == "a" and priorities:Get().order[1] == "b")
    local firstTitle = find(choice.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "First"
    end)
    local badge = firstTitle.Parent:FindFirstChild("SelectionBadge")
    assert(badge and find(badge, function(n)
        return n.Text == "1234"
    end))
    assert(badge.Position.X.Offset == -10 and badge.Position.Y.Offset == 10)
    assert(
        firstTitle.Position.X.Offset + firstTitle.Size.X.Offset
            <= badge.Position.X.Scale * firstTitle.Parent.Size.X.Offset
                + badge.Position.X.Offset
                - badge.Size.X.Offset
    )
    assert(badge.BackgroundColor3 == environment.Color3.fromRGB(96, 214, 140))
    items[1].Badge.Text = "10000"
    choice:SetItems(items)
    badge = firstTitle.Parent:FindFirstChild("SelectionBadge")
    assert(
        find(badge, function(n)
            return n.Text == "10000"
        end),
        "In-place metadata updates must refresh exact quantities"
    )
    items[1].Badge = nil
    choice:SetItems(items)
    assert(firstTitle.Parent:FindFirstChild("SelectionBadge") == nil)
    local second = assert(find(choice.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "Second"
    end)).Parent
    local title = second:FindFirstChild("SelectionLabel")
    local details = second:FindFirstChild("SelectionDetails")
    assert(title.Position.Y.Offset + title.Size.Y.Offset < details.Position.Y.Offset)
    second:FindFirstChild("Select").MouseButton1Click:Fire()
    assert(choice:Get() == "b" and clicks == 1)
    choice:SetLocked(true)
    second:FindFirstChild("Select").MouseButton1Click:Fire()
    assert(clicks == 1)
    local row = assert(find(priorities.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "First"
    end)).Parent
    row:FindFirstChild("MoveUp").MouseButton1Click:Fire()
    assert(priorities:Get().order[1] == "a")
    row:FindFirstChild("Include").MouseButton1Click:Fire()
    assert(priorities:Get().excluded.a == true)
    local saved = ui:ExportConfig()
    local automatic = section:AddPriorityList({
        Items = items,
        Default = { order = { "a", "b" }, excluded = {} },
        Flag = "automatic",
        Reorderable = false,
        ShowDetails = true,
    })
    local automaticRow = find(automatic.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "First"
    end).Parent
    assert(not automaticRow:FindFirstChild("MoveUp") and not automaticRow:FindFirstChild("MoveDown"))
    automatic:SetDisplayOrder({ "b", "a" })
    local secondRow = find(automatic.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "Second"
    end).Parent
    assert(secondRow.Position.Y.Offset < automaticRow.Position.Y.Offset)
    assert(
        automatic:Get().order[1] == "a" and ui:ExportConfig().automatic.order[1] == "a",
        "Computed order never overwrites saved fallback"
    )
    automaticRow:FindFirstChild("Include").MouseButton1Click:Fire()
    assert(automatic:Get().excluded.a and automatic:Get().order[1] == "a")
    automatic:Destroy()
    local display = section:AddChoiceCards({
        ReadOnly = true,
        Items = {
            { Id = "owned", Title = "Owned", Highlighted = true },
            { Id = "missing", Title = "Missing", Dimmed = true },
        },
        Callback = function()
            clicks += 100
        end,
    })
    local owned = find(display.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "Owned"
    end).Parent
    local missing = find(display.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "Missing"
    end).Parent
    assert(not display.Gui:FindFirstChild("Locked").Visible, "Read-only cards do not dim the whole gallery")
    assert(owned:FindFirstChild("Dimmed") == nil and missing:FindFirstChild("Dimmed").Visible)
    assert(owned:FindFirstChildOfClass("UIStroke").Transparency == 0)
    local oldClicks = clicks
    owned:FindFirstChild("Select").MouseButton1Click:Fire()
    assert(display:Get() == "" and clicks == oldClicks)
    for _, theme in ipairs(ui.ThemeOrder) do
        ui:SetTheme(theme, true)
        assert(owned:FindFirstChildOfClass("UIStroke").Color == ui.Theme.Accent)
        assert(missing:FindFirstChildOfClass("UIStroke").Color == ui.Theme.Border)
    end
    display:SetItems({
        { Id = "owned", Title = "Owned", Dimmed = true },
        { Id = "missing", Title = "Missing", Highlighted = true },
    })
    assert(owned:FindFirstChild("Dimmed").Visible and not missing:FindFirstChild("Dimmed").Visible)
    assert(display:Get() == "")
    local readOnlyPriority = section:AddPriorityList({ ReadOnly = true, Items = items })
    local firstReadOnly = find(readOnlyPriority.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "First"
    end).Parent
    firstReadOnly:FindFirstChild("Include").MouseButton1Click:Fire()
    assert(not readOnlyPriority:Get().excluded.a)
    readOnlyPriority:Destroy()
    display:Destroy()
    choice:Set("a", true)
    priorities:Set({ order = { "a", "b" }, excluded = {} }, true)
    assert(ui:ApplyConfig(saved) and choice:Get() == "b" and priorities:Get().excluded.a)
    choice:SetItems({})
    assert(choice:Get() == "b", "Refreshing data must not erase the saved choice")
    choice:SetItems(items)
    for _, theme in ipairs(ui.ThemeOrder) do
        assert(ui:SetTheme(theme, true))
    end
    choice:Destroy()
    assert(choice:Set("a") == false and choice:SetItems(items) == false, "Destroyed controls reject late setters")
    ui:Destroy()
end
print("Selection lists passed: native cards, selected IDs, ordered exclusions, config restoration and PC/mobile.")
