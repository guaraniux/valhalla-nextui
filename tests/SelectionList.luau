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
        { Id = "a", Title = "First", Image = "rbxassetid://42", Details = "1 vote" },
        { Id = "b", Title = "Second", Image = "rbxassetid://43", Details = "2 votes" },
    }
    local choice = section:AddChoiceCards({
        Items = items,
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
    local second = assert(find(choice.Gui, function(n)
        return n.Name == "SelectionLabel" and n.Text == "Second"
    end)).Parent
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
