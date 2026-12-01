-- Propósito: Construye el control ColorPicker.
return function(context)
    local UIS = context.UIS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local makeDrop = context.makeDrop
    local Switch = context.Switch
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddColorPicker(o)
        local h = hgt(o)
        local f = row(h)
        head(f, o, 36, h)
        local preview = New("Frame", right(f, 20, 20, {}), { Corner(10), Stroke("Border", 0.2) })
        local hh, ss, vv = (o.Default or T.Accent):ToHSV()
        local aa = math.clamp(tonumber(o.DefaultAlpha) or 1, 0, 1)
        local rainbow, speed = false, o.RainbowSpeed or 0.25
        local sv = New("Frame", {
            Position = UDim2.fromOffset(0, h + 8),
            Size = UDim2.new(1, -34, 0, 96),
            BackgroundColor3 = Color3.fromHSV(hh, 1, 1),
            BorderSizePixel = 0,
            Parent = f,
        }, { Corner(5) })
        New(
            "Frame",
            { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv },
            { Corner(5), New("UIGradient", { Transparency = NumberSequence.new(0, 1) }) }
        )
        New(
            "Frame",
            { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv },
            { Corner(5), New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }) }
        )
        local cur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
            BackgroundTransparency = 1,
            Parent = sv,
        }, { Corner(5), New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
        local keys = {}
        for i = 0, 6 do
            table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
        end
        local hue = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -4, 0, h + 8),
            Size = UDim2.fromOffset(20, 96),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = f,
        }, { Corner(5), New("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys) }) })
        local hcur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(1, 4, 0, 4),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Parent = hue,
        }, { Corner(2), New("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5 }) })

        local abar = New("Frame", {
            Position = UDim2.fromOffset(0, h + 112),
            Size = UDim2.new(1, -4, 0, 12),
            BackgroundColor3 = "$Off",
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = f,
        }, { Corner(6) })
        local afill = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = abar,
        }, { New("UIGradient", { Transparency = NumberSequence.new(1, 0) }) })
        local acur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(0, 4, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = abar,
        }, { Corner(2), New("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5 }) })

        local hexFrame = New("Frame", {
            Position = UDim2.fromOffset(2, h + 132),
            Size = UDim2.fromOffset(100, 24),
            BackgroundColor3 = "$Element",
            Parent = f,
        }, { Corner(4), Stroke("Border", 0.3) })
        local hexBox = New("TextBox", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            PlaceholderText = "#FFFFFF",
            PlaceholderColor3 = "$Sub",
            Font = T.Font,
            TextSize = 11,
            TextColor3 = "$Text",
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            Parent = hexFrame,
        })
        Text(f, NextUI:Message("ui.rainbow", "Rainbow"), {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -46, 0, h + 135),
            Size = UDim2.fromOffset(70, 18),
            TextSize = 12,
            TextColor3 = "$Sub",
            TextXAlignment = Enum.TextXAlignment.Right,
        })
        local paintRb = Switch({
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -4, 0, h + 135),
            Size = UDim2.fromOffset(34, 18),
            BackgroundColor3 = "$Off",
            Parent = f,
        })
        local rbHit = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, h + 132),
            Size = UDim2.fromOffset(120, 24),
            BackgroundTransparency = 1,
            Text = "",
            Parent = f,
        })

        NextUI.SavedColors = NextUI.SavedColors or {}
        local savedRow = New("Frame", {
            Position = UDim2.fromOffset(2, h + 168),
            Size = UDim2.new(1, -8, 0, 24),
            BackgroundTransparency = 1,
            Parent = f,
        }, {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            }),
        })
        local addBtn = New("TextButton", {
            Size = UDim2.fromOffset(20, 20),
            BackgroundColor3 = "$Element",
            Text = "+",
            Font = T.FontBold,
            TextSize = 14,
            TextColor3 = "$Sub",
            AutoButtonColor = false,
            LayoutOrder = 0,
            Parent = savedRow,
        }, { Corner(5), Stroke("Border", 0.3) })

        local obj, color, mode, rbConn = {}, nil, nil, nil
        local saved = {}
        local apply

        local function refreshSaved()
            for _, c in ipairs(saved) do
                c:Destroy()
            end
            saved = {}
            for i, c in ipairs(NextUI.SavedColors) do
                local b = New("TextButton", {
                    Size = UDim2.fromOffset(20, 20),
                    BackgroundColor3 = c,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = i,
                    Parent = savedRow,
                }, { Corner(5), Stroke("Border", 0.3) })
                b.MouseButton1Click:Connect(function()
                    hh, ss, vv = c:ToHSV()
                    apply()
                end)
                b.MouseButton2Click:Connect(function()
                    local at = table.find(NextUI.SavedColors, c)
                    if at then
                        table.remove(NextUI.SavedColors, at)
                    end
                    refreshSaved()
                end)
                table.insert(saved, b)
            end
        end
        addBtn.MouseButton1Click:Connect(function()
            table.insert(NextUI.SavedColors, 1, color)
            while #NextUI.SavedColors > 8 do
                table.remove(NextUI.SavedColors)
            end
            refreshSaved()
        end)

        apply = function(silent)
            color = Color3.fromHSV(hh, ss, vv)
            sv.BackgroundColor3 = Color3.fromHSV(hh, 1, 1)
            afill.BackgroundColor3 = color
            cur.Position = UDim2.fromScale(ss, 1 - vv)
            hcur.Position = UDim2.new(0.5, 0, hh, 0)
            acur.Position = UDim2.new(aa, 0, 0.5, 0)
            preview.BackgroundColor3 = color
            preview.BackgroundTransparency = math.min(1 - aa, 0.85)
            if not hexBox:IsFocused() then
                local hx = "#" .. color:ToHex():upper()
                if hexBox.Text ~= hx then
                    hexBox.Text = hx
                end
            end
            if o.Flag then
                NextUI:SetFlag(o.Flag, color)
                NextUI:SetFlag(o.Flag .. "_alpha", aa)
            end
            if not silent then
                safe(o.Callback, color, aa)
            end
        end

        local function setRainbow(v, silent)
            rainbow = v and true or false
            paintRb(rainbow)
            if o.Flag then
                NextUI:SetFlag(o.Flag .. "_rainbow", rainbow)
            end
            if rbConn then
                rbConn:Disconnect()
                rbConn = nil
            end
            if rainbow then
                rbConn = connect(RunService.RenderStepped, function()
                    if not f.Parent then
                        return
                    end
                    hh = (os.clock() * speed) % 1
                    local isOpen = obj._open or f.Size.Y.Offset > h + 20
                    if not isOpen then
                        if os.clock() - (obj._lastRb or 0) < 0.05 then
                            return
                        end
                        obj._lastRb = os.clock()
                    end
                    apply()
                end)
            end
            if not silent then
                safe(o.RainbowCallback, rainbow)
            end
        end
        rbHit.MouseButton1Click:Connect(function()
            if obj:IsLocked() then
                return
            end
            setRainbow(not rainbow)
        end)
        NextUI:_AddPaint(function()
            paintRb(rainbow)
        end, f)

        hexBox.FocusLost:Connect(function()
            local s = hexBox.Text:gsub("[^%x]", "")
            if #s == 3 then
                s = s:gsub("(%x)", "%1%1")
            end
            if #s == 6 then
                local ok, c = pcall(Color3.fromHex, s)
                if ok then
                    hh, ss, vv = c:ToHSV()
                    apply()
                    return
                end
            end
            apply(true)
        end)

        local function drag(pos)
            if mode == "sv" then
                ss = math.clamp((pos.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
                vv = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
            elseif mode == "hue" then
                if rainbow then
                    return
                end
                hh = math.clamp((pos.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
            elseif mode == "alpha" then
                aa = math.clamp((pos.X - abar.AbsolutePosition.X) / abar.AbsoluteSize.X, 0, 1)
            end
            apply()
        end
        sv.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "sv"
                drag(i.Position)
            end
        end)
        hue.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "hue"
                drag(i.Position)
            end
        end)
        abar.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "alpha"
                drag(i.Position)
            end
        end)
        connect(UIS.InputChanged, function(i)
            if mode and isMove(i) then
                drag(i.Position)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if isPress(i) then
                mode = nil
            end
        end)

        local asPopup = o.Popup == true
        if asPopup then
            local PW, PH = 244, 198
            local inner = New("Frame", {
                Name = "PickerBody",
                Position = UDim2.fromOffset(0, -h),
                Size = UDim2.new(1, 0, 0, h + PH),
                BackgroundTransparency = 1,
                Parent = f,
            })
            for _, c in ipairs(f:GetChildren()) do
                if c ~= inner and c:IsA("GuiObject") and c.Position.Y.Offset >= h then
                    c.Parent = inner
                end
            end

            local win = (self._ctx and self._ctx.win) or NextUI.Windows[#NextUI.Windows]
            local holder, pscale, catcher
            local open = false

            local function build(main)
                holder = New("Frame", {
                    Name = "ColorPopup",
                    AnchorPoint = Vector2.new(1, 0),
                    Size = UDim2.fromOffset(PW, PH + 16),
                    BackgroundTransparency = 1,
                    Visible = false,
                    ZIndex = 45,
                    Parent = main,
                })
                pscale = New("UIScale", { Scale = 0.96, Parent = holder })
                local card = New("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = "$Card",
                    GlassKey = "Popup",
                    Active = true,
                    ZIndex = 46,
                    Parent = holder,
                }, { Corner(6), Stroke("Border", 0) })
                local pc = New("Frame", {
                    Position = UDim2.fromOffset(8, 8),
                    Size = UDim2.fromOffset(PW - 16, PH),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    ZIndex = 46,
                    Parent = card,
                })
                inner.Parent = pc
            end

            local function close()
                if not open then
                    return
                end
                open = false
                obj._open = false
                mode = nil
                if catcher then
                    catcher:Destroy()
                    catcher = nil
                end
                Tween(pscale, { Scale = 0.96 }, 0.1)
                task.delay(0.1, function()
                    if not open and holder then
                        holder.Visible = false
                    end
                end)
            end

            local function openPop()
                local main, sc = win and win._main, win and win._scale
                if not main then
                    return
                end
                if not holder then
                    build(main)
                end
                open = true
                obj._open = true
                refreshSaved()
                local k = sc.Scale
                local rel = (f.AbsolutePosition - main.AbsolutePosition) / k
                local fw, fh = f.AbsoluteSize.X / k, f.AbsoluteSize.Y / k
                local mw, mh = main.AbsoluteSize.X / k, main.AbsoluteSize.Y / k
                local ph = PH + 16
                local below = rel.Y + fh + 4
                local py = below
                if below + ph > mh - 28 then
                    py = rel.Y - 4 - ph
                end
                py = math.clamp(py, 8, math.max(8, mh - 32 - ph))
                local px = math.clamp(rel.X + fw, math.min(PW + 8, mw - 8), mw - 8)
                holder.Position = UDim2.fromOffset(math.floor(px + 0.5), math.floor(py + 0.5))
                catcher = New("TextButton", {
                    Name = "ColorCatcher",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 44,
                    Parent = main,
                })
                catcher.MouseButton1Click:Connect(close)
                pscale.Scale = 0.96
                holder.Visible = true
                Tween(pscale, { Scale = 1 }, 0.14)
            end

            NextUI._drops[f] = function(force)
                local want
                if force == nil then
                    want = not open
                else
                    want = force
                end
                if want == open then
                    return open
                end
                if want then
                    openPop()
                else
                    close()
                end
                return open
            end

            New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
                function()
                    NextUI._toggleDrop(f)
                end
            )
        else
            makeDrop(f, h, function()
                return 228
            end)
            New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
                function()
                    refreshSaved()
                    NextUI._toggleDrop(f)
                end
            )
        end

        function obj:Set(c, silent)
            hh, ss, vv = c:ToHSV()
            apply(silent)
        end
        function obj:Get()
            return color
        end
        function obj:SetAlpha(a, silent)
            aa = math.clamp(tonumber(a) or 1, 0, 1)
            apply(silent)
        end
        function obj:GetAlpha()
            return aa
        end
        function obj:SetRainbow(v, silent)
            setRainbow(v, silent)
        end
        function obj:GetRainbow()
            return rainbow
        end
        function obj:Expand(v)
            local d = NextUI._drops[f]
            if not d then
                return
            end
            if v == false then
                d(false)
            else
                refreshSaved()
                d(true)
            end
        end

        apply(true)
        setRainbow(o.Rainbow == true, true)
        register(o.Flag, obj, color)
        if o.Flag then
            register(o.Flag .. "_alpha", {
                Set = function(_, v, s)
                    obj:SetAlpha(v, s)
                end,
                Get = function()
                    return aa
                end,
            }, aa)
            register(o.Flag .. "_rainbow", {
                Set = function(_, v, s)
                    setRainbow(v, s)
                end,
                Get = function()
                    return rainbow
                end,
            }, rainbow)
        end
        lockable(f, o, obj)
        return obj
    end
end
