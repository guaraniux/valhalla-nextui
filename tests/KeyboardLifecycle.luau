-- Propósito: Comprueba foco oculto, captura cancelable, reanudación de perfil y recursos acotados.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local create = require("./support/GuiEnvironment")
local environment, services = create(1280, 720, false)
local source = fs.readFile("dist/nextui.lua")
local function load()
    return luau.load(source, { environment = environment, injectGlobals = true })()
end
local ui = load()
ui.TitleCase = false
local window = ui:CreateWindow({ Title = "Test", Glass = false, ToggleKeys = { environment.Enum.KeyCode.G } })
local section = window:AddTab("Test"):AddSection({ Title = "Test", Side = "Full" })
local key = section:AddKeybind({
    Title = "Menu",
    Flag = "menu",
    Default = environment.Enum.KeyCode.G,
    Required = true,
    MenuKey = true,
    KeepInsert = false,
})
window._intro = nil
window:Toggle(true)
local focused
services.UserInputService.GetFocusedTextBox = function()
    return focused
end
local box = environment.Instance.new("TextBox")
box.Parent, box.Visible = window._main, true
box.FocusLost:Connect(function()
    focused = nil
end)
local function press()
    services.UserInputService.InputBegan:Fire(
        { KeyCode = ui.ToggleKeys[1], UserInputType = environment.Enum.UserInputType.Keyboard },
        false
    )
end
focused = box
press()
assert(window.Visible, "Typing in visible input must not toggle the window")
window:Toggle(false)
assert(focused == nil, "Hiding the window releases its input focus")
window._main.Visible = false
focused = box
press()
assert(window.Visible and focused == nil, "Stale focus in hidden UI cannot block the menu key")
local orphan = environment.Instance.new("TextBox")
orphan.FocusLost:Connect(function()
    focused = nil
end)
focused = orphan
press()
assert(not window.Visible and focused == nil, "Native orphaned TextBox focus cannot trap the menu key")
press()
local row
for _, entry in ipairs(ui._index) do
    if entry.title == "Menu" then
        row = entry.frame
    end
end
local button
for _, child in ipairs(row:GetChildren()) do
    if child:IsA("TextButton") and child.Size.X.Offset == 100 then
        button = child
    end
end
button.MouseButton1Click:Fire()
assert(ui._listening)
services.UserInputService.WindowFocusReleased:Fire()
assert(not ui._listening and ui._cancelKeyCapture == nil)
press()
assert(not window.Visible)
press()
button.MouseButton1Click:Fire()
row.Visible = false
press()
assert(not window.Visible and not ui._listening, "Hidden key capture must not trap menu input")
row.Visible = true
window:Toggle(true)
for _ = 1, 500 do
    press()
    press()
end
assert(window.Visible)
ui:_Prune()
local before = #ui._conns
for index = 1, 150 do
    section:AddNumberInput({ Title = "Temporary" .. index })
    local entry = ui._index[#ui._index]
    entry.frame:Destroy()
end
ui:_Prune()
assert(
    #ui._conns == before,
    "Destroyed controls must not accumulate global input connections: " .. before .. " -> " .. #ui._conns
)
key:Set(environment.Enum.KeyCode.H)
local profile = ui:ExportConfig()
assert(ui:Destroy())
ui = load()
window = ui:CreateWindow({ Title = "Reload", Glass = false, ToggleKeys = { environment.Enum.KeyCode.G } })
section = window:AddTab("Test"):AddSection({ Title = "Test" })
section:AddKeybind({
    Title = "Menu",
    Flag = "menu",
    Default = environment.Enum.KeyCode.G,
    Required = true,
    MenuKey = true,
    KeepInsert = false,
})
assert(ui:ApplyConfig(profile))
window._intro = nil
window:Toggle(true)
press()
assert(not window.Visible and ui.ToggleKeys[1] == environment.Enum.KeyCode.H)
assert(ui:Destroy())
print("Keyboard lifecycle: hidden focus, cancelled capture, 1000 toggles, bounded controls and restored custom key OK")
