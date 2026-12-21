-- Propósito: Verifica retratos independientes, títulos reactivos, atenuación y márgenes de tarjetas compactas.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local create = require("./support/GuiEnvironment")
local environment = create(390, 844, true)
local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
ui.TitleCase, ui.ThemeSweep = false, false
ui:CreateWindow({ Title = "Test", Logo = false, Glass = false })
local panel = ui:AddWindow({ Overlay = true, Resizable = false, Width = 280, Height = 220 })
local grid = panel:AddInfoGrid({
    Compact = true,
    Dimmable = true,
    Fields = {
        { Id = "name", Title = "Role", Icon = "id", Value = "Player name" },
    },
})
local function find(parent, name)
    if parent.Name == name then
        return parent
    end
    for _, child in ipairs(parent:GetChildren()) do
        local found = find(child, name)
        if found then
            return found
        end
    end
end
for _, width in ipairs({ 140, 200, 252, 400 }) do
    grid.Gui.Parent.Size = environment.UDim2.fromOffset(width, 800)
    grid.Gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    local photo, data = assert(find(grid.Gui, "ImageCard")), assert(find(grid.Gui, "nameCard"))
    assert(photo.Size.X.Offset == 64 and data.Position.X.Offset - photo.Position.X.Offset - photo.Size.X.Offset == 8)
    assert(photo.Size.Y.Offset == data.Size.Y.Offset, "The portrait and data containers share their height")
    assert(photo.Position.X.Offset == 1 and data.Position.X.Offset + data.Size.X.Offset <= width - 1)
    assert(find(photo, "Image").Size.X.Offset == 48, "The image keeps eight pixels inside its container")
end
assert(grid:SetFieldTitle("name", "Hero") and find(grid.Gui, "nameLabel").Text == "Hero")
assert(not grid:SetFieldTitle("absent", "ignored"))
assert(grid:SetDimmed(true) and grid.Gui.GroupTransparency == 0.5)
assert(grid:SetDimmed(false) and grid.Gui.GroupTransparency == 0)
for _, theme in ipairs(ui.ThemeOrder) do
    assert(ui:SetTheme(theme, true))
    assert(grid:SetDimmed(true))
    assert(grid:SetDimmed(false))
end
grid:Destroy()
assert(not grid:SetDimmed(true) and not grid:SetFieldTitle("name", "ignored"))
ui:Destroy()
print("Compact InfoGrid passed: separate image, spacing, dynamic title, opacity and cleanup.")
