-- Propósito: Verifica listas compactas y paneles auxiliares adaptables sin alterar ventanas heredadas.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
for _, size in ipairs({ { 1280, 720, false }, { 390, 844, true }, { 600, 280, true } }) do
    local env, services = createEnvironment(table.unpack(size))
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = env, injectGlobals = true })()
    ui.TitleCase, ui.ThemeSweep = false, false
    local window = ui:CreateWindow({ Title = "Main", Logo = false, Glass = false })
    local panel = ui:AddWindow({
        Overlay = true,
        Title = "Test",
        Width = 336,
        Height = 392,
        Resizable = false,
        FitViewport = true,
        Closable = false,
        Visible = false,
        Position = env.UDim2.new(0.5, -168, 0, 96),
    })
    local cards = panel:AddChoiceCards({
        Compact = true,
        Items = {
            { Id = "a", Title = "First", Image = "rbxassetid://42", Details = "1" },
            { Id = "b", Title = "Second", Image = "rbxassetid://43", Details = "2" },
        },
    })
    panel:Show()
    assert(
        panel.Gui.Parent == window.Gui and panel.Gui.ZIndex > (window._main.ZIndex or 1),
        "Overlay panels must render above the main window"
    )
    window:Toggle(false)
    assert(panel.Visible and panel.Gui.Parent ~= window._main)
    local first
    for _, child in ipairs(cards.Gui:GetChildren()) do
        if child.Name == "SelectionCard" then
            first = child
            break
        end
    end
    assert(first and first.Size.Y.Offset == 48 and cards.Gui.Size.Y.Offset == 104)
    local photo = first:GetChildren()[2]
    for _, child in ipairs(first:GetChildren()) do
        if child.Size.X.Offset == 32 then
            photo = child
        end
    end
    assert(photo.Size.X.Offset == 32)
    local gui = panel.Gui.Parent
    local function bounds()
        gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
        local pos, dimensions = panel.Gui.AbsolutePosition, panel.Gui.AbsoluteSize
        assert(pos.X >= 11.99 and pos.Y >= 11.99)
        assert(
            pos.X + dimensions.X <= gui.AbsoluteSize.X - 11.99 and pos.Y + dimensions.Y <= gui.AbsoluteSize.Y - 11.99
        )
    end
    bounds()
    services.resizeViewport(300, 230)
    bounds()
    services.resizeViewport(1280, 720)
    bounds()
    assert(panel.Gui.Size.X.Offset == 336 and panel.Gui.Size.Y.Offset == 392, "Configured size must recover")
    panel:SetPosition(env.Vector2.new(-500, -500))
    bounds()
    panel.Gui
        :FindFirstChild("Header").InputBegan
        :Fire({ UserInputType = env.Enum.UserInputType.Touch, Position = env.Vector2.new(20, 20) })
    services.UserInputService.InputChanged:Fire({
        UserInputType = env.Enum.UserInputType.Touch,
        Position = env.Vector2.new(9000, 9000),
    })
    bounds()
    services.UserInputService.InputEnded:Fire({ UserInputType = env.Enum.UserInputType.Touch })
    panel:Destroy()
    local fitted = ui:AddWindow({
        Title = "Content",
        Overlay = true,
        Width = 560,
        Height = 400,
        AutoHeight = true,
        Resizable = false,
        FitViewport = true,
        Visible = false,
    })
    local stack = fitted.Gui:FindFirstChild("Body"):FindFirstChild("Stack")
    -- Nota: El entorno simulado no calcula AutomaticSize; se inyecta únicamente su medida nativa de salida.
    stack.Size = env.UDim2.new(1, -28, 0, 180)
    stack:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    assert(fitted:GetSize().Y == 232, "Content fit includes header, top inset and the stack including bottom padding")
    stack.Size = env.UDim2.new(1, -28, 0, 100)
    stack:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    assert(fitted:GetSize().Y == 152, "Removing content must shrink the window")
    services.resizeViewport(300, 130)
    fitted.Gui.Parent:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    assert(fitted:GetSize().Y <= 106, "Content fit still respects a short viewport")
    services.resizeViewport(1280, 720)
    fitted.Gui.Parent:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    assert(fitted:GetSize().Y == 152)
    fitted:Destroy()
    ui:Destroy()
end
print("Auxiliary windows passed: compact native cards, fixed viewport fit/recovery, drag bounds and PC/mobile.")
