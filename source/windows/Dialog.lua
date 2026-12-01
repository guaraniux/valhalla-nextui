-- Propósito: Compone el diálogo modal de una ventana.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Pad = context.Pad
    local List = context.List
    local Tween = context.Tween
    local Text = context.Text
    local Checkbox = context.Checkbox
    local safe = context.safe
    return function(win, main)
        function win:Dialog(d)
            d = context.localizeOptions(d)
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 50,
                Parent = main,
            })
            Tween(ov, { BackgroundTransparency = 0.4 }, 0.15)
            local card = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(340, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                Parent = ov,
            }, { Corner(6), Stroke("Border", 0), Pad(18, 16, 18, 16), List(10) })
            Text(
                card,
                TC(context.optionText(d, "Title", context.NextUI:Message("ui.dialog", "Dialog"))),
                { Size = UDim2.new(1, 0, 0, 22), Font = T.FontBold, TextSize = 16 }
            )
            Text(card, context.optionText(d, "Content", ""), {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextColor3 = "$Sub",
                TextYAlignment = Enum.TextYAlignment.Top,
            })
            local checked = false
            if d.Check then
                checked = d.Check.Value and true or false
                local crow = New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = card })
                local paintCheck = Checkbox({
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(18, 18),
                    BackgroundColor3 = "$Card",
                    Parent = crow,
                })
                Text(
                    crow,
                    TC(
                        context.optionText(
                            d.Check,
                            "Title",
                            context.NextUI:Message("ui.dontAskAgain", "Don't ask again")
                        )
                    ),
                    {
                        Position = UDim2.fromOffset(28, 0),
                        Size = UDim2.new(1, -28, 1, 0),
                        TextColor3 = "$Sub",
                    }
                )
                paintCheck(checked)
                New(
                    "TextButton",
                    { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = crow }
                ).MouseButton1Click:Connect(function()
                    checked = not checked
                    paintCheck(checked)
                end)
            end
            local btns = New("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Parent = card }, {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    Padding = UDim.new(0, 8),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })
            local function close()
                Tween(ov, { BackgroundTransparency = 1 }, 0.12)
                task.delay(0.12, function()
                    ov:Destroy()
                end)
            end
            for _, b in ipairs(d.Buttons or { { Title = context.NextUI:Message("ui.ok", "OK"), Primary = true } }) do
                local btn = New("TextButton", {
                    Size = UDim2.fromOffset(92, 32),
                    BackgroundColor3 = b.Primary and "$Accent" or "$Element",
                    AutoButtonColor = false,
                    Text = TC(context.optionText(b, "Title", context.NextUI:Message("ui.ok", "OK"))),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = b.Primary and "$OnAccent" or "$Text",
                    Parent = btns,
                }, { Corner(5), Stroke("Border", b.Primary and 1 or 0.3) })
                btn.MouseButton1Click:Connect(function()
                    close()
                    safe(b.Callback, checked)
                end)
            end
        end
    end
end
