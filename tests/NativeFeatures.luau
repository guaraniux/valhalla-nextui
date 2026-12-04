-- Propósito: Comprueba identidad del ejecutor y dependencias de visibilidad con la UI real simulada.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local environment = createEnvironment(1280, 720, false)
local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
local executorEnvironment = environment._G
executorEnvironment.identifyexecutor = function()
    return " <Example> ", " 1.2 "
end
local info = nextUI:GetExecutorInfo(true)
assert(info.name == "Example" and info.version == "1.2")
info.name = "changed"
assert(nextUI:GetExecutorInfo().name == "Example")
executorEnvironment.identifyexecutor = function()
    error("unsupported")
end
executorEnvironment.getexecutorname = function()
    return { Name = "Fallback", Version = 7 }
end
info = nextUI:GetExecutorInfo(true)
assert(info.name == "Fallback" and info.version == "7")
executorEnvironment.getexecutorname = function()
    return "Name only"
end
executorEnvironment.getexecutorversion = function()
    return "v3"
end
assert(nextUI:GetExecutorInfo(true).version == "v3")
executorEnvironment.getexecutorname = function()
    return string.rep("á", 33)
end
assert(utf8.len(nextUI:GetExecutorInfo(true).name) == 32)
executorEnvironment.identifyexecutor, executorEnvironment.getexecutorname = nil, nil
assert(nextUI:GetExecutorInfo(true).name == nil)
local texts = { executor = "Ejecutor", executorUnknown = "No detectado" }
nextUI:SetLocalizer(function(key, fallback)
    return texts[key] or fallback
end)
local watermark = nextUI:CreateWatermark({ Title = false, Icon = false, Items = { "Executor" } })
local function hasText(node, text)
    if node.Text == text then
        return true
    end
    for _, child in ipairs(node:GetChildren()) do
        if hasText(child, text) then
            return true
        end
    end
    return false
end
assert(hasText(watermark.Gui, "Ejecutor") and hasText(watermark.Gui, "No detectado"))
texts.executor = "Executor"
texts.executorUnknown = "Not detected"
nextUI:RefreshLocalization()
assert(hasText(watermark.Gui, "Executor"))
assert(hasText(watermark.Gui, "Not detected"))
watermark:Destroy()
nextUI:RefreshLocalization()

nextUI.TitleCase = false
local window = nextUI:CreateWindow({ Title = "Dependencies", Glass = false })
local section = window:AddTab("Home"):AddSection({ Title = "Status" })
local parent = section:AddToggle({ Title = "Indicator", Default = false, Flag = "example.enabled" })
local child =
    section:AddToggle({ Title = "FPS", Default = true, Flag = "example.fps", VisibleWhen = "example.enabled" })
section:AddSlider({ Title = "Range", Default = 10, Min = 0, Max = 20, VisibleWhen = "example.enabled" })
section:AddButtonGroup({
    Title = "Alternative",
    Values = { "A", "B" },
    VisibleWhen = { Flag = "example.enabled", Equals = false },
})
local function entry(title)
    for _, item in ipairs(nextUI._index) do
        if item.title == title then
            return item
        end
    end
    error("Search entry missing: " .. title)
end
assert(not entry("FPS").frame.Visible and entry("FPS").visible == false)
assert(not entry("Range").frame.Visible and entry("Alternative").frame.Visible)
parent:Set(true, true)
assert(entry("FPS").frame.Visible and entry("Range").frame.Visible and not entry("Alternative").frame.Visible)
assert(child:Get())
child:SetVisible(false)
parent:Set(false)
parent:Set(true)
assert(not entry("FPS").frame.Visible)
child:SetVisible(true)
assert(entry("FPS").frame.Visible)
assert(nextUI:ApplyConfig({ ["example.enabled"] = false, ["example.fps"] = false }))
assert(not entry("FPS").frame.Visible and not child:Get())
assert(nextUI:ApplyConfig({ ["example.enabled"] = true }))
assert(entry("FPS").frame.Visible and not child:Get())
assert(nextUI:ExportConfig()["example.fps"] == false)
local target = entry("FPS")
target.frame:Destroy()
parent:Set(false)
assert(target.visible == true)
local row = section:AddToggleRow({
    VisibleWhen = "example.enabled",
    Items = {
        { Title = "Matar a todos", Icon = "slice", Flag = "example.first", Default = true, Style = "Switch" },
        { Title = "Disparar al asesino", Icon = "shield", Flag = "example.second", Style = "Switch" },
    },
})
assert(not row.Gui.Visible and not entry("Matar a todos").visible and not entry("Disparar al asesino").visible)
parent:Set(true)
assert(row.Gui.Visible and row.Controls[1]:Get() and not row.Controls[2]:Get())
local first, second = row.Controls[1].Gui, row.Controls[2].Gui
assert(first.Parent.AbsolutePosition.X + first.Parent.AbsoluteSize.X < second.Parent.AbsolutePosition.X)
assert(first.Parent.AbsolutePosition.Y == second.Parent.AbsolutePosition.Y)
row:SetVisible(false)
assert(not row.Gui.Visible and not entry("Matar a todos").visible)
parent:Set(false)
parent:Set(true)
assert(not row.Gui.Visible)
row:SetVisible(true)
assert(row.Gui.Visible and entry("Matar a todos").visible)
assert(nextUI:ApplyConfig({ ["example.enabled"] = false, ["example.second"] = true }))
assert(not row.Gui.Visible and row.Controls[2]:Get())
assert(nextUI:ExportConfig()["example.first"] and nextUI:ExportConfig()["example.second"])
row.Gui:Destroy()
parent:Set(true)
assert(nextUI:Destroy())
print(
    "Native features passed: executor APIs, fallback, UTF-8, locale, declarative visibility, silent setters, profile load and cleanup."
)
