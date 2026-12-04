-- Propósito: Verifica contratos públicos, serialización y cierre sin requerir un cliente Roblox.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local environment = {}
local services = {}
local env = setmetatable({
    game = {
        GetService = function(_, name)
            services[name] = services[name] or {}
            return services[name]
        end,
    },
    getgenv = function()
        return environment
    end,
    _G = environment,
    task = task,
    TweenInfo = {
        new = function(...)
            return { ... }
        end,
    },
    warn = print,
}, { __index = roblox })
for key, value in pairs(roblox) do
    env[key] = value
end

local library = luau.load(fs.readFile("dist/nextui.lua"), { environment = env, injectGlobals = true })()
assert(library.ApiVersion == 4)
assert(library.Version == "1.3.5-valhalla.26")
assert(library._localizer == nil)
library:SetLocalizer(function(key)
    return "ES:" .. key
end)
assert(library:Localize("themeTitle", "Theme") == "ES:themeTitle")

local changes = 0
local unsubscribe = library:On("AppearanceChanged", function()
    changes = changes + 1
end)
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
library:RegisterValue("app.key", function()
    return selectedKey
end, function(value)
    selectedKey = value
end)
library:RegisterValue("app.color", function()
    return selectedColor
end, function(value)
    selectedColor = value
end)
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
local optionalKey = nil
library:RegisterValue("app.optionalKey", function()
    return optionalKey
end, function(value)
    optionalKey = value
end)
local emptySnapshot = library:ExportConfig()
assert(emptySnapshot["app.optionalKey"].__t == "Nil")
optionalKey = roblox.Enum.KeyCode.J
assert(library:ApplyConfig(emptySnapshot))
assert(optionalKey == nil)
local low, high = 2, 8
library.Flags["app.range"] = { low, high }
library.Options["app.range"] = {
    Get = function()
        return low, high
    end,
    Set = function(_, value)
        low, high = value[1], value[2]
    end,
}
local rangeSnapshot = library:ExportConfig()
assert(rangeSnapshot["app.range"][1] == 2 and rangeSnapshot["app.range"][2] == 8)
low, high = 3, 4
assert(library:ApplyConfig(rangeSnapshot))
assert(low == 2 and high == 8)
assert(not library:ApplyConfig({ ["nextui.glass"] = "false" }))
assert(library:GetGlass())
local primitiveContext = { NextUI = library }
luau.load(fs.readFile("source/core/Callbacks.lua"), { environment = env, injectGlobals = true })()(primitiveContext)
library.Flags["app.failing"] = true
library.Options["app.failing"] = {
    Set = function()
        primitiveContext.safe(function()
            error("callback failure")
        end)
    end,
}
local applied, callbackFailures = library:ApplyConfig({ ["app.failing"] = false })
assert(not applied and #callbackFailures == 1)

local container = {}
local signal = {
    Connect = function()
        return { Disconnect = function() end }
    end,
}
local keybindContext = {
    UIS = { InputBegan = signal, InputEnded = signal },
    NextUI = library,
    TC = function(text)
        return text
    end,
    New = function()
        return { MouseButton1Click = signal }
    end,
    connect = function() end,
    safe = primitiveContext.safe,
    keyName = function(key)
        return key and key.Name or "None"
    end,
    Keycap = function()
        return { set = function() end }
    end,
    lockable = function(_, _, control)
        control.IsLocked = function()
            return false
        end
    end,
    self = container,
    hgt = function()
        return 40
    end,
    row = function()
        return { Destroying = signal }
    end,
    bindOption = function() end,
    head = function()
        return {}, function() end
    end,
    right = function(_, _, _, properties)
        return properties
    end,
    register = function(flag, control, value)
        library.Options[flag] = control
        library.Flags[flag] = value
    end,
}
luau.load(fs.readFile("source/controls/Keybind.lua"), { environment = env, injectGlobals = true })()(keybindContext)
local menuControl = container:AddKeybind({
    Default = roblox.Enum.KeyCode.G,
    Required = true,
    KeyboardOnly = true,
    MenuKey = true,
    KeepInsert = false,
    Flag = "app.menu",
})
assert(menuControl:Set(roblox.Enum.UserInputType.MouseButton2) == false)
assert(menuControl:Set("G") == false and menuControl:Get() == roblox.Enum.KeyCode.G)
assert(not library:ApplyConfig({ ["app.menu"] = { __t = "Enum", e = "UserInputType", n = "MouseButton2" } }))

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
local attempts, panelClosed = 0, false
library.Gui = {
    Destroy = function()
        attempts = attempts + 1
        if attempts == 1 then
            error("temporary GUI cleanup failure")
        end
    end,
}
library.PanelGui = {
    Destroy = function()
        panelClosed = true
    end,
}
local closed, closeFailures = library:Destroy()
assert(not closed and #closeFailures == 1 and panelClosed and not library._destroyed)
assert(library:Destroy())
assert(library:Destroy())
assert(destroyed == 1 and library._destroyed)
assert(environment.NextUI == nil)
print(
    "Contract passed: initialization, appearance, localization, config, enums, menu key, notifications, reentrant shutdown."
)
