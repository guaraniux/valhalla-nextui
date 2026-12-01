-- Propósito: Administra la apertura y cierre de popups de cabecera.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local main = scope.main
        local popup = {}
        local function closePicker()
            local ov = popup.overlay
            if not ov then
                return
            end
            popup.overlay = nil
            NextUI._glassPaint = nil
            local pop = ov:FindFirstChild("Popup")
            local sc = pop and pop:FindFirstChildOfClass("UIScale")
            if sc then
                Tween(sc, { Scale = 0.9 }, 0.1)
            end
            task.delay(0.1, function()
                ov:Destroy()
            end)
        end
        local function openPanel(width, build)
            if popup.overlay then
                closePicker()
                return
            end
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 30,
                Parent = main,
            })
            popup.overlay = ov
            ov.MouseButton1Click:Connect(closePicker)
            local pop = New("Frame", {
                Name = "Popup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -14, 0, 58),
                Size = UDim2.fromOffset(width, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = pop })
            Tween(sc, { Scale = 1 }, 0.14)
            build(pop)
        end

        local function switchRow(parent, iconName, label, order, get, click)
            local btn = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 0.6,
                AutoButtonColor = false,
                Text = "",
                ZIndex = 32,
                LayoutOrder = order,
                Parent = parent,
            }, { Corner(6) })
            Icon(
                btn,
                iconName,
                14,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
            )
            Text(btn, label, { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 33 })
            local on0 = get()
            local track = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(34, 18),
                BackgroundColor3 = on0 and T.Accent or T.Off,
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = btn,
            }, { Corner(9) })
            local knob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = on0 and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = track,
            }, { Corner(7) })
            btn.MouseButton1Click:Connect(click)
            return function()
                if not track.Parent then
                    return
                end
                local on = get()
                Tween(track, { BackgroundColor3 = on and T.Accent or T.Off })
                Tween(knob, { Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
            end
        end

        popup.close = closePicker
        popup.open = openPanel
        popup.switchRow = switchRow

        scope.popup = popup
    end
end
