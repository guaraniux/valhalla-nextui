-- Propósito: Verifica catálogos y traducción reactiva sobre la interfaz real simulada.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local environment = createEnvironment(1280, 720, false)
local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
local provider = {
    language = "es",
    listeners = {},
    catalogs = {
        app = {
            es = {
                tab = "Inicio",
                section = "General",
                title = "Mostrar estado",
                description = "Descripción propia",
                footer = "Por {author}",
            },
            en = {
                tab = "Home",
                section = "General settings",
                title = "Show status",
                description = "Custom description",
                footer = "By {author}",
            },
        },
    },
}
local function lookup(catalog, key)
    local value = catalog
    for part in key:gmatch("[^%.]+") do
        value = type(value) == "table" and value[part] or nil
    end
    return value
end
function provider:registerNamespace(namespace, catalogs)
    assert(not self.catalogs[namespace])
    self.catalogs[namespace] = catalogs
    return function()
        self.catalogs[namespace] = nil
    end
end
function provider:getLanguage()
    return self.language
end
function provider:subscribe(callback)
    self.listeners[callback] = true
    return function()
        self.listeners[callback] = nil
    end
end
function provider:translate(key, values, fallback)
    local namespace, path = key:match("^([^.]+)%.(.+)$")
    local catalogs = self.catalogs[namespace]
    local text = catalogs and (lookup(catalogs[self.language], path) or lookup(catalogs.es, path)) or fallback or key
    return (
        text:gsub("{([%w_]+)}", function(name)
            return values and tostring(values[name]) or "{" .. name .. "}"
        end)
    )
end
local function language(code)
    provider.language = code
    for callback in pairs(table.clone(provider.listeners)) do
        callback(code)
    end
end
local function find(node, text)
    if node.Text == text or node.PlaceholderText == text then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local result = find(child, text)
        if result then
            return result
        end
    end
end
nextUI:SetLocalization(provider)
nextUI:SetLocalization(provider)
assert(provider.catalogs.ui)
local rolledBack = false
local invalidProvider = {
    registerNamespace = function()
        return function()
            rolledBack = true
        end
    end,
    subscribe = function()
        error("subscription failed")
    end,
    translate = provider.translate,
    getLanguage = provider.getLanguage,
}
assert(not pcall(function()
    nextUI:SetLocalization(invalidProvider)
end) and rolledBack)
assert(nextUI:Translate("app.tab") == "Inicio")
local refreshCalls = 0
local disconnectRecursive = nextUI:On("LocalizationChanged", function()
    refreshCalls = refreshCalls + 1
    assert(not nextUI:RefreshLocalization())
end)
nextUI:RefreshLocalization()
assert(refreshCalls == 1)
disconnectRecursive()
local function flatten(catalog, prefix, result)
    for key, value in pairs(catalog) do
        if type(value) == "table" then
            flatten(value, prefix .. key .. ".", result)
        else
            result[prefix .. key] = value
        end
    end
end
local spanish, english = {}, {}
flatten(provider.catalogs.ui.es, "", spanish)
flatten(provider.catalogs.ui.en, "", english)
for key, text in pairs(spanish) do
    assert(type(english[key]) == "string" and text:match("%S"), key)
    local parameters = {}
    for name in text:gmatch("{([%w_]+)}") do
        parameters[name] = true
    end
    for name in english[key]:gmatch("{([%w_]+)}") do
        assert(parameters[name], key)
        parameters[name] = nil
    end
    assert(next(parameters) == nil, key)
    assert(not text:find("Valhalla", 1, true), key)
end
for key in pairs(english) do
    assert(spanish[key], key)
end
local function checkSource(directory)
    for _, name in ipairs(fs.readDir(directory)) do
        local path = directory .. "/" .. name
        if fs.isDir(path) then
            checkSource(path)
        elseif name:match("%.lua$") then
            local source = fs.readFile(path)
            for key in source:gmatch('"ui%.([%w%.]+)"') do
                if key:sub(-1) ~= "." then
                    assert(spanish[key] and english[key], path .. ": " .. key)
                end
            end
            for key in source:gmatch('Localize%("([%w%.]+)"%s*,') do
                if key:sub(-1) ~= "." then
                    assert(spanish[key] and english[key], path .. ": " .. key)
                end
            end
        end
    end
end
checkSource("source")
nextUI.TitleCase = false
local window = nextUI:CreateWindow({
    Title = "Example",
    Glass = false,
    SubTitleKey = "app.footer",
    SubTitleValues = { author = "Author" },
})
local tab = window:AddTab({ TitleKey = "app.tab", Icon = "home" })
local section = tab:AddSection({ TitleKey = "app.section", Collapsible = true })
local callbacks = 0
local toggle = section:AddToggle({
    TitleKey = "app.title",
    DescriptionKey = "app.description",
    Default = true,
    Flag = "example.enabled",
    Callback = function()
        callbacks = callbacks + 1
    end,
})
section:AddTextbox({ Title = "Input", PlaceholderKey = "ui.searchPlaceholder" })
section:AddConfigManager()
local entry
for _, candidate in ipairs(nextUI._index) do
    if candidate.title == "Mostrar estado" then
        entry = candidate
    end
end
assert(entry and entry.desc == "Descripción propia")
assert(find(window.Gui, "Por Author") and find(window.Gui, "Guardar configuración"))
window:OpenStyleSettings()
assert(find(window.Gui, "Desenfoque del vidrio"))
language("en")
assert(find(window.Gui, "Glass blur") and find(window.Gui, "Save config"))
assert(find(window.Gui, "By Author") and tab._name == "Home")
assert(entry.title == "Show status" and entry.desc == "Custom description")
assert(section._ctx.section == "General settings" and toggle:Get() and callbacks == 0)
local tooltip = false
for _, tip in ipairs(nextUI._tips) do
    if tip.text == "Custom description" then
        tooltip = true
    end
end
assert(tooltip)
window:Dialog({ TitleKey = "app.title", ContentKey = "app.description", Buttons = { { TitleKey = "ui.cancelButton" } } })
assert(find(window.Gui, "Cancel"))
language("es")
assert(find(window.Gui, "Cancelar") and find(window.Gui, "Descripción propia"))
assert(nextUI:ExportConfig()["example.enabled"] == true)
assert(nextUI:ExportConfig()["section:app.tab:app.section"] == false)
local disposed = 0
-- Nota: Los favoritos guardados con etiquetas se migran a una identidad estable.
nextUI.Favorites[entry.legacyFavoriteKey] = true
window:OpenFavorites()
window:OpenFavorites()
local stableFavorite = "id|app.tab|app.section|example.enabled"
assert(nextUI.Favorites[stableFavorite] and not nextUI.Favorites[entry.legacyFavoriteKey])
language("es")
assert(nextUI.Favorites[stableFavorite])
assert(find(window.Gui, "Favoritos"))
local orphan = environment.Instance.new("Frame")
local orphanCalls = 0
nextUI:BindLocalization(orphan, function()
    orphanCalls = orphanCalls + 1
end)
local node = environment.Instance.new("Frame")
nextUI:BindLocalization(node, function()
    disposed = disposed + 1
end)
node:Destroy()
language("en")
assert(disposed == 1)
assert(nextUI:Destroy())
assert(next(provider.listeners) == nil and provider.catalogs.ui == nil)
assert(orphanCalls == 2)
language("es")
print(
    "Localization passed: catalog coverage, parameters, native controls, open styles/dialogs, search, tooltips, values and cleanup."
)
