-- Propósito: Verifica estados, traducciones, entrada y espacio disponible del buscador real simulado.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
local createProvider = require("./support/LocalizationProvider")
local failures = {}
local function check(condition, message)
    if not condition then
        table.insert(failures, message)
    end
end
local function find(node, predicate)
    if predicate(node) then
        return node
    end
    for _, child in ipairs(node:GetChildren()) do
        local found = find(child, predicate)
        if found then
            return found
        end
    end
end
for _, resolution in ipairs({ { 1280, 720, false }, { 390, 844, true } }) do
    for _, variant in ipairs({ {}, { ThemePicker = false }, { Collapsible = false }, { SearchWidth = 500 } }) do
        local environment, services = createEnvironment(table.unpack(resolution))
        local nextUI = luau.load(fs.readFile("dist/nextui.lua"), { environment = environment, injectGlobals = true })()
        nextUI.TitleCase, nextUI.ThemeSweep = false, false
        local provider = createProvider()
        nextUI:SetLocalization(provider)
        local options = table.clone(variant)
        options.Title, options.Glass, options.Logo = "Example", false, false
        local window = nextUI:CreateWindow(options)
        window._intro = nil
        window:Toggle(true)
        window
            :AddTab({ TitleKey = "example.tab", Icon = "settings" })
            :AddSection({ TitleKey = "example.section" })
            :AddToggle({ TitleKey = "example.control", Default = true })
        local search = find(window.Gui, function(node)
            return node:IsA("TextBox")
        end)
        local box = search.Parent
        local title = find(window.Gui, function(node)
            return node.Name == "PageTitle"
        end)
        local header = title.Parent
        local results = find(window.Gui, function(node)
            return node.Name == "SearchResults"
        end)
        local function query(text)
            search.Text = text
            search:GetPropertyChangedSignal("Text"):Fire()
            local count = 0
            for _, child in ipairs(results:GetChildren()) do
                if child:IsA("TextButton") then
                    count += 1
                end
            end
            return count
        end
        local function fits()
            header:GetPropertyChangedSignal("AbsoluteSize"):Fire()
            check(box.AbsolutePosition.X >= header.AbsolutePosition.X, "Search must stay inside the header")
            check(title.AbsoluteSize.X >= 0, "Page title width must never be negative")
            check(search.AbsoluteSize.X >= 0, "Search input width must never be negative")
            check(
                title.AbsolutePosition.X + title.AbsoluteSize.X <= box.AbsolutePosition.X + 0.01,
                "Search must not overlap the title or sidebar toggle"
            )
        end
        check(search.PlaceholderText == "", "Collapsed search must start without a placeholder")
        provider:change("en")
        check(box.Size.X.Offset == 30 and search.PlaceholderText == "", "Localization must preserve collapsed search")
        window:FocusSearch()
        check(search.PlaceholderText == "Search...", "Focused search must show its translated placeholder")
        for _, collapsed in ipairs({ false, true, false }) do
            window:SetSidebar(collapsed)
            fits()
        end
        provider:change("es")
        check(query("línea") == 1 and query("LÍNEA") == 1, "Spanish accented uppercase queries must match")
        local row = find(results, function(node)
            return node:IsA("TextButton")
        end)
        check(row and find(row, function(node)
            return node:IsA("TextLabel") and node.Text:find("<b>línea</b>", 1, true)
        end) ~= nil, "Highlighting must preserve the original accented text")
        check(query("LÍNEA:") == 0, "Search must treat punctuation literally")
        query("")
        search:ReleaseFocus()
        provider:change("en")
        check(box.Size.X.Offset == 30 and search.PlaceholderText == "", "Empty search must collapse after focus loss")
        fits()
        box.InputBegan:Fire({ UserInputType = environment.Enum.UserInputType.Touch, Position = box.AbsolutePosition })
        check(search:IsFocused(), "Touch must open and focus collapsed search")
        search:ReleaseFocus()
        box.InputBegan:Fire({
            UserInputType = environment.Enum.UserInputType.MouseButton1,
            Position = box.AbsolutePosition,
        })
        check(search:IsFocused(), "Click must open and focus collapsed search")
        query("online")
        search:ReleaseFocus()
        check(box.Size.X.Offset > 30 and results.Visible, "A nonempty query must remain expanded")
        provider:change("es")
        check(query("LÍNEA") == 1, "An active query must use the current locale index")
        query("")
        services.UserInputService.InputBegan:Fire(
            { KeyCode = environment.Enum.KeyCode.Slash, UserInputType = environment.Enum.UserInputType.Keyboard },
            false
        )
        check(search:IsFocused(), "The keyboard shortcut must still focus search")
        assert(nextUI:Destroy())
        provider:change("en")
        check(next(provider.listeners) == nil, "Search subscriptions must disconnect at shutdown")
    end
end
assert(#failures == 0, table.concat(failures, "\n"))
print(
    "Search passed: collapsed localization, header fit, accented queries, highlighting, touch/click and keyboard input."
)
