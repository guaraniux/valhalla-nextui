-- Propósito: Verifica alineación vertical, espacio del ejecutor, idioma y cierre del pie.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local function find(node, predicate)
    if predicate(node) then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local match = find(child, predicate)
        if match then
            return match
        end
    end
end
for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment = createEnvironment(table.unpack(resolution))
    environment._G.identifyexecutor = function()
        return "Example", "1"
    end
    local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    nextUI.TitleCase, nextUI.ThemeSweep = false, false
    local window = nextUI:CreateWindow({
        Title = "Example",
        SubTitle = "Developed by Example",
        FooterAlignment = "Left",
        FooterPadding = 18,
        FooterExecutor = true,
        Glass = false,
        Logo = false,
    })
    local credit = find(window.Gui, function(node)
        return node.Text == "Developed by Example"
    end)
    local executor = find(window.Gui, function(node)
        return node.Name == "FooterExecutor"
    end)
    assert(credit and executor and executor.Text == "Executor: Example · 1")
    assert(credit.TextYAlignment == environment.Enum.TextYAlignment.Center)
    assert(executor.TextYAlignment == credit.TextYAlignment)
    assert(credit.Position.Y.Offset == 1 and executor.Position.Y.Offset == 1)
    assert(credit.Size.Y.Offset == -1 and executor.Size.Y.Offset == -1)
    assert(executor.Position.X.Scale == 1 and executor.Position.X.Offset == -18)
    local footer = credit.Parent
    window:SetFooterStatus("Online users: 123456")
    local status = find(window.Gui, function(node)
        return node.Name == "FooterStatus"
    end)
    assert(status and status.Visible and status.Text == "Online users: 123456")
    for _, width in ipairs({ 280, 390, 820 }) do
        footer.Parent.Size = environment.UDim2.fromOffset(width, 520)
        footer:GetPropertyChangedSignal("AbsoluteSize"):Fire()
        assert(credit.AbsolutePosition.X + credit.AbsoluteSize.X <= status.AbsolutePosition.X - 1)
        assert(status.AbsolutePosition.X + status.AbsoluteSize.X <= executor.AbsolutePosition.X - 1)
        assert(status.AbsoluteSize.Y == credit.AbsoluteSize.Y and status.Position.Y.Offset == 1)
        assert(credit.AbsoluteSize.Y == executor.AbsoluteSize.Y)
    end
    window:SetFooterStatus(nil)
    assert(not status.Visible)
    window:SetFooterExecutorVisible(false)
    assert(not executor.Visible and credit.Size.X.Offset == -36)
    window:SetFooterExecutorVisible(true)
    window:SetFooterStatus(nextUI:Message("ui.example.online", "Users: {count}", { count = 42 }))
    nextUI:SetLocalizer(function(key, fallback, values)
        if key == "executor" then
            return "Ejecutor"
        elseif key == "example.online" then
            return "Usuarios: " .. tostring(values.count)
        end
        return fallback
    end)
    nextUI:RefreshLocalization()
    assert(executor.Text == "Ejecutor: Example · 1")
    assert(status.Text == "Usuarios: 42")
    window:SetSubTitle("Updated credit")
    assert(credit.Text == "Updated credit")
    assert(nextUI:Destroy())
end
print("Footer passed: shared vertical center, right-aligned executor, narrow widths, visibility, locale and shutdown.")
