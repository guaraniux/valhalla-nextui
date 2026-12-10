-- Propósito: Verifica datos explícitos, temas, traducciones, medidas responsive y cierre de InfoGrid.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local compute = luau.load(fs.readFile("source/rendering/InfoGridLayout.lua"))().compute
assert(compute(600, 1).height >= 124 and compute(600, 1).photoHeight >= 124)
local compact = compute(600, 6, nil, false)
assert(compact.gridX == 0 and compact.gridY == 0 and compact.columns == 2)
assert(compact.photoWidth == 0 and compact.photoHeight == 0 and compact.imageSize == 0)
assert(compute(600, 1, nil, false).fieldWidth == 600, "An image-free single field must span the row")
local stacked = compute(600, 2, nil, true, 1)
assert(stacked.columns == 1 and stacked.fieldWidth == 468 and stacked.height == 124)
for _, width in ipairs({ 240, 320, 440, 600 }) do
    local layout = compute(width, 4)
    assert(layout.fieldWidth > 0 and layout.height > 0)
    assert(layout.gridX + layout.columns * layout.fieldWidth + (layout.columns - 1) * layout.gap <= width)
    assert((layout.gridX > 0) == (width >= 440))
end
local function find(node, name)
    if node.Name == name then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local value = find(child, name)
        if value then
            return value
        end
    end
end
for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment, services = createEnvironment(table.unpack(resolution))
    services.TextService.GetTextSize = function(_, text, size, _, bounds)
        local count = math.max(1, math.ceil(#text * size * 0.5 / math.max(1, bounds.X)))
        return environment.Vector2.new(math.min(#text * size * 0.5, bounds.X), count * size)
    end
    local jobs = {}
    environment.task.spawn = function(callback)
        table.insert(jobs, callback)
    end
    local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    nextUI.TitleCase, nextUI.ThemeSweep = false, false
    local provider = { language = "es", listeners = {} }
    function provider:getLanguage()
        return self.language
    end
    function provider:registerNamespace()
        return function() end
    end
    function provider:subscribe(callback)
        self.listeners[callback] = true
        return function()
            self.listeners[callback] = nil
        end
    end
    function provider:translate(key, values, fallback)
        if key == "demo.title" then
            return self.language == "es" and "Dato" or "Field"
        end
        if key == "demo.value" then
            return tostring(values.count) .. (self.language == "es" and " unidades" or " units")
        end
        return fallback or key
    end
    nextUI:SetLocalization(provider)
    local window = nextUI:CreateWindow({ Title = "Example", Glass = false, Logo = false })
    local tab = window:AddTab("Home")
    local grid = tab:AddInfoGrid({
        Fields = {
            { Id = "first", TitleKey = "demo.title", Icon = "user", Value = 0 },
            { Id = "second", Title = "Second", Value = false },
            { Id = "third", Title = "Third" },
            { Id = "fourth", Title = "Fourth" },
        },
    })
    local imageJobs = #jobs
    local stacked = tab:AddInfoGrid({
        Columns = 1,
        Fields = {
            { Id = "name", Title = "Item", Value = "Example" },
            { Id = "rarity", Title = "Rarity", Value = "Rare" },
        },
    })
    for _, width in ipairs({ 240, 440, 600 }) do
        stacked.Gui.Parent.Size = environment.UDim2.fromOffset(width, 1000)
        stacked.Gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
        local name, rarity = find(stacked.Gui, "nameCard"), find(stacked.Gui, "rarityCard")
        assert(name.Position.X.Offset == rarity.Position.X.Offset)
        assert(rarity.Position.Y.Offset == name.Position.Y.Offset + name.Size.Y.Offset + 8)
        assert(rarity.Position.Y.Offset + rarity.Size.Y.Offset == stacked.Gui.Size.Y.Offset)
    end
    stacked:Destroy()
    imageJobs = #jobs
    assert(not pcall(function()
        tab:AddInfoGrid({ Columns = 3, Fields = { { Id = "invalid" } } })
    end))
    local plain = tab:AddInfoGrid({
        ShowImage = false,
        Image = "https://example.test/unused.png",
        Fields = {
            { Id = "state", TitleKey = "demo.title", Icon = "activity", Value = 0 },
            { Id = "count", Title = "Count", Icon = "hash", Value = false },
        },
    })
    assert(find(plain.Gui, "ImageCard") == nil and find(plain.Gui, "Placeholder") == nil)
    assert(#jobs == imageJobs, "An image-free grid must not start image loading")
    assert(not plain:SetImage("https://example.test/unused.png"))
    assert(find(plain.Gui, "stateValue").Text == "0" and find(plain.Gui, "countValue").Text == "false")
    for _, width in ipairs({ 240, 320, 440, 600 }) do
        plain.Gui.Parent.Size = environment.UDim2.fromOffset(width, 1000)
        plain.Gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
        local first, second = find(plain.Gui, "stateCard"), find(plain.Gui, "countCard")
        assert(first.Position.X.Offset == 0 and first.Position.Y.Offset == 0)
        assert(second.Position.X.Offset + second.Size.X.Offset <= width + 0.01)
        assert((first.Position.Y.Offset == second.Position.Y.Offset) == (width >= 308))
    end
    assert(find(grid.Gui, "firstValue").Text == "0" and find(grid.Gui, "secondValue").Text == "false")
    assert(find(grid.Gui, "thirdValue").Text == "—")
    assert(not grid:SetValues({ first = "Partial change", missing = "Invalid" }))
    assert(find(grid.Gui, "firstValue").Text == "0")
    assert(grid:Set("third", nextUI:Message("demo.value", nil, { count = 2 })))
    assert(find(grid.Gui, "thirdValue").Text == "2 unidades")
    provider.language = "en"
    for callback in pairs(provider.listeners) do
        callback("en")
    end
    assert(find(grid.Gui, "firstLabel").Text == "Field" and find(grid.Gui, "thirdValue").Text == "2 units")
    assert(find(plain.Gui, "stateLabel").Text == "Field")
    grid:Set("fourth", string.rep("Long value ", 40))
    for _, width in ipairs({ 240, 320, 440, 600 }) do
        grid.Gui.Parent.Size = environment.UDim2.fromOffset(width, 1000)
        grid.Gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
        for _, id in ipairs({ "first", "second", "third", "fourth" }) do
            local card = find(grid.Gui, id .. "Card")
            assert(card.Position.X.Offset >= 0 and card.Position.X.Offset + card.Size.X.Offset <= width + 0.01)
            assert(card.Position.Y.Offset + card.Size.Y.Offset <= grid.Gui.Size.Y.Offset)
        end
    end
    for _, theme in ipairs(nextUI.ThemeOrder) do
        assert(nextUI:SetTheme(theme, true))
        assert(find(grid.Gui, "firstCard").BackgroundColor3 == nextUI.Theme.Element)
        assert(find(plain.Gui, "stateCard").BackgroundColor3 == nextUI.Theme.Element)
    end
    grid:SetImage("rbxthumb://explicit-image")
    assert(find(grid.Gui, "Image").Image == "rbxthumb://explicit-image")
    assert(find(grid.Gui, "Image").Visible and not find(grid.Gui, "Placeholder").Visible)
    grid:SetImage(nil)
    assert(not find(grid.Gui, "Image").Visible and find(grid.Gui, "Placeholder").Visible)
    assert(find(grid.Gui, "Placeholder").Size.X.Offset == 24)
    local firstIcon = find(grid.Gui, "firstCard"):FindFirstChildOfClass("Frame"):FindFirstChildOfClass("ImageLabel")
    assert(firstIcon.Size.X.Offset == 16)
    grid:SetImage("rbxthumb://explicit-image")
    grid:SetImage("https://example.test/old.png")
    local late = jobs[#jobs]
    grid:SetImage("rbxassetid://42")
    late()
    assert(find(grid.Gui, "Image").Image == "rbxassetid://42")
    grid:Destroy()
    assert(not grid:Set("first", "After close") and not grid:SetImage("rbxassetid://43"))
    plain:Destroy()
    assert(nextUI:Destroy())
end
print(
    "InfoGrid passed: explicit values, false/zero, atomic updates, localization, 12 themes, responsive geometry and stale images."
)
