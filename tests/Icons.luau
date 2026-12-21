-- Propósito: Verifica el catálogo Tabler mínimo, sus bytes, carga diferida, caché y notificaciones.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local createEnvironment = require("./support/GuiEnvironment")
local source = fs.readFile("dist/nextui.lua")
local manifest = serde.decode("json", fs.readFile("assets/icons/tabler/manifest.json"))
assert(#manifest.icons == 50)
local environment, services = createEnvironment(1280, 720, false)
local nextUI = luau.load(source, { environment = environment, injectGlobals = true })()
assert(next(services.IconFiles) == nil and #nextUI.IconNames == 50)
for _, name in ipairs({ "magnet", "gauge", "chart-line", "crosshair" }) do
    assert(nextUI:GetIcon(name) == nil, "The selected catalog retires replaced icons")
end
nextUI:ConfigureStorage({ IconsFolder = "Valhalla/assets/icons" })
for _, icon in ipairs(manifest.icons) do
    local uri = assert(nextUI:GetIcon(icon.name), icon.name)
    local path = uri:gsub("^rbxasset://", "")
    local escapedName = icon.name:gsub("(%W)", "%%%1")
    assert(path:match("^Valhalla/assets/icons/" .. escapedName .. "%-[%da-f]+%.png$"))
    assert(services.IconFiles[path] == fs.readFile("assets/icons/tabler/png/" .. icon.name .. ".png"))
    assert(nextUI.Icons[icon.name] == uri)
end
assert(nextUI:GetIcon("id-badge-2") and nextUI:GetIcon("lucide-home") == nil)
assert(
    nextUI:GetIcon("https://assetdelivery.roblox.com/v1/asset/?id=191788694") == "rbxassetid://191788694",
    "Roblox icon URLs use the native asset URI"
)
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
local notification = nextUI:Info("Example", "Content")
assert(notification)
local glyph = assert(find(services.CoreGui, "Glyph"))
assert(glyph.Image == nextUI:GetIcon("info-circle"))
notification.Update({ Type = "Success" })
glyph = assert(find(services.CoreGui, "Glyph"))
assert(glyph.Image == nextUI:GetIcon("circle-check"))
local home = nextUI:GetIcon("home")
services.IconFiles[home:gsub("^rbxasset://", "")] = "damaged"
assert(nextUI:Destroy())
nextUI = luau.load(source, { environment = environment, injectGlobals = true })()
nextUI:ConfigureStorage({ IconsFolder = "Valhalla/assets/icons" })
assert(nextUI:GetIcon("home") == home)
assert(services.IconFiles[home:gsub("^rbxasset://", "")] == fs.readFile("assets/icons/tabler/png/home.png"))
assert(nextUI:Destroy())
local unsupported = createEnvironment(1280, 720, false)
unsupported._G.getcustomasset, unsupported.getcustomasset = nil, nil
local warnings = 0
unsupported.warn = function()
    warnings = warnings + 1
end
nextUI = luau.load(source, { environment = unsupported, injectGlobals = true })()
assert(nextUI:GetIcon("home") == nil and nextUI:GetIcon("user") == nil and warnings == 1)
assert(nextUI:Destroy())
print("Icons passed: 50 verified Tabler PNGs, lazy storage, cache repair, notification kinds and missing APIs.")
