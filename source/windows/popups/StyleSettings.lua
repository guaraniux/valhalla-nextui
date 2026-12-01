-- Propósito: Compone el panel nativo de estilos y atajos.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local Themes = context.Themes
    local ThemeOrder = context.ThemeOrder
    local New = context.New
    local Corner = context.Corner
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local win = scope.win
        local popup = scope.popup
        local openPanel, switchRow = popup.open, popup.switchRow
        local function openSettings()
            openPanel(350, function(pop)
                local title = Text(pop, NextUI:Message("ui.settingsTitle", "Settings"), {
                    Size = UDim2.new(1, 0, 0, 24),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    ZIndex = 32,
                })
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
                local items, slot = {}, 0
                for _, name in ipairs(ThemeOrder) do
                    local th = Themes[name]
                    if th then
                        slot = slot + 1
                        local item = New("TextButton", {
                            BackgroundColor3 = "$Hover",
                            BackgroundTransparency = NextUI.ThemeName == name and 0.35 or 1,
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
                            }, {
                                Corner(3),
                                New("UIStroke", { Color = th.Border, Thickness = 1 }),
                            })
                        end
                        Text(
                            item,
                            NextUI:Message("ui.themeNames." .. name, name),
                            { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -86, 1, 0), ZIndex = 33 }
                        )
                        local check = Icon(item, "check", 14, "Accent", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -10, 0.5, 0),
                            ZIndex = 33,
                            ImageTransparency = NextUI.ThemeName == name and 0 or 1,
                        })
                        items[name] = { btn = item, check = check }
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
                        end)
                    end
                end

                NextUI:_CustomPanel(pop.Parent, nil, items)

                local function paintThemes()
                    for name, it in pairs(items) do
                        local on = NextUI.ThemeName == name
                        Tween(it.btn, { BackgroundTransparency = on and 0.35 or 1 })
                        Tween(it.check, { ImageTransparency = on and 0 or 1 })
                    end
                end

                local paintAll
                local pGlass = switchRow(pop, "layers-intersect", NextUI:Message("ui.glass", "Glass"), 2, function()
                    return NextUI._glassEnabled
                end, function()
                    NextUI:SetGlass(not NextUI._glassEnabled)
                end)
                local pBlur = switchRow(pop, "droplet", NextUI:Message("ui.glassBlur", "Glass Blur"), 3, function()
                    return NextUI.GlassBlur ~= false
                end, function()
                    NextUI:SetGlassBlur(not (NextUI.GlassBlur ~= false))
                    paintAll()
                end)
                local pKeys = switchRow(pop, "keyboard", NextUI:Message("ui.keybindList", "Keybind List"), 4, function()
                    local k = NextUI.KeybindList
                    return k ~= nil and not k._dead and k.Visible
                end, function()
                    local k = NextUI.KeybindList
                    if k and not k._dead then
                        k:Toggle()
                    else
                        NextUI:CreateKeybindList()
                    end
                    paintAll()
                end)
                paintAll = function()
                    paintThemes()
                    pGlass()
                    pBlur()
                    pKeys()
                end
                NextUI._glassPaint = paintAll

                local dc = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 34),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.82,
                    AutoButtonColor = false,
                    Text = "",
                    ZIndex = 32,
                    LayoutOrder = 5,
                    Parent = pop,
                }, {
                    Corner(6),
                    New(
                        "UIStroke",
                        { Color = "$Accent", Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
                    ),
                })
                Icon(
                    dc,
                    "brand-discord",
                    14,
                    "Accent",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
                )
                Text(dc, NextUI:Message("ui.copyDiscordInvite", "Copy Discord Invite"), {
                    Position = UDim2.fromOffset(36, 0),
                    Size = UDim2.new(1, -48, 1, 0),
                    TextColor3 = "$Accent",
                    ZIndex = 33,
                })
                dc.MouseButton1Click:Connect(function()
                    local copy = setclipboard or toclipboard
                    if copy then
                        pcall(copy, "https://discord.gg/vzQ67zmmm")
                        NextUI:Success(
                            NextUI:Localize("copied", "Copied"),
                            NextUI:Localize("discordInviteCopied", "Discord invite copied to the clipboard.")
                        )
                    else
                        NextUI:Warning(
                            NextUI:Localize("notSupported", "Not supported"),
                            NextUI:Localize("noSetclipboard", "Your executor does not provide setclipboard.")
                        )
                    end
                end)
            end)
        end
        function win:OpenStyleSettings()
            openSettings()
        end
    end
end
