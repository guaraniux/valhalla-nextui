-- Propósito: Construye ventanas auxiliares y sus valores dinámicos.
return function(context)
    local UIS = context.UIS
    local Players = context.Players
    local CoreGui = context.CoreGui
    local RunService = context.RunService
    local C = context.C
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local resolveIcon = context.resolveIcon
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local GlassLayer = context.GlassLayer
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local uiScaleOf = context.uiScaleOf
    local Scroller = context.Scroller
    local Elements = context.Elements

    local function panelParent()
        return (gethui and gethui())
            or (pcall(function()
                return CoreGui.Name
            end) and CoreGui)
            or Players.LocalPlayer:WaitForChild("PlayerGui")
    end

    local function panelGui()
        local g = NextUI.PanelGui
        if g and g.Parent then
            return g
        end
        g = New("ScreenGui", {
            Name = "NextUIWindows",
            ResetOnSpawn = false,
            DisplayOrder = 2147483646,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            IgnoreGuiInset = true,
        })
        pcall(function()
            g.OnTopOfCoreBlur = true
        end)
        if syn and syn.protect_gui then
            pcall(syn.protect_gui, g)
        end
        g.Parent = panelParent()
        NextUI.PanelGui = g
        return g
    end

    local function panelText(c)
        if type(c) == "table" then
            local parts = {}
            for i, v in ipairs(c) do
                parts[i] = tostring(v)
            end
            return table.concat(parts, "\n")
        end
        return tostring(c == nil and "" or c)
    end

    local liveFps = 60
    local function startLive()
        local c = NextUI._liveConn
        if c and c.Connected then
            return
        end
        local acc, frames = 0, 0
        c = RunService.Heartbeat:Connect(function(dt)
            acc = acc + dt
            frames = frames + 1
            if acc >= 0.5 then
                liveFps = math.floor(frames / acc + 0.5)
                acc, frames = 0, 0
            end
        end)
        NextUI._liveConn = c
        table.insert(NextUI._conns, c)
    end

    local function liveValue(n)
        if n == "fps" then
            return tostring(liveFps)
        end
        if n == "ping" then
            local ok, v = pcall(function()
                return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            if ok and v then
                return math.floor(v + 0.5) .. " ms"
            end
            return "n/a"
        end
        if n == "players" then
            return tostring(#Players:GetPlayers())
        end
        if n == "maxplayers" then
            return tostring(Players.MaxPlayers)
        end
        if n == "time" then
            return os.date("%H:%M:%S")
        end
        if n == "date" then
            return os.date("%d.%m.%Y")
        end
        if n == "placeid" then
            return tostring(game.PlaceId)
        end
        return nil
    end

    local function fillLive(str, vars)
        return (
            str:gsub("{([%w_]+)}", function(name)
                local v = vars[name]
                if v == nil then
                    v = vars[name:lower()]
                end
                if v ~= nil then
                    if type(v) == "function" then
                        local ok, r = pcall(v)
                        v = ok and r or "?"
                    end
                    return tostring(v)
                end
                return liveValue(name:lower())
            end)
        )
    end

    local MarkupColors = {
        red = C(255, 92, 92),
        green = C(96, 214, 140),
        blue = C(96, 165, 255),
        yellow = C(255, 214, 92),
        orange = C(255, 160, 76),
        purple = C(176, 120, 255),
        pink = C(255, 120, 170),
        cyan = C(60, 220, 200),
        white = C(255, 255, 255),
        gray = C(150, 150, 150),
        grey = C(150, 150, 150),
    }

    local function markupColor(t)
        if t == "accent" then
            return T.Accent
        end
        if t == "sub" then
            return T.Sub
        end
        if t == "text" then
            return T.Text
        end
        if MarkupColors[t] then
            return MarkupColors[t]
        end
        local hx = t:match("^#(%x%x%x%x%x%x)$")
        if hx then
            local ok, col = pcall(Color3.fromHex, hx)
            if ok then
                return col
            end
        end
        return nil
    end

    local function colorHex(c)
        return string.format(
            "#%02X%02X%02X",
            math.floor(c.R * 255 + 0.5),
            math.floor(c.G * 255 + 0.5),
            math.floor(c.B * 255 + 0.5)
        )
    end

    local function applyMarkup(str, pass)
        if not pass then
            str = str:gsub("&", "&amp;")
            str = str:gsub("<", "&lt;")
            str = str:gsub(">", "&gt;")
        end
        local open = {}
        str = str:gsub("%[(/?)([%w#]*)%]", function(slash, tag)
            local t = tag:lower()
            if slash == "/" then
                local top = table.remove(open)
                if not top then
                    return ""
                end
                return "</" .. top .. ">"
            end
            local col = markupColor(t)
            if col then
                table.insert(open, "font")
                return '<font color="' .. colorHex(col) .. '">'
            end
            if t == "b" then
                table.insert(open, "b")
                return "<b>"
            end
            if t == "i" then
                table.insert(open, "i")
                return "<i>"
            end
            return nil
        end)
        for i = #open, 1, -1 do
            str = str .. "</" .. open[i] .. ">"
        end
        return str
    end

    function NextUI:AddWindow(o)
        if type(o) ~= "table" then
            o = { Title = o }
        end
        local gui = o.Overlay == true and self.Gui or panelGui()
        assert(gui and gui.Parent, "Overlay windows require a main window")
        self._panels = self._panels or {}
        self._panelZ = math.max(self._panelZ or 0, o.Overlay == true and 20 or 0) + 1
        startLive()

        local sz = typeof(o.Size) == "Vector2" and o.Size or nil
        local headerH = 40
        local w = math.max(tonumber(o.Width) or (sz and sz.X) or 300, 140)
        local h = math.max(tonumber(o.Height) or (sz and sz.Y) or 180, 90)
        local resizable = o.Resizable ~= false
        local autoHeight = o.AutoHeight == true and not resizable

        local minV = typeof(o.MinSize) == "Vector2" and o.MinSize or nil
        local maxV = typeof(o.MaxSize) == "Vector2" and o.MaxSize or nil
        local minW = math.max(tonumber(o.MinWidth) or (minV and minV.X) or w, 140)
        local minH = math.max(tonumber(o.MinHeight) or (minV and minV.Y) or h, 90)
        local maxW = math.max(tonumber(o.MaxWidth) or (maxV and maxV.X) or math.max(w * 2.2, 560), minW)
        local maxH = math.max(tonumber(o.MaxHeight) or (maxV and maxV.Y) or math.max(h * 2.6, 460), minH)
        w, h = math.max(w, minW), math.max(h, minH)
        if not resizable then
            minW, minH, maxW, maxH = 140, 90, math.huge, math.huge
        end

        local pos = o.Position
        if typeof(pos) == "Vector2" then
            pos = UDim2.fromOffset(pos.X, pos.Y)
        end
        if typeof(pos) ~= "UDim2" then
            local n = #self._panels % 6
            pos = UDim2.new(0.5, -w / 2 + n * 26, 0.5, -h / 2 + n * 26)
        end

        local main = New("Frame", {
            Name = "Window",
            Size = UDim2.fromOffset(w, h),
            Position = pos,
            BackgroundColor3 = "$Window",
            ZIndex = self._panelZ,
            Visible = false,
            Parent = gui,
        }, { Corner(8), Stroke("Border", 0.1) })
        local scale = New("UIScale", { Scale = 0.94, Parent = main })

        local header = New("Frame", {
            Name = "Header",
            Size = UDim2.new(1, 0, 0, headerH),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(header, "Side", {
            { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 8) },
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 8),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = header,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BorderSizePixel = 0,
            Parent = header,
        })

        local closable = o.Closable ~= false
        local titleX = 14
        if o.Icon then
            local ic = Icon(
                header,
                o.Icon,
                16,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
            )
            if ic.Visible then
                titleX = 38
            else
                ic:Destroy()
            end
        end
        local titleLabel = Text(header, TC(o.Title or "Window"), {
            Position = UDim2.fromOffset(titleX, 0),
            Size = UDim2.new(1, -(titleX + (closable and 44 or 14)), 1, 0),
            Font = T.FontBold,
            TextSize = 14,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })

        local body = New("ScrollingFrame", {
            Name = "Body",
            Position = UDim2.fromOffset(0, headerH),
            Size = UDim2.new(1, 0, 1, -headerH),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarImageColor3 = "$Sub",
            ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Parent = main,
        })
        Scroller(body)
        local stack = New("Frame", {
            Name = "Stack",
            Position = UDim2.fromOffset(14, 12),
            Size = UDim2.new(1, -28, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = body,
        }, { List(8), Pad(0, 0, 0, 16) })

        local panel = { Gui = main, Visible = false }
        local own = {}
        local vars = {}
        local dyn = {}
        local rows = {}
        local rawPass = o.RichText == true

        if type(o.Variables) == "table" then
            for k, v in pairs(o.Variables) do
                vars[k] = v
            end
        end

        local function render(raw)
            return applyMarkup(fillLive(raw, vars), rawPass)
        end

        local function bind(inst, get)
            table.insert(dyn, { inst, get })
            inst.Text = render(get())
        end

        local function refresh()
            for i = #dyn, 1, -1 do
                local e = dyn[i]
                if not e[1].Parent then
                    table.remove(dyn, i)
                else
                    local t = render(e[2]())
                    if e[1].Text ~= t then
                        e[1].Text = t
                    end
                end
            end
        end

        local raw = panelText(o.Content)
        local label = Text(stack, "", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            LayoutOrder = -1000,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextSize = tonumber(o.TextSize) or 13,
            RichText = true,
            Visible = raw ~= "",
        })
        bind(label, function()
            return raw
        end)

        local build

        local function makeRow(parent, name, value)
            local f = New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = parent })
            local nameL = Text(f, TC(name), {
                Size = UDim2.new(0.5, -6, 1, 0),
                TextColor3 = "$Sub",
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local vraw = panelText(value)
            local valL = Text(f, "", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0.5, 0, 1, 0),
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Font = T.FontBold,
                TextSize = 12,
                RichText = true,
            })
            bind(valL, function()
                return vraw
            end)
            local row = {}
            function row:Set(v)
                vraw = panelText(v)
                refresh()
            end
            function row:Get()
                return vraw
            end
            function row:SetName(n)
                nameL.Text = TC(n)
            end
            function row:SetVisible(v)
                f.Visible = v and true or false
            end
            function row:Destroy()
                f:Destroy()
                for k, r in pairs(rows) do
                    if r == row then
                        rows[k] = nil
                    end
                end
            end
            rows[tostring(name)] = row
            return row
        end

        local function extras(obj, getParent)
            function obj:AddLabel(text)
                local lraw = panelText(text)
                local l = Text(getParent(), "", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextWrapped = true,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextColor3 = "$Sub",
                    TextSize = 12,
                    RichText = true,
                })
                bind(l, function()
                    return lraw
                end)
                return {
                    Set = function(_, t)
                        lraw = panelText(t)
                        refresh()
                    end,
                    Get = function()
                        return lraw
                    end,
                    SetVisible = function(_, v)
                        l.Visible = v and true or false
                    end,
                }
            end

            function obj:AddRow(name, value)
                return makeRow(getParent(), name, value)
            end

            function obj:AddSection(a, ic)
                local co = type(a) == "table" and a or { Title = a, Icon = ic }
                local sec = {}
                local hasTitle = co.Title ~= nil and co.Title ~= ""
                local collapsible = hasTitle and co.Collapsible == true
                local collapsed = false
                local card = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = "$Card",
                    Parent = getParent(),
                }, { Corner(6), Stroke("Border", 0), List(0) })
                local titleLabel, arrow, divider
                if hasTitle then
                    local head = New(
                        "Frame",
                        { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card }
                    )
                    local hasIcon = resolveIcon(co.Icon) ~= nil
                    local tx = hasIcon and 36 or 12
                    if hasIcon then
                        Icon(
                            head,
                            co.Icon,
                            16,
                            "Accent",
                            { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) }
                        )
                    end
                    titleLabel = Text(head, TC(co.Title), {
                        Position = UDim2.fromOffset(tx, 0),
                        Size = UDim2.new(1, -(tx + (collapsible and 36 or 12)), 1, 0),
                        Font = T.FontBold,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                    divider = New("Frame", {
                        Size = UDim2.new(1, 0, 0, 1),
                        BackgroundColor3 = "$Border",
                        BackgroundTransparency = 0.2,
                        BorderSizePixel = 0,
                        LayoutOrder = 2,
                        Parent = card,
                    })
                    if collapsible then
                        arrow = Icon(head, "chevron-down", 14, "Sub", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -12, 0.5, 0),
                            ZIndex = 2,
                        })
                        local hit = New("TextButton", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            Parent = head,
                        })
                        hit.MouseEnter:Connect(function()
                            Tween(arrow, { ImageColor3 = T.Text })
                        end)
                        hit.MouseLeave:Connect(function()
                            Tween(arrow, { ImageColor3 = T.Sub })
                        end)
                        hit.MouseButton1Click:Connect(function()
                            sec:SetCollapsed(not collapsed)
                        end)
                    end
                end
                local wrap = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundTransparency = 1,
                    ClipsDescendants = collapsible,
                    AutomaticSize = collapsible and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
                    LayoutOrder = 3,
                    Parent = card,
                })
                local sbody = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Parent = wrap,
                }, { List(6), Pad(12, 10, 12, 12) })
                local function bodyH()
                    return sbody.AbsoluteSize.Y / uiScaleOf(sbody)
                end
                if collapsible then
                    local function sync()
                        wrap.Size = UDim2.new(1, 0, 0, collapsed and 0 or bodyH())
                    end
                    sbody:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
                    function sec:SetCollapsed(v, instant)
                        v = v and true or false
                        local changed = v ~= collapsed
                        collapsed = v
                        local h = v and 0 or bodyH()
                        local rot = v and -90 or 0
                        if instant then
                            wrap.Size = UDim2.new(1, 0, 0, h)
                            arrow.Rotation = rot
                            divider.Visible = not v
                        else
                            if not v then
                                divider.Visible = true
                            end
                            Tween(wrap, { Size = UDim2.new(1, 0, 0, h) }, 0.2)
                            Tween(arrow, { Rotation = rot }, 0.2)
                            if v then
                                task.delay(0.2, function()
                                    if collapsed then
                                        divider.Visible = false
                                    end
                                end)
                            end
                            if changed then
                                safe(co.OnCollapse, v)
                            end
                        end
                    end
                    sec:SetCollapsed(co.Collapsed == true, true)
                    sync()
                else
                    function sec:SetCollapsed() end
                end
                function sec:Collapse()
                    self:SetCollapsed(true)
                end
                function sec:Expand()
                    self:SetCollapsed(false)
                end
                function sec:ToggleCollapsed()
                    self:SetCollapsed(not collapsed)
                end
                function sec:IsCollapsed()
                    return collapsed
                end
                function sec:SetTitle(t)
                    if titleLabel then
                        titleLabel.Text = TC(t)
                    end
                end
                function sec:SetVisible(v)
                    card.Visible = v and true or false
                end
                function sec:Destroy()
                    card:Destroy()
                end
                build(sec, function()
                    return sbody
                end)
                return sec
            end

            local baseTabs = obj.AddTabs
            function obj:AddTabs(a)
                local names, opts = {}, {}
                if type(a) == "table" then
                    if a.Tabs then
                        names = a.Tabs
                        for k, v in pairs(a) do
                            if k ~= "Tabs" then
                                opts[k] = v
                            end
                        end
                    elseif a[1] then
                        names = a
                    else
                        opts = a
                    end
                end
                local tabs = baseTabs(self, opts)
                local baseAdd = tabs.AddTab
                function tabs:AddTab(name)
                    local page = baseAdd(tabs, name)
                    extras(page, function()
                        return page.Frame
                    end)
                    return page
                end
                for _, n in ipairs(names) do
                    tabs:AddTab(n)
                end
                return tabs
            end
        end

        function build(obj, getParent)
            Elements(obj, getParent)
            extras(obj, getParent)
        end

        build(panel, function()
            return stack
        end)

        function panel:AddRow(name, value)
            return makeRow(stack, name, value)
        end

        function panel:SetRow(name, value)
            local r = rows[tostring(name)]
            if r then
                r:Set(value)
                return r
            end
            return self:AddRow(name, value)
        end
        function panel:GetRow(name)
            return rows[tostring(name)]
        end
        function panel:RemoveRow(name)
            local r = rows[tostring(name)]
            if r then
                r:Destroy()
            end
        end

        if type(o.Rows) == "table" then
            for _, r in ipairs(o.Rows) do
                if type(r) == "table" then
                    panel:AddRow(r[1] or r.Name, r[2] or r.Value)
                end
            end
        end

        function panel:SetVariable(name, v)
            vars[tostring(name)] = v
            refresh()
        end

        local function on(signal, fn)
            local c = signal:Connect(fn)
            table.insert(own, c)
            table.insert(NextUI._conns, c)
            return c
        end

        local function raise()
            NextUI._panelZ = (NextUI._panelZ or 0) + 1
            main.ZIndex = NextUI._panelZ
        end

        local function clamp()
            local vp = gui.AbsoluteSize
            local fit = o.FitViewport == true and not resizable
            local height = autoHeight
                    and math.max(
                        90,
                        headerH + 12 + math.floor(stack.AbsoluteSize.Y / math.max(uiScaleOf(stack), 0.01) + 0.5)
                    )
                or h
            if fit or autoHeight then
                local size = UDim2.fromOffset(
                    fit and math.min(w, math.max(1, vp.X - 24)) or w,
                    fit and math.min(height, math.max(1, vp.Y - 24)) or height
                )
                if main.Size ~= size then
                    main.Size = size
                end
            end
            local a, s2 = main.AbsolutePosition, main.AbsoluteSize
            local minX, minY = fit and 12 or 80 - s2.X, fit and 12 or 0
            local maxX = fit and math.max(minX, vp.X - s2.X - 12) or math.max(vp.X - 80, minX)
            local maxY = fit and math.max(minY, vp.Y - s2.Y - 12) or math.max(vp.Y - headerH, 0)
            local dx = math.clamp(a.X, minX, maxX) - a.X
            local dy = math.clamp(a.Y, minY, maxY) - a.Y
            if dx ~= 0 or dy ~= 0 then
                local p0 = main.Position
                main.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx, p0.Y.Scale, p0.Y.Offset + dy)
            end
        end

        if (o.FitViewport == true or autoHeight) and not resizable then
            on(gui:GetPropertyChangedSignal("AbsoluteSize"), clamp)
            on(scale:GetPropertyChangedSignal("Scale"), clamp)
            if autoHeight then
                on(stack:GetPropertyChangedSignal("AbsoluteSize"), clamp)
            end
            clamp()
        end
        local dragging, dragStart, startPos = false, nil, nil
        header.InputBegan:Connect(function(i)
            if isPress(i) then
                raise()
                if o.Draggable ~= false then
                    dragging, dragStart, startPos = true, i.Position, main.Position
                end
            end
        end)
        main.InputBegan:Connect(function(i)
            if isPress(i) then
                raise()
            end
        end)
        body.InputBegan:Connect(function(i)
            if isPress(i) then
                raise()
            end
        end)

        local resizing, rStart, rSize = false, nil, nil
        if resizable then
            local grip = New("TextButton", {
                AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, -3, 1, -3),
                Size = UDim2.fromOffset(18, 18),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 25,
                Parent = main,
            })
            local dots = {}
            for _, p in ipairs({ { 12, 4 }, { 8, 8 }, { 12, 8 }, { 4, 12 }, { 8, 12 }, { 12, 12 } }) do
                table.insert(
                    dots,
                    New("Frame", {
                        Position = UDim2.fromOffset(p[1], p[2]),
                        Size = UDim2.fromOffset(2, 2),
                        BackgroundColor3 = "$Sub",
                        BorderSizePixel = 0,
                        ZIndex = 26,
                        Parent = grip,
                    }, { Corner(1) })
                )
            end
            grip.InputBegan:Connect(function(i)
                if isPress(i) then
                    raise()
                    resizing, rStart, rSize = true, i.Position, Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
                end
            end)
        end

        on(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = i.Position - dragStart
                main.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                clamp()
            elseif resizing and isMove(i) then
                local d = i.Position - rStart
                local a, vp = main.AbsolutePosition, gui.AbsoluteSize
                local limW = math.max(math.min(maxW, vp.X - a.X), minW)
                local limH = math.max(math.min(maxH, vp.Y - a.Y), minH)
                main.Size =
                    UDim2.fromOffset(math.clamp(rSize.X + d.X, minW, limW), math.clamp(rSize.Y + d.Y, minH, limH))
            end
        end)
        on(UIS.InputEnded, function(i)
            if isPress(i) then
                dragging, resizing = false, false
            end
        end)

        function panel:SetTitle(t)
            titleLabel.Text = TC(t)
        end
        function panel:SetContent(c)
            raw = panelText(c)
            label.Visible = raw ~= ""
            refresh()
        end
        function panel:Append(c)
            local add = panelText(c)
            raw = raw == "" and add or (raw .. "\n" .. add)
            label.Visible = raw ~= ""
            refresh()
        end
        function panel:GetContent()
            return raw
        end
        function panel:SetLimits(minSize, maxSize)
            if typeof(minSize) == "Vector2" then
                minW, minH = math.max(minSize.X, 140), math.max(minSize.Y, 90)
            end
            if typeof(maxSize) == "Vector2" then
                maxW, maxH = math.max(maxSize.X, minW), math.max(maxSize.Y, minH)
            end
            maxW, maxH = math.max(maxW, minW), math.max(maxH, minH)
            self:SetSize(main.Size.X.Offset, main.Size.Y.Offset)
        end
        function panel:GetSize()
            return Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
        end
        function panel:SetSize(a, b)
            local nw, nh = a, b
            if typeof(a) == "Vector2" then
                nw, nh = a.X, a.Y
            end
            nw = math.clamp(tonumber(nw) or main.Size.X.Offset, minW, maxW)
            nh = math.clamp(tonumber(nh) or main.Size.Y.Offset, minH, maxH)
            w, h = nw, nh
            main.Size = UDim2.fromOffset(nw, nh)
            clamp()
        end
        function panel:SetPosition(p)
            if typeof(p) == "Vector2" then
                p = UDim2.fromOffset(p.X, p.Y)
            end
            if typeof(p) == "UDim2" then
                main.Position = p
                clamp()
            end
        end
        function panel:Toggle(state)
            if self._dead then
                return
            end
            if state == nil then
                state = not self.Visible
            end
            if state == self.Visible then
                return
            end
            self.Visible = state
            if state then
                raise()
                refresh()
                main.Visible = true
                scale.Scale = 0.94
                Tween(scale, { Scale = 1 }, 0.18)
            else
                dragging, resizing = false, false
                Tween(scale, { Scale = 0.94 }, 0.12)
                task.delay(0.12, function()
                    if not self.Visible and not self._dead then
                        main.Visible = false
                    end
                end)
            end
        end
        function panel:Show()
            self:Toggle(true)
        end
        function panel:Hide()
            self:Toggle(false)
        end
        function panel:Destroy()
            if self._dead then
                return
            end
            self._dead = true
            for _, c in ipairs(own) do
                pcall(function()
                    c:Disconnect()
                end)
            end
            for i, p in ipairs(NextUI._panels) do
                if p == self then
                    table.remove(NextUI._panels, i)
                    break
                end
            end
            main:Destroy()
        end

        if closable then
            local b = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local ic =
                Icon(b, "x", 16, "Sub", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
            b.MouseEnter:Connect(function()
                Tween(b, { BackgroundTransparency = 0 })
                Tween(ic, { ImageColor3 = T.Text })
            end)
            b.MouseLeave:Connect(function()
                Tween(b, { BackgroundTransparency = 1 })
                Tween(ic, { ImageColor3 = T.Sub })
            end)
            b.MouseButton1Click:Connect(function()
                safe(o.OnClose, panel)
                if o.DestroyOnClose then
                    panel:Destroy()
                else
                    panel:Hide()
                end
            end)
        end

        NextUI:_AddPaint(refresh, main)
        task.spawn(function()
            while not panel._dead and main:IsDescendantOf(game) do
                task.wait(0.25)
                if panel.Visible then
                    refresh()
                end
            end
        end)

        table.insert(self._panels, panel)
        if o.Visible ~= false then
            panel:Toggle(true)
        end
        return panel
    end

    context.panelParent = panelParent
    context.startLive = startLive
    context.liveValue = liveValue
end
