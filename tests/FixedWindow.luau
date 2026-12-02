-- Propósito: Comprueba el tamaño fijo, ajuste a pantalla y recuperación del máximo configurado.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
for _, touch in ipairs({ false, true }) do
    local environment, services = createEnvironment(1280, 720, touch)
    local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    nextUI.ThemeSweep = false
    local window = nextUI:CreateWindow({
        Title = "Example",
        Size = environment.Vector2.new(820, 520),
        Resizable = false,
        Glass = false,
        Logo = false,
    })
    local main = window._main
    assert(main.Size.X.Offset == 820 and main.Size.Y.Offset == 520)
    for _, child in ipairs(main:GetChildren()) do
        assert(not (child:IsA("TextButton") and child.ZIndex == 25), "Resize handle must not exist")
    end
    for _, size in ipairs({ { 390, 844 }, { 844, 390 }, { 1280, 720 } }) do
        services.resizeViewport(table.unpack(size))
        window.Gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
        assert(main.AbsoluteSize.X <= size[1] - 24 + 0.01)
        assert(main.AbsoluteSize.Y <= size[2] - 24 + 0.01)
        local before = main.Size
        services.UserInputService.InputChanged:Fire({
            UserInputType = environment.Enum.UserInputType.MouseMovement,
            Position = environment.Vector2.new(1600, 1200),
        })
        assert(main.Size == before)
    end
    assert(main.Size.X.Offset == 820 and main.Size.Y.Offset == 520)
    assert(nextUI:Destroy())
end
print("Fixed window passed: no resize handle, PC/mobile safe areas, orientation changes and maximum recovery.")
