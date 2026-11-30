-- Propósito: Verifica contratos públicos, serialización y cierre sin requerir un cliente Roblox.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local environment = {}
local services = {}
local env = setmetatable({
    game = { GetService = function(_, name)
        services[name] = services[name] or {}
        return services[name]
    end },
    getgenv = function() return environment end,
    _G = environment,
    task = task,
    TweenInfo = { new = function(...) return { ... } end },
    warn = print,
}, { __index = roblox })
for key, value in pairs(roblox) do env[key] = value end

local library = luau.load(fs.readFile("dist/nextui.lua"), { environment = env, injectGlobals = true })()
assert(library.ApiVersion == 2)
assert(library.Version == "1.3.5-valhalla.2")
assert(library._localizer == nil)
library:SetLocalizer(function(key) return "ES:" .. key end)
assert(library:Localize("themeTitle", "Theme") == "ES:themeTitle")

local changes = 0
local unsubscribe = library:On("AppearanceChanged", function() changes = changes + 1 end)
assert(library:SetTheme("Dark", true))
library:SetGlass(false)
library:SetGlassBlur(false)
assert(changes == 3)
unsubscribe()
library:SetGlass(true)
assert(changes == 3)
library:BindAppearanceFlags()
library:SetGlass(false)
assert(library.Flags["nextui.glass"] == false)
library:SetGlass(true)

local selectedKey = roblox.Enum.KeyCode.G
local selectedColor = roblox.Color3.fromRGB(96, 205, 255)
library:RegisterValue("app.key", function() return selectedKey end, function(value) selectedKey = value end)
library:RegisterValue("app.color", function() return selectedColor end, function(value) selectedColor = value end)
local snapshot = library:ExportConfig()
assert(snapshot["app.key"].e == "KeyCode" and snapshot["app.key"].n == "G")
assert(snapshot["nextui.glass"] == true and snapshot["nextui.glassBlur"] == false)
selectedKey = roblox.Enum.KeyCode.H
assert(library:ApplyConfig(snapshot))
assert(selectedKey == roblox.Enum.KeyCode.G)
assert(typeof(selectedColor) == "Color3")
assert(library:ApplyConfig({ ["app.key"] = { __t = "Enum", e = "Enum.KeyCode", n = "J" } }))
assert(selectedKey == roblox.Enum.KeyCode.J)
local valid, failures = library:ApplyConfig({ ["app.key"] = { __t = "Enum", e = "KeyCode", n = "InvalidKey" } })
assert(not valid and #failures == 1)
assert(not library:ApplyConfig("invalid"))

library:SetMenuKey(roblox.Enum.KeyCode.G, false)
assert(#library.ToggleKeys == 1 and library.ToggleKeys[1] == roblox.Enum.KeyCode.G)
library:SetMenuKey(roblox.Enum.KeyCode.G)
assert(#library.ToggleKeys == 2 and library.ToggleKeys[1] == roblox.Enum.KeyCode.Insert)
library:SetNotificationsEnabled(false)
assert(library:Info("hidden", "hidden") == nil)
assert(library:Notify({ Title = "hidden" }) == nil)

local destroyed = 0
library:OnDestroy(function()
    destroyed = destroyed + 1
    library:Destroy()
end)
library:Destroy()
library:Destroy()
assert(destroyed == 1 and library._destroyed)
assert(environment.NextUI == nil)
print("Contract passed: initialization, appearance, localization, config, enums, menu key, notifications, reentrant shutdown.")
