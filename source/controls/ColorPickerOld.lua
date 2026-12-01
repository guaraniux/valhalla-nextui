-- Propósito: Construye el control ColorPickerOld.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local makeDrop = context.makeDrop
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddColorPickerOld(o)
        local h = hgt(o)
        local f = row(h)
        head(f, o, 36, h)
        local preview = New("Frame", right(f, 20, 20, {}), { Corner(10), Stroke("Border", 0.2) })
        local hh, ss, vv = (o.Default or T.Accent):ToHSV()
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

        local obj, color, mode = {}, nil, nil
        local function apply(silent)
            color = Color3.fromHSV(hh, ss, vv)
            sv.BackgroundColor3 = Color3.fromHSV(hh, 1, 1)
            cur.Position = UDim2.fromScale(ss, 1 - vv)
            hcur.Position = UDim2.new(0.5, 0, hh, 0)
            preview.BackgroundColor3 = color
            if o.Flag then
                NextUI:SetFlag(o.Flag, color)
            end
            if not silent then
                safe(o.Callback, color)
            end
        end
        local function drag(pos)
            if mode == "sv" then
                ss = math.clamp((pos.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
                vv = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
            elseif mode == "hue" then
                hh = math.clamp((pos.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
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

        makeDrop(f, h, function()
            return 112
        end)
        New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
            function()
                NextUI._toggleDrop(f)
            end
        )
        function obj:Set(c, silent)
            hh, ss, vv = c:ToHSV()
            apply(silent)
        end
        function obj:Get()
            return color
        end
        apply(true)
        register(o.Flag, obj, color)
        lockable(f, o, obj)
        return obj
    end
end
