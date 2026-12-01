-- Propósito: Verifica que la UI no lea identidad del jugador y acepte datos explícitos de la aplicación.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")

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

for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    local environment, services = createEnvironment(table.unpack(resolution))
    local originalPlayer = services.Players.LocalPlayer
    services.Players.LocalPlayer = setmetatable({}, {
        __index = function(_, name)
            assert(name ~= "UserId" and name ~= "DisplayName" and name ~= "Name", "Unexpected player identity read")
            return originalPlayer[name]
        end,
    })
    local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
    nextUI.TitleCase = false
    nextUI.ThemeSweep = false
    local window = nextUI:CreateWindow({ Title = "Example", Profile = true, Glass = false, Logo = false })
    window:AddTab("Home")
    window:SetSidebar(true)
    window:SetSidebar(false)
    assert(not findText(window.Gui, "Player") and not findText(window.Gui, "@player"))
    local watermark = nextUI:CreateWatermark({ Items = { "Player", "FPS", "Ping", "Executor" } })
    assert(watermark.AddPlayer == nil)
    local implicit = nextUI:AddWindow({ Title = "Unresolved values", Content = "{user} | {username}" })
    assert(findText(implicit.Gui, "{user} | {username}"))
    local explicit = nextUI:AddWindow({
        Title = "Application values",
        Content = "{user} | {username}",
        Variables = { user = "Example person", username = "example" },
    })
    assert(findText(explicit.Gui, "Example person | example"))
    explicit:SetVariable("user", "Updated person")
    assert(findText(explicit.Gui, "Updated person | example"))
    assert(nextUI:Destroy())
end

print("User data passed: no automatic identity reads, no sidebar card, explicit variables and PC/mobile construction.")
