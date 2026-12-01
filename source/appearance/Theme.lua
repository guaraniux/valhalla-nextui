-- Propósito: Aplica temas y conserva los colores originales.
return function(context)
    local TS = context.TS
    local RunService = context.RunService
    local Themes = context.Themes
    local NextUI = context.NextUI
    local T = context.T
    local GLASS = context.GLASS
    local glassAlpha = context.glassAlpha
    local updateBlur = context.updateBlur
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon

    local THEME_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    local function isShown(inst, cache)
        local c = cache[inst]
        if c ~= nil then
            return c
        end
        local r
        if inst == game then
            r = true
        elseif not inst.Parent then
            r = false
        elseif inst:IsA("ScreenGui") then
            r = inst.Enabled
        elseif inst:IsA("GuiObject") and not inst.Visible then
            r = false
        else
            r = isShown(inst.Parent, cache)
        end
        cache[inst] = r
        return r
    end

    function NextUI:_ApplyGlass()
        T.Glass = NextUI._glassEnabled and GLASS or nil

        local gl, gw = self._glass, 0
        for i = 1, #gl do
            local g = gl[i]
            if g[1]:IsDescendantOf(game) then
                gw = gw + 1
                gl[gw] = g
                local to = glassAlpha(g[3], g[2])
                if g[1].BackgroundTransparency ~= to then
                    TS:Create(g[1], THEME_TWEEN, { BackgroundTransparency = to }):Play()
                end
            end
        end
        for i = #gl, gw + 1, -1 do
            gl[i] = nil
        end

        local ly, lw = self._glassLayers, 0
        for i = 1, #ly do
            local l = ly[i]
            if l[1]:IsDescendantOf(game) then
                lw = lw + 1
                ly[lw] = l
                l[1].Visible = NextUI._glassEnabled
                if NextUI._glassEnabled then
                    TS:Create(l[1], THEME_TWEEN, { GroupTransparency = GLASS[l[2]] }):Play()
                end
            end
        end
        for i = #ly, lw + 1, -1 do
            ly[i] = nil
        end

        updateBlur()
        local gt = self.Options.glass
        if gt and gt.Set and gt.Get and gt:Get() ~= NextUI._glassEnabled then
            pcall(gt.Set, gt, NextUI._glassEnabled, true)
        end
        if self._glassPaint then
            pcall(self._glassPaint)
        end
    end

    function NextUI:SetGlass(v)
        NextUI._glassEnabled = v and true or false
        self:_ApplyGlass()
        self:_Emit("AppearanceChanged", self:GetAppearance())
        return NextUI._glassEnabled
    end

    function NextUI:GetGlass()
        return NextUI._glassEnabled
    end

    local THEME_SWEEP = 0.9
    local THEME_SNAP = 0.14
    local THEME_STEPS = 120
    local WHITE = Color3.new(1, 1, 1)

    local function guiAnchor(inst)
        local g = inst
        while g and not g:IsA("GuiBase2d") do
            g = g.Parent
        end
        return g
    end

    local function sweepTime(f)
        f = math.clamp(f, 0, 1)
        return THEME_SWEEP * math.acos(1 - 2 * f) / math.pi
    end

    local function wipeable(inst, prop, wd)
        if wd < 16 or inst:FindFirstChildOfClass("UIGradient") then
            return false
        end
        if prop == "BackgroundColor3" then
            if not inst:IsA("GuiObject") or inst.BackgroundTransparency >= 0.99 then
                return false
            end
            if
                inst:IsA("ImageLabel")
                or inst:IsA("ImageButton")
                or inst:IsA("ViewportFrame")
                or inst:IsA("CanvasGroup")
                or inst:IsA("ScrollingFrame")
                or inst:IsA("TextBox")
            then
                return false
            end
            if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Text ~= "" then
                return false
            end
            return true
        end
        return prop == "Color" and inst:IsA("UIStroke")
    end

    function NextUI:_CancelWipes()
        local wipes = self._wipes
        for grad, w in pairs(wipes) do
            wipes[grad] = nil
            if grad.Parent then
                grad:Destroy()
                if w[1].Parent then
                    w[1][w[2]] = w[3]
                end
            end
        end
    end

    function NextUI:_RunSweep(gen, list, minX, span)
        if #list == 0 then
            return
        end
        local t0 = os.clock()
        local conn
        conn = RunService.Heartbeat:Connect(function()
            if NextUI._themeGen ~= gen then
                conn:Disconnect()
                return
            end
            local t = os.clock() - t0
            local f = t >= THEME_SWEEP and 1 or (1 - math.cos(math.pi * t / THEME_SWEEP)) / 2
            local bx = minX + span * f
            local pending = 0
            for i = 1, #list do
                local w = list[i]
                if not w.done then
                    local inst = w.inst
                    if not inst.Parent then
                        w.done = true
                    elseif bx >= w.x or f >= 1 then
                        if not w.grad then
                            local from = inst[w.prop]
                            local grad = Instance.new("UIGradient")
                            grad.Color = ColorSequence.new({
                                ColorSequenceKeypoint.new(0, w.to),
                                ColorSequenceKeypoint.new(0.499, w.to),
                                ColorSequenceKeypoint.new(0.501, from),
                                ColorSequenceKeypoint.new(1, from),
                            })
                            grad.Offset = Vector2.new(-0.5, 0)
                            inst[w.prop] = WHITE
                            grad.Parent = inst
                            w.grad = grad
                            NextUI._wipes[grad] = { inst, w.prop, from }
                        end
                        local o = math.clamp((bx - w.x) / w.wd, 0, 1)
                        if o >= 1 or f >= 1 then
                            NextUI._wipes[w.grad] = nil
                            w.grad:Destroy()
                            inst[w.prop] = w.to
                            w.done = true
                        else
                            w.grad.Offset = Vector2.new(o - 0.5, 0)
                            pending = pending + 1
                        end
                    else
                        pending = pending + 1
                    end
                end
            end
            if pending == 0 then
                conn:Disconnect()
            end
        end)
    end

    local function spawnBand(win)
        local main = win._main
        if win._band then
            win._band:Destroy()
            win._band = nil
        end
        local group = New("CanvasGroup", {
            Name = "ThemeBand",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            GroupTransparency = 1,
            ZIndex = 500,
            Parent = main,
        }, { New("UICorner", { CornerRadius = UDim.new(0, 12) }) })
        local glow = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0, 0),
            Size = UDim2.new(0, 200, 1, 0),
            BackgroundColor3 = T.Accent,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Parent = group,
        }, {
            New("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.3, 0.94),
                    NumberSequenceKeypoint.new(0.5, 0.78),
                    NumberSequenceKeypoint.new(0.7, 0.97),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }),
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0, 2, 1, 0),
            BackgroundColor3 = T.Accent,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Parent = glow,
        }, {
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0.15),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }),
        })
        win._band = group
        TS
            :Create(
                group,
                TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
                { GroupTransparency = 0 }
            )
            :Play()
        TS:Create(
            glow,
            TweenInfo.new(THEME_SWEEP, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            { Position = UDim2.fromScale(1, 0) }
        ):Play()
        task.delay(math.max(0, THEME_SWEEP - 0.1), function()
            if group.Parent then
                TS:Create(
                    group,
                    TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                    { GroupTransparency = 1 }
                ):Play()
            end
        end)
        task.delay(THEME_SWEEP + 0.45, function()
            if win._band == group then
                win._band = nil
            end
            if group.Parent then
                group:Destroy()
            end
        end)
    end

    function NextUI:_AddPaint(fn, inst)
        table.insert(self._paints, { fn, inst })
    end

    function NextUI:SetTheme(name, instant)
        local th = type(name) == "string" and Themes[name]
        if not th then
            return false
        end
        self.ThemeName = name
        for k, v in pairs(th) do
            T[k] = v
        end
        T.OnAccent = th.OnAccent or Color3.new(1, 1, 1)
        self:_ApplyGlass()

        self._themeGen = (self._themeGen or 0) + 1
        local gen = self._themeGen
        self._wipes = self._wipes or {}
        self:_CancelWipes()
        local animate = not instant and self.ThemeSweep ~= false

        local minX, maxX, fixed = math.huge, -math.huge, false
        if animate then
            for _, win in ipairs(self.Windows) do
                local m = win._main
                if win.Visible and m and m.Parent and m.Visible then
                    minX, maxX, fixed = m.AbsolutePosition.X, m.AbsolutePosition.X + m.AbsoluteSize.X, true
                    break
                end
            end
        end

        local binds, cache, w = self._binds, {}, 0
        local jobs, paintJobs = {}, {}

        local function place(inst)
            local g = guiAnchor(inst)
            if not g then
                return nil, 0
            end
            local x, wd = g.AbsolutePosition.X, g.AbsoluteSize.X
            if not fixed then
                if x < minX then
                    minX = x
                end
                if x + wd > maxX then
                    maxX = x + wd
                end
            end
            return x, wd
        end

        for i = 1, #binds do
            local b = binds[i]
            local inst = b[1]
            if inst:IsDescendantOf(game) then
                w = w + 1
                binds[w] = b
                local prop, to = b[2], T[b[3]]
                if inst[prop] ~= to then
                    if animate and isShown(inst, cache) then
                        local x, wd = place(inst)
                        jobs[#jobs + 1] = { inst, prop, to, x, wd }
                    elseif isShown(inst, cache) then
                        TS:Create(inst, THEME_TWEEN, { [prop] = to }):Play()
                    else
                        inst[prop] = to
                    end
                end
            end
        end
        for i = #binds, w + 1, -1 do
            binds[i] = nil
        end

        local paints, pw = self._paints, 0
        for i = 1, #paints do
            local p = paints[i]
            if not p[2] or p[2]:IsDescendantOf(game) then
                pw = pw + 1
                paints[pw] = p
                if animate and p[2] and isShown(p[2], cache) then
                    local x, wd = place(p[2])
                    paintJobs[#paintJobs + 1] = { p[1], (x or 0) + wd * 0.5 }
                else
                    pcall(p[1])
                end
            end
        end
        for i = #paints, pw + 1, -1 do
            paints[i] = nil
        end

        if animate and (#jobs > 0 or #paintJobs > 0) then
            local span = maxX - minX
            if span < 1 then
                span = 1
            end
            local buckets, order = {}, {}

            local function frac(x)
                if not x or x ~= x then
                    return 0
                end
                return math.clamp((x - minX) / span, 0, 1)
            end

            local function bucket(f)
                local step = math.floor(f * THEME_STEPS + 0.5)
                local bk = buckets[step]
                if not bk then
                    bk = { jobs = {}, paints = {} }
                    buckets[step] = bk
                    order[#order + 1] = step
                end
                return bk
            end

            local wipeList = {}
            for i = 1, #jobs do
                local j = jobs[i]
                local x, wd = j[4], j[5]
                local wiped = false
                if x and wipeable(j[1], j[2], wd) and sweepTime(frac(x + wd)) - sweepTime(frac(x)) >= 0.06 then
                    wiped = true
                    wipeList[#wipeList + 1] = { inst = j[1], prop = j[2], to = j[3], x = x, wd = wd }
                end
                if not wiped then
                    local bk = bucket(frac((x or minX) + wd * 0.5))
                    bk.jobs[#bk.jobs + 1] = j
                end
            end
            for i = 1, #paintJobs do
                local bk = bucket(frac(paintJobs[i][2]))
                bk.paints[#bk.paints + 1] = paintJobs[i][1]
            end

            local snap = TweenInfo.new(THEME_SNAP, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            for _, step in ipairs(order) do
                local bk = buckets[step]
                local function run()
                    if NextUI._themeGen ~= gen then
                        return
                    end
                    for _, j in ipairs(bk.jobs) do
                        if j[1].Parent then
                            TS:Create(j[1], snap, { [j[2]] = j[3] }):Play()
                        end
                    end
                    for _, fn in ipairs(bk.paints) do
                        pcall(fn)
                    end
                end
                if step <= 0 then
                    run()
                else
                    task.delay(sweepTime(step / THEME_STEPS), run)
                end
            end

            self:_RunSweep(gen, wipeList, minX, span)

            for _, win in ipairs(self.Windows) do
                if win.Visible and win._main and win._main.Parent and win._main.Visible then
                    pcall(spawnBand, win)
                end
            end
        end

        local dd = self.Options.theme
        if dd and dd.Set then
            pcall(dd.Set, dd, name, true)
        end
        self:_Emit("AppearanceChanged", self:GetAppearance())
        return true
    end

    do
        local KEYS = { "Window", "Side", "Panel", "Card", "Element", "Hover", "Accent", "Text", "Sub", "Off" }
        NextUI.CustomOrder = {}

        function NextUI:AddTheme(name, def)
            if type(name) ~= "string" or name == "" or type(def) ~= "table" then
                return false
            end
            local order = self.CustomOrder
            local known = table.find(order, name) ~= nil
            if Themes[name] and not known then
                warn('[NextUI] "' .. name .. '" is a built-in theme, pick another name.')
                return false
            end
            if not known and #order >= 7 then
                warn('[NextUI] You can add a maximum of 7 custom themes. "' .. name .. '" was skipped.')
                return false
            end
            local th = {}
            for _, k in ipairs(KEYS) do
                local v = def[k]
                th[k] = typeof(v) == "Color3" and v or Themes.Dark[k]
            end
            if typeof(def.OnAccent) == "Color3" then
                th.OnAccent = def.OnAccent
            end
            if typeof(def.Border) == "Color3" then
                th.Border = def.Border
            else
                local lum = 0.299 * th.Card.R + 0.587 * th.Card.G + 0.114 * th.Card.B
                th.Border = th.Card:Lerp(th.Text, lum > 0.5 and 0.3 or 0.38)
            end
            Themes[name] = th
            if not known then
                order[#order + 1] = name
            end
            if not table.find(self.ThemeOrder, name) then
                table.insert(self.ThemeOrder, name)
            end
            if self.ThemeName == name or self._wantTheme == name then
                self:SetTheme(name, true)
            end
            return true
        end

        function NextUI:AddThemes(map)
            if type(map) ~= "table" then
                return
            end
            local names = {}
            for n in pairs(map) do
                names[#names + 1] = tostring(n)
            end
            table.sort(names)
            for _, n in ipairs(names) do
                self:AddTheme(n, map[n])
            end
        end

        function NextUI:_CustomPanel(ov, closeFn, items)
            local order = self.CustomOrder
            if #order == 0 then
                return
            end
            local panel = New("Frame", {
                Name = "CustomPopup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -372, 0, 58),
                Size = UDim2.fromOffset(200, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = panel })
            Tween(sc, { Scale = 1 }, 0.14)
            local title = Text(
                panel,
                NextUI:Message("ui.customThemesTitle", "Custom themes"),
                { Size = UDim2.new(1, 0, 0, 24), Font = T.FontBold, TextSize = 12, TextColor3 = "$Sub", ZIndex = 32 }
            )
            Pad(8, 0, 0, 0).Parent = title
            for i, name in ipairs(order) do
                local th = Themes[name]
                if th then
                    local active = NextUI.ThemeName == name
                    local item = New("TextButton", {
                        Size = UDim2.new(1, 0, 0, 34),
                        BackgroundColor3 = "$Hover",
                        BackgroundTransparency = active and 0.35 or 1,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 32,
                        LayoutOrder = i,
                        Parent = panel,
                    }, { Corner(6) })
                    local chips = New("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new(0, 10, 0.5, 0),
                        Size = UDim2.fromOffset(36, 16),
                        BackgroundTransparency = 1,
                        ZIndex = 33,
                        Parent = item,
                    }, {
                        New("UIListLayout", {
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 2),
                            SortOrder = Enum.SortOrder.LayoutOrder,
                        }),
                    })
                    for _, c in ipairs({ th.Window, th.Hover, th.Accent }) do
                        New("Frame", {
                            Size = UDim2.fromOffset(10, 16),
                            BackgroundColor3 = c,
                            BorderSizePixel = 0,
                            ZIndex = 33,
                            Parent = chips,
                        }, { Corner(3), New("UIStroke", { Color = th.Border, Thickness = 1 }) })
                    end
                    Text(
                        item,
                        NextUI:Message("ui.themeNames." .. name, name),
                        { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -80, 1, 0), ZIndex = 33 }
                    )
                    local check = Icon(item, "check", 14, "Accent", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        ZIndex = 33,
                        ImageTransparency = active and 0 or 1,
                    })
                    if items then
                        items[name] = { btn = item, check = check }
                    end
                    item.MouseEnter:Connect(function()
                        if NextUI.ThemeName ~= name then
                            Tween(item, { BackgroundTransparency = 0.6 })
                        end
                    end)
                    item.MouseLeave:Connect(function()
                        if NextUI.ThemeName ~= name then
                            Tween(item, { BackgroundTransparency = 1 })
                        end
                    end)
                    item.MouseButton1Click:Connect(function()
                        NextUI:SetTheme(name)
                        if closeFn then
                            closeFn()
                        end
                    end)
                end
            end
        end
    end
end
