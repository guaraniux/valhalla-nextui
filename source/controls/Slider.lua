-- Propósito: Construye el control Slider.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local Switch = context.Switch
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddSlider(o)
        local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
        local h = hgt(o)
        local f = row(h)
        local hasToggle = o.Toggle == true

        local barW = math.max(30, tonumber(o.BarWidth) or (hasToggle and 52 or 96))
        local barX = hasToggle and 48 or 4
        head(f, o, barX + barW + 14 + 44 + 8, h)

        local val = New(
            "TextBox",
            right(f, 44, 20, {
                Position = UDim2.new(1, -(barX + barW + 14), 0, 20),
                BackgroundTransparency = 1,
                Text = "",
                Font = T.Font,
                TextSize = 11,
                TextColor3 = "$Sub",
                TextXAlignment = Enum.TextXAlignment.Right,
                ClearTextOnFocus = false,
                ClipsDescendants = true,
            })
        )
        local bar = New(
            "Frame",
            right(f, barW, 8, { BackgroundColor3 = "$Off", Position = UDim2.new(1, -barX, 0, 20) }),
            { Corner(4), Stroke("Border", 0.3) }
        )
        local fill = New(
            "Frame",
            { Size = UDim2.fromScale(0, 1), BackgroundColor3 = "$Accent", BorderSizePixel = 0, Parent = bar },
            { Corner(4) }
        )
        local obj, value, dragging = {}, min, false
        function obj:Set(v, silent)
            v = math.clamp(math.floor(v / inc + 0.5) * inc, min, max)
            v = math.floor(v * 10000 + 0.5) / 10000
            value = v
            local a = (max == min) and 0 or (v - min) / (max - min)
            Tween(fill, { Size = UDim2.fromScale(a, 1) }, 0.06)
            val.Text = tostring(v) .. (o.Suffix or "")
            if o.Flag then
                NextUI:SetFlag(o.Flag, v)
            end
            if not silent then
                safe(o.Callback, v)
            end
        end
        function obj:Get()
            return value
        end

        local toggled = o.ToggleDefault == true
        local paintSw
        local function paintToggle()
            if not hasToggle then
                return
            end
            paintSw(toggled)
            Tween(fill, { BackgroundTransparency = toggled and 0 or 0.65 })
            Tween(val, { TextTransparency = toggled and 0 or 0.4 })
        end
        local tflag = o.ToggleFlag or (o.Flag and (o.Flag .. "_enabled"))
        function obj:SetToggle(v, silent)
            toggled = v and true or false
            paintToggle()
            if tflag then
                NextUI:SetFlag(tflag, toggled)
            end
            if not silent then
                safe(o.ToggleCallback, toggled)
            end
        end
        function obj:GetToggle()
            return toggled
        end
        if hasToggle then
            paintSw = Switch(right(f, 34, 18, { BackgroundColor3 = "$Off" }))
            New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -2, 0, 20),
                Size = UDim2.fromOffset(42, 28),
                BackgroundTransparency = 1,
                Text = "",
                Parent = f,
            }).MouseButton1Click:Connect(function()
                obj:SetToggle(not toggled)
            end)
            NextUI:_AddPaint(paintToggle, f)
            if tflag then
                register(tflag, {
                    Set = function(_, v, silent)
                        obj:SetToggle(v, silent)
                    end,
                    Get = function()
                        return toggled
                    end,
                }, toggled)
            end
        end

        local fineF = o.FineFactor or 0.1
        local fine, anchorX, anchorV = false, 0, 0
        local function fromMouse(x)
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl) then
                if not fine then
                    fine, anchorX, anchorV = true, x, value
                end
                obj:Set(anchorV + (x - anchorX) / bar.AbsoluteSize.X * (max - min) * fineF)
            else
                fine = false
                obj:Set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
            end
        end
        local resetTo = o.Default or min
        local hit = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -(barX - 2), 0, 20),
            Size = UDim2.fromOffset(barW + 12, 28),
            BackgroundTransparency = 1,
            Text = "",
            Parent = f,
        })
        hit.InputBegan:Connect(function(i)
            if isPress(i) then
                dragging, fine = true, false
                fromMouse(i.Position.X)
            end
        end)

        hit.MouseButton2Click:Connect(function()
            obj:Set(resetTo)
        end)
        val.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton2 then
                val:ReleaseFocus()
                obj:Set(resetTo)
            end
        end)
        val.Focused:Connect(function()
            val.Text = tostring(value)
            Tween(val, { TextColor3 = T.Text }, 0.1)
            task.defer(function()
                val.SelectionStart = 1
                val.CursorPosition = #val.Text + 1
            end)
        end)
        val.FocusLost:Connect(function()
            Tween(val, { TextColor3 = T.Sub }, 0.1)
            local n = tonumber(val.Text:gsub(",", "."):match("-?%d+%.?%d*"))
            if n then
                obj:Set(n)
            else
                obj:Set(value, true)
            end
        end)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                fromMouse(i.Position.X)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if isPress(i) then
                dragging = false
            end
        end)
        register(o.Flag, obj, min)
        obj:Set(o.Default or min, true)
        obj:SetToggle(toggled, true)
        lockable(f, o, obj, nil, function(l)
            val.TextEditable = not l
        end)
        return obj
    end
end
