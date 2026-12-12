-- Propósito: Conserva tema, vidrio, búsqueda y controles bajo el contenedor externo de un ejecutor.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local createEnvironment = require("./support/GuiEnvironment")
for _, mobile in ipairs({ false, true }) do
    local env, services = createEnvironment(mobile and 390 or 1280, mobile and 844 or 720, mobile)
    local container = env.Instance.new("Folder")
    container.Name = "ExecutorContainer"
    env.gethui = function()
        return container
    end
    local scheduled, now = {}, 0
    env.os = table.clone(os)
    env.os.clock = function()
        return now
    end
    local ui = luau.load(fs.readFile("dist/nextui.lua"), { environment = env, injectGlobals = true })()
    ui.ThemeSweep, ui.TitleCase = false, false
    local window = ui:CreateWindow({ Title = "External root", Theme = "Dark", Glass = false })
    local section = window:AddTab("Home"):AddSection({ Title = "Controls" })
    section:AddToggle({ Title = "Enabled", Default = true })
    section:AddButton({ Title = "Action" })
    section:AddKeybind({ Title = "Test binding", Default = env.Enum.KeyCode.G })
    assert(#ui._keybinds == 1)
    ui:CreateKeybindList({ Visible = true })
    assert(#ui._keybinds == 1, "External root must preserve keybind rows")
    local sample = env.Instance.new("Frame", ui.Gui)
    sample.BackgroundColor3 = ui.Theme.Accent
    table.insert(ui._binds, { sample, "BackgroundColor3", "Accent" })
    assert(not ui.Gui:IsDescendantOf(env.game))
    local before = { binds = #ui._binds, paints = #ui._paints, index = #ui._index, glass = #ui._glass }
    assert(before.binds > 0 and before.index > 0)
    ui:_Prune()
    assert(
        #ui._binds == before.binds and #ui._index == before.index,
        "External live GUI must retain theme and search registrations"
    )
    for _, name in ipairs(ui.ThemeOrder) do
        assert(ui:SetTheme(name, true))
        assert(#ui._binds == before.binds and #ui._paints == before.paints)
        assert(
            sample.BackgroundColor3 == ui.Theme.Accent,
            "A live accent binding must follow the original selected palette"
        )
        assert(window._main.BackgroundColor3 == ui.Theme.Window)
        ui:SetGlass(true)
        ui:SetGlass(false)
        assert(#ui._glass == before.glass)
    end
    env.task.delay = function(delay, callback)
        table.insert(scheduled, { at = now + delay, callback = callback })
    end
    local function flush()
        now += 2
        services.RunService.Heartbeat:Fire()
        local jobs = scheduled
        scheduled = {}
        for _, job in ipairs(jobs) do
            job.callback()
        end
    end
    ui.ThemeSweep = true
    for _, name in ipairs(ui.ThemeOrder) do
        ui:SetTheme(name)
        flush()
        assert(sample.BackgroundColor3 == ui.Theme.Accent, "Animated theme must repaint external bindings")
        assert(window._main.BackgroundColor3 == ui.Theme.Window)
        assert(next(ui._wipes) == nil, "Completed sweep must release gradients")
    end
    ui:SetTheme("Light")
    ui:SetTheme("Dark")
    flush()
    assert(sample.BackgroundColor3 == ui.Theme.Accent, "Stale animation must not override the last selection")
    window:Toggle(false)
    ui:SetTheme("Light")
    flush()
    assert(window._main.BackgroundColor3 == ui.Theme.Window, "Hidden windows retain current theme")
    local threads = {}
    env.task.spawn = function(fn)
        local thread = coroutine.create(fn)
        table.insert(threads, thread)
        assert(coroutine.resume(thread))
        return thread
    end
    env.task.wait = function()
        return coroutine.yield()
    end
    local panel = ui:AddWindow({ Title = "Live", Content = "Content", Visible = true })
    assert(
        #threads > 0 and coroutine.status(threads[#threads]) == "suspended",
        "External auxiliary window must retain its refresh loop"
    )
    assert(coroutine.resume(threads[#threads]))
    assert(coroutine.status(threads[#threads]) == "suspended")
    panel:Destroy()
    assert(coroutine.resume(threads[#threads]))
    assert(coroutine.status(threads[#threads]) == "dead", "Destroyed panel refresh loop must stop")
    env.task.spawn = function() end
    ui:_Prune()
    before.binds = #ui._binds
    local orphan = env.Instance.new("Frame")
    orphan.Parent = ui.Gui
    table.insert(ui._binds, { orphan, "BackgroundColor3", "Accent" })
    orphan:Destroy()
    ui:_Prune()
    assert(#ui._binds == before.binds, "Destroyed controls are still removed")
    assert(ui:Destroy())
    assert(#ui._binds == 0 and #ui._paints == 0)
end
print("ExecutorRoots: original palettes, glass, registrations and cleanup under external roots OK")
