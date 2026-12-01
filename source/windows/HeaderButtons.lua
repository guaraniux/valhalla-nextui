-- Propósito: Construye los botones de temas, ocultación y cierre.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Tween = context.Tween
    local Icon = context.Icon
    return function(scope)
        local o = scope.o
        local win = scope.win
        local header = scope.header
        local openPicker = scope.openPicker
        local function control(iconName, x, cb)
            local b = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, x, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local ic = Icon(
                b,
                iconName,
                16,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
            )
            b.MouseEnter:Connect(function()
                Tween(b, { BackgroundTransparency = 0 })
                Tween(ic, { ImageColor3 = T.Text })
            end)
            b.MouseLeave:Connect(function()
                Tween(b, { BackgroundTransparency = 1 })
                Tween(ic, { ImageColor3 = T.Sub })
            end)
            b.MouseButton1Click:Connect(cb)
        end
        if o.ThemePicker ~= false then
            control("palette", -78, openPicker)
        end
        control("minus", -46, function()
            win:Toggle(false)
        end)
        control("x", -14, function()
            if NextUI:GetQuitSkip() then
                NextUI:Destroy()
                return
            end
            win:Dialog({
                Title = o.ExitDialog and o.ExitDialog.Title or NextUI:Message("ui.quitTitle", "Quit?"),
                Content = o.ExitDialog and o.ExitDialog.Content
                    or NextUI:Message("ui.quitContent", "Do you want to close the UI?"),
                Check = { Title = NextUI:Message("ui.dontAskAgain", "Don't ask again") },
                Buttons = {
                    {
                        Title = o.ExitDialog and o.ExitDialog.Confirm or NextUI:Message("ui.quitButton", "Quit"),
                        Primary = true,
                        Callback = function(skip)
                            if skip then
                                NextUI:SetQuitSkip(true)
                            end
                            NextUI:Destroy()
                        end,
                    },
                    { Title = o.ExitDialog and o.ExitDialog.Cancel or NextUI:Message("ui.cancelButton", "Cancel") },
                },
            })
        end)
    end
end
