-- Propósito: Verifica selección visual, perfiles, filtros, límites y cierre de tarjetas en PC y móvil.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local createProvider = require("./support/LocalizationProvider")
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
    local delays = {}
    environment.task.delay = function(_, callback)
        table.insert(delays, callback)
    end
    local function flush()
        local pending = delays
        delays = {}
        for _, callback in ipairs(pending) do
            callback()
        end
    end
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    ui.TitleCase, ui.ThemeSweep = false, false
    local provider = createProvider()
    ui:SetLocalization(provider)
    local window = ui:CreateWindow({ Title = "Test", Glass = false, Logo = false })
    local section = window:AddTab("Test"):AddSection({ Title = "Test", Side = "Full", ContentSpacing = 16 })
    assert(section.Body:FindFirstChildOfClass("UIListLayout").Padding.Offset == 16)
    local choices = section:AddDropdown({
        TitleKey = "example.section",
        Style = "Cards",
        Flag = "box",
        Search = true,
        Values = { "one", "two", "three" },
        ValueLabels = { one = "First box", two = "Second box", three = "Third box" },
        ValueImages = { one = "rbxassetid://42", two = "rbxassetid://43" },
        ValueDetails = { one = "1000 coins", two = "2000 coins" },
        Default = "one",
        PlaceholderIcon = "package",
    })
    assert(choices.Gui and find(choices.Gui, function(n)
        return n.Name == "SelectionImage"
    end), "Cards require an image preview")
    local image = find(choices.Gui, function(n)
        return n.Name == "SelectionImage"
    end)
    assert(image.Image == "rbxassetid://42" and choices:Get() == "one")
    assert(find(choices.Gui, function(n)
        return n.Name == "SelectionDetails" and n.Text == "1000 coins"
    end))
    assert(not choices.Gui.ClipsDescendants, "The preview owner must not clip the shared card stroke")
    assert(image.Parent.Position.X.Offset == 10, "Thumbnails use the same left inset as information cards")
    local previewLabel = find(choices.Gui, function(n)
        return n.Name == "SelectionLabel"
    end)
    assert(previewLabel.Position.X.Offset == 68, "Text follows thumbnail and the shared 10px gap")
    local caption = find(choices.Gui, function(n)
        return n.Text == "Opciones"
    end)
    assert(
        previewLabel.Position.Y.Offset == caption.Position.Y.Offset + caption.Size.Y.Offset + 4,
        "Caption/value spacing must use the same layout as statistics cards"
    )
    assert(image.BorderSizePixel == 0 and image.Parent.BorderSizePixel == 0)
    provider:change("en")
    assert(
        find(choices.Gui, function(n)
            return n.Text == "Options"
        end),
        "Card captions follow localization"
    )
    for _, theme in ipairs(ui.ThemeOrder) do
        assert(ui:SetTheme(theme, true))
        assert(image.Parent.Parent.BackgroundColor3 == ui.Theme.Element)
    end
    local function popup()
        ui._toggleDrop(choices.Gui)
        return assert(find(window.Gui, function(n)
            return n.Name == "DropPopup"
        end))
    end
    local function item(root, text)
        return assert(find(root, function(n)
            return n.Name == "SelectionLabel" and n.Text == text
        end)).Parent
    end
    local p = popup()
    assert(
        p.AbsolutePosition.X >= window._main.AbsolutePosition.X
            and p.AbsolutePosition.Y >= window._main.AbsolutePosition.Y
    )
    assert(p.AbsolutePosition.X + p.AbsoluteSize.X <= window._main.AbsolutePosition.X + window._main.AbsoluteSize.X + 1)
    assert(p.AbsolutePosition.Y + p.AbsoluteSize.Y <= window._main.AbsolutePosition.Y + window._main.AbsoluteSize.Y + 1)
    local first, secondCard = item(p, "First box"), item(p, "Second box")
    assert(find(secondCard, function(n)
        return n.Text == "2000 coins"
    end))
    local scrollbar
    for _, current in ipairs(ui._scrollers) do
        if current.sf == first.Parent then
            scrollbar = current
            break
        end
    end
    assert(scrollbar)
    local scale = first.AbsoluteSize.X / first.Size.X.Offset
    assert(
        math.abs(first.AbsolutePosition.X - p.AbsolutePosition.X - 20 * scale) < 0.01,
        "Gallery content must use the same 20px inset as main pages"
    )
    local thumbRight = scrollbar.thumb.AbsolutePosition.X + scrollbar.thumb.AbsoluteSize.X
    assert(
        math.abs(p.AbsolutePosition.X + p.AbsoluteSize.X - thumbRight - 3 * scale) < 0.01,
        "Gallery thumb must use the same 3px edge inset as main pages"
    )
    assert(first.Position.X.Offset >= 1 and first.Position.Y.Offset >= 1, "Gallery strokes need space inside the clip")
    assert(
        first.Position.X.Offset ~= secondCard.Position.X.Offset
            or first.Position.Y.Offset ~= secondCard.Position.Y.Offset
    )
    local second = item(p, "Second box")
    local control = assert(second:FindFirstChild("Select"))
    control.MouseButton1Click:Fire()
    flush()
    assert(choices:Get() == "two" and image.Image == "rbxassetid://43" and ui:ExportConfig().box == "two")
    p = popup()
    local search = find(p, function(n)
        return n:IsA("TextBox")
    end)
    search.Text = "three"
    search:GetPropertyChangedSignal("Text"):Fire()
    assert(not item(p, "First box").Visible and item(p, "Third box").Visible)
    assert(item(p, "Third box").Position.X.Offset == 20 and item(p, "Third box").Position.Y.Offset == 1)
    choices:SetLocked(true)
    flush()
    control.MouseButton1Click:Fire()
    assert(choices:Get() == "two", "A stale popup button cannot change a locked selection")
    assert(not find(window.Gui, function(n)
        return n.Name == "DropPopup"
    end), "Locking closes the gallery")
    ui._toggleDrop(choices.Gui)
    assert(not find(window.Gui, function(n)
        return n.Name == "DropPopup"
    end), "Locked selections cannot reopen")
    choices:SetLocked(false)
    choices:SetValueImages({ two = "rbxassetid://44" })
    choices:SetValueDetails({ two = "2500 coins" })
    assert(find(choices.Gui, function(n)
        return n.Text == "2500 coins"
    end))
    assert(image.Image == "rbxassetid://44")
    local saved = ui:ExportConfig()
    choices:Set("one")
    assert(ui:ApplyConfig(saved) and choices:Get() == "two")
    choices:SetValueLabels({ one = "First box", two = "Caja dos", three = "Third box" })
    assert(find(choices.Gui, function(n)
        return n.Text == "Caja dos"
    end))
    choices:Set("three")
    assert(image.Image == "" and find(choices.Gui, function(n)
        return n.Name == "SelectionPlaceholder"
    end).Visible)
    window._main.Size = environment.UDim2.fromOffset(320, 360)
    p = popup()
    assert(
        item(p, "First box").Position.X.Offset == 20 and item(p, "Caja dos").Position.X.Offset == 20,
        "A narrow popup must use a single column"
    )
    assert(p.AbsolutePosition.Y + p.AbsoluteSize.Y <= window._main.AbsolutePosition.Y + window._main.AbsoluteSize.Y + 1)
    ui._toggleDrop(choices.Gui)
    flush()
    p = popup()
    ui:Destroy()
    assert(p.Parent == nil, "Destroying the library removes open galleries and their image observers")
end
print(
    "Dropdown cards passed: compact preview, image selection, profile IDs, filtering, PC/mobile bounds, locks and cleanup."
)
