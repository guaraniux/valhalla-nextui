-- Propósito: Administra el arrastre y redimensionamiento de la ventana.
return function(context)
    local UIS = context.UIS
    local T = context.T
    local uiScaleOf = context.uiScaleOf
    local New = context.New
    local Corner = context.Corner
    local Tween = context.Tween
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    return function(scope)
        local o = scope.o
        local size = scope.size
        local main = scope.main
        local maxFit = scope.maxFit
        local clampMain = scope.clampMain
        local snapMain = scope.snapMain
        local logo = scope.logo
        local header = scope.header
        if o.Resizable ~= false then
            local baseMin = o.MinSize
                or Vector2.new(math.max(520, math.floor(size.X * 0.72)), math.max(340, math.floor(size.Y * 0.72)))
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
            local resizing, startMouse, startSize = false, Vector2.zero, size
            local function dotsColor(c)
                for _, d in ipairs(dots) do
                    Tween(d, { BackgroundColor3 = c })
                end
            end
            grip.MouseEnter:Connect(function()
                dotsColor(T.Accent)
            end)
            grip.MouseLeave:Connect(function()
                if not resizing then
                    dotsColor(T.Sub)
                end
            end)
            grip.InputBegan:Connect(function(i)
                if isPress(i) then
                    resizing = true
                    startMouse = Vector2.new(i.Position.X, i.Position.Y)
                    startSize = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
                end
            end)
            connect(UIS.InputChanged, function(i)
                if resizing and isMove(i) then
                    local d = (Vector2.new(i.Position.X, i.Position.Y) - startMouse) / uiScaleOf(main)
                    local maxSize = maxFit()
                    local minSize = Vector2.new(math.min(baseMin.X, maxSize.X), math.min(baseMin.Y, maxSize.Y))
                    main.Size = UDim2.fromOffset(
                        math.clamp(startSize.X + d.X, minSize.X, maxSize.X),
                        math.clamp(startSize.Y + d.Y, minSize.Y, maxSize.Y)
                    )
                end
            end)
            connect(UIS.InputEnded, function(i)
                if resizing and isPress(i) then
                    resizing = false
                    dotsColor(T.Sub)
                end
            end)
        end

        local dragging, dragStart, startPos
        local function dragZone(frame)
            frame.InputBegan:Connect(function(i)
                if isPress(i) then
                    dragging, dragStart, startPos = true, i.Position, main.Position
                end
            end)
        end
        dragZone(header)
        dragZone(logo)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = (i.Position - dragStart) / uiScaleOf(main)
                main.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                clampMain()
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = false
                snapMain()
            end
        end)
    end
end
