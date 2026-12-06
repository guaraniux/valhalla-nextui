-- Propósito: Verifica tres tarjetas horizontales con miniaturas superiores sin alterar las listas existentes.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local create = require("./support/GuiEnvironment")
for _, size in ipairs({ { 1280, 720, false }, { 390, 844, true }, { 600, 280, true } }) do
    local env = create(table.unpack(size))
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = env, injectGlobals = true })()
    ui.TitleCase, ui.ThemeSweep = false, false
    ui:CreateWindow({ Title = "Main", Logo = false, Glass = false })
    local panel = ui:AddWindow({
        Title = "Tiles",
        Width = 560,
        Height = 328,
        Overlay = true,
        FitViewport = true,
        Resizable = false,
    })
    local choice = panel:AddChoiceCards({
        Layout = "Tiles",
        Columns = 3,
        Flag = "selected",
        Default = "a",
        Items = {
            { Id = "a", Title = "Research Facility", Image = "rbxassetid://1", Details = "Classic · 1 vote" },
            { Id = "b", Title = "Bank 2", Image = "rbxassetid://2", Details = "Classic · 2 votes" },
            { Id = "c", Title = "House 2", Image = "rbxassetid://3", Details = "Classic · 3 votes" },
        },
    })
    local cards = {}
    for _, node in ipairs(choice.Gui:GetChildren()) do
        if node.Name == "SelectionCard" then
            table.insert(cards, node)
        end
    end
    table.sort(cards, function(a, b)
        return a.Position.X.Offset < b.Position.X.Offset
    end)
    assert(#cards == 3 and cards[1].Position.Y.Offset == cards[3].Position.Y.Offset)
    assert(choice.Gui.Size.Y.Offset == 136 and cards[1].Size.Y.Offset == 136)
    assert(
        cards[1].Position.X.Offset == 0
            and cards[3].Position.X.Offset + cards[3].Size.X.Offset <= choice.Gui.AbsoluteSize.X + 0.1
    )
    local label = cards[1]:FindFirstChild("SelectionLabel")
    assert(
        label.Position.X.Offset == 10
            and label.Position.Y.Offset >= 68
            and label.Size.X.Offset == cards[1].Size.X.Offset - 20
    )
    assert(label.TextWrapped and label.Size.Y.Offset <= label.TextSize * 2)
    cards[3]:FindFirstChild("Select").MouseButton1Click:Fire()
    assert(choice:Get() == "c")
    local fluid = panel:AddChoiceCards({
        Layout = "Tiles",
        Columns = 3,
        ImageAspectRatio = 16 / 9,
        Items = {
            { Id = "a", Title = "Research Facility", Image = "rbxassetid://1" },
            { Id = "b", Title = "Bank 2", Image = "rbxassetid://2" },
            { Id = "c", Title = "House 2", Image = "rbxassetid://3" },
        },
    })
    for _, card in ipairs(fluid.Gui:GetChildren()) do
        if card.Name == "SelectionCard" then
            local picture
            for _, child in ipairs(card:GetChildren()) do
                if child:FindFirstChild("SelectionImage") then
                    picture = child
                end
            end
            local imageWidth = card.Size.X.Offset - 20
            assert(picture and picture.Size.X.Offset == imageWidth, "Fluid images fill their card with native margins")
            assert(math.abs(picture.Size.Y.Offset - imageWidth * 9 / 16) <= 0.5)
            assert(picture:FindFirstChild("SelectionImage").ScaleType == env.Enum.ScaleType.Crop)
            local name = card:FindFirstChild("SelectionLabel")
            assert(name.Position.Y.Offset >= picture.Size.Y.Offset + 20)
            assert(not card:FindFirstChild("SelectionDetails").Visible)
            assert(card.Size.Y.Offset >= name.Position.Y.Offset + name.Size.Y.Offset + 9.99)
        end
    end
    for _, theme in ipairs(ui.ThemeOrder) do
        ui:SetTheme(theme, true)
    end
    ui:Destroy()
end
print("Selection tiles passed: three horizontal maps, centered images, bounded text, selection and PC/mobile.")
