-- Propósito: Compone el selector de temas y el control de vidrio.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local Themes = context.Themes
    local ThemeOrder = context.ThemeOrder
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
        local popup = scope.popup
        local closePicker = popup.close
        local function openPicker()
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
                Size = UDim2.fromOffset(350, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = pop })
            Tween(sc, { Scale = 1 }, 0.14)
            local title = Text(
                pop,
                NextUI:Message("ui.themeTitle", "Theme"),
                { Size = UDim2.new(1, 0, 0, 24), Font = T.FontBold, TextSize = 12, TextColor3 = "$Sub", ZIndex = 32 }
            )
            Pad(8, 0, 0, 0).Parent = title
            local grid = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = pop,
            }, {
                New("UIGridLayout", {
                    CellSize = UDim2.new(0.5, -2, 0, 34),
                    CellPadding = UDim2.fromOffset(4, 4),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })
            local slot = 0
            for _, name in ipairs(ThemeOrder) do
                local th = Themes[name]
                if th then
                    local active = NextUI.ThemeName == name
                    slot = slot + 1
                    local item = New("TextButton", {
                        BackgroundColor3 = "$Hover",
                        BackgroundTransparency = active and 0.35 or 1,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 32,
                        LayoutOrder = slot,
                        Parent = grid,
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
                        { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -86, 1, 0), ZIndex = 33 }
                    )
                    if active then
                        Icon(
                            item,
                            "check",
                            14,
                            "Accent",
                            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 33 }
                        )
                    end
                    item.MouseEnter:Connect(function()
                        if not active then
                            Tween(item, { BackgroundTransparency = 0.6 })
                        end
                    end)
                    item.MouseLeave:Connect(function()
                        if not active then
                            Tween(item, { BackgroundTransparency = 1 })
                        end
                    end)
                    item.MouseButton1Click:Connect(function()
                        NextUI:SetTheme(name)
                        closePicker()
                    end)
                end
            end

            NextUI:_CustomPanel(ov, closePicker, {})

            local glassRow = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 0.6,
                AutoButtonColor = false,
                Text = "",
                ZIndex = 32,
                LayoutOrder = 2,
                Parent = pop,
            }, { Corner(6) })
            Icon(
                glassRow,
                "layers-intersect",
                14,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
            )
            Text(
                glassRow,
                NextUI:Message("ui.glass", "Glass"),
                { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 33 }
            )
            local gTrack = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(34, 18),
                BackgroundColor3 = NextUI._glassEnabled and T.Accent or T.Off,
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = glassRow,
            }, { Corner(9) })
            local gKnob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = NextUI._glassEnabled and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = gTrack,
            }, { Corner(7) })
            NextUI._glassPaint = function()
                if not gTrack.Parent then
                    return
                end
                Tween(gTrack, { BackgroundColor3 = NextUI._glassEnabled and T.Accent or T.Off })
                Tween(
                    gKnob,
                    { Position = NextUI._glassEnabled and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }
                )
            end
            glassRow.MouseButton1Click:Connect(function()
                NextUI:SetGlass(not NextUI._glassEnabled)
            end)
        end

        scope.openPicker = openPicker
    end
end
