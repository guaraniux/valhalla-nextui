-- Propósito: Verifica marca responsive, fondo por tema e invariancia de la animación de introducción.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local createEnvironment = require("./support/GuiEnvironment")
local function find(node, name)
    if node.Name == name then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local result = find(child, name)
        if result then
            return result
        end
    end
end
local function findText(node, text)
    if node.Text == text then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local result = findText(child, text)
        if result then
            return result
        end
    end
end
local options = {
    Title = "Valhalla",
    Version = "0.4.0",
    Glass = false,
    Logo = "rbxasset://local-logo.png",
    SubTitle = "Example credit",
    FooterAlignment = "Right",
    FooterPadding = 14,
    Intro = {
        Title = "Valhalla",
        SubTitle = "Forjado por Guaraniux",
        Icon = "rbxasset://local-logo.png",
        Tint = "$Accent",
    },
    Background = { Image = "rbxasset://local-background.png", Opacity = 0.22 },
}
local function captureIntro(path)
    local environment, services = createEnvironment(1280, 720, false)
    local tasks, trace = {}, {}
    environment.warn = function() end
    environment.task.spawn = function(callback)
        table.insert(tasks, callback)
    end
    local originalNew = environment.Instance.new
    environment.Instance.new = function(class)
        local node = originalNew(class)
        if class == "ImageLabel" then
            node.IsLoaded = true
        end
        return node
    end
    local nextUI = luau.load(fs.readFile(path), { environment = environment, injectGlobals = true })()
    local tweenService = services.TweenService
    local originalCreate = tweenService.Create
    tweenService.Create = function(self, node, info, properties)
        local parent = node
        while parent and parent.Name ~= "Intro" do
            parent = parent.Parent
        end
        if parent then
            local names = {}
            for name in pairs(properties) do
                table.insert(names, name)
            end
            table.sort(names)
            table.insert(trace, {
                class = node.ClassName,
                duration = info[1],
                style = tostring(info[2]),
                direction = tostring(info[3]),
                properties = names,
            })
        end
        return originalCreate(self, node, info, properties)
    end
    local window = nextUI:CreateWindow(options)
    tasks[#tasks]()
    assert(not find(window.Gui, "Intro"))
    assert(#trace > 0 and nextUI:Destroy())
    return trace
end
if process.args[1] then
    fs.writeFile(
        process.args[2],
        serde.encode("json", { referenceRelease = "v1.3.5-valhalla.6", trace = captureIntro(process.args[1]) })
    )
    print("Recorded previous intro animation trace.")
    return
end
for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment = createEnvironment(table.unpack(resolution))
    local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    nextUI.TitleCase = false
    nextUI.ThemeSweep = false
    local window = nextUI:CreateWindow(options)
    local version, logo = find(window.Gui, "BrandVersion"), find(window.Gui, "BrandLogo")
    local credit = findText(window.Gui, options.SubTitle)
    assert(credit and credit.TextXAlignment == environment.Enum.TextXAlignment.Right)
    assert(credit.Position.X.Offset == 14 and credit.Size.X.Offset == -28)
    window:SetSubTitle("Updated credit")
    assert(credit.Text == "Updated credit" and credit.TextXAlignment == environment.Enum.TextXAlignment.Right)
    assert(version and version.Text == "v0.4.0" and logo.Image == options.Logo)
    window:SetSidebar(false)
    assert(version.Visible and not logo.Visible)
    window:SetSidebar(true)
    assert(not version.Visible and logo.Visible)
    window:SetSidebar(false)
    assert(version.Visible and not logo.Visible)
    local tab = window:AddTab("Home")
    tab:AddSection({ Title = "General" }):AddToggle({ Title = "Control" })
    assert(tab._sections == nil)
    tab._page.CanvasPosition = environment.Vector2.new(0, 50)
    assert(version.Text == "v0.4.0")
    local background = window.BackgroundImage
    assert(
        background
            and background.Image == options.Background.Image
            and background.ScaleType == environment.Enum.ScaleType.Crop
    )
    for _, name in ipairs(nextUI.ThemeOrder) do
        assert(nextUI:SetTheme(name, true))
        assert(background.ImageColor3 == nextUI.Theme.Accent)
        assert(math.abs(background.ImageTransparency - 0.78) < 0.001)
    end
    assert(nextUI:Destroy())
end
local expected = serde.decode("json", fs.readFile("tests/fixtures/intro-animation.json"))
local actual = captureIntro("dist/nextui.lua")
assert(#actual == #expected.trace)
for index, entry in ipairs(actual) do
    local reference = expected.trace[index]
    assert(
        entry.class == reference.class
            and entry.duration == reference.duration
            and entry.style == reference.style
            and entry.direction == reference.direction
    )
    assert(table.concat(entry.properties, ",") == table.concat(reference.properties, ","))
end
print(
    "Branding passed: expanded/collapsed version, local logo, 12 themes, PC/mobile and original intro tween sequence."
)
