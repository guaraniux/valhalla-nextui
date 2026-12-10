-- Propósito: Compone la búsqueda y edición de favoritos de la ventana.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local uiScaleOf = context.uiScaleOf
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local Scroller = context.Scroller
    return function(scope)
        local win = scope.win
        local main = scope.main
        local popup = scope.popup
        local openPanel = popup.open
        local closePicker = popup.close
        local function favKey(e)
            local legacy = tostring(e.ctx.tabName) .. "|" .. tostring(e.ctx.section or "") .. "|" .. tostring(e.title)
            if not e.identity then
                return legacy
            end
            local key = "id|" .. tostring(e.ctx.tabId) .. "|" .. tostring(e.ctx.sectionId or "") .. "|" .. e.identity
            local migrated = false
            for _, previous in ipairs({ legacy, e.legacyFavoriteKey }) do
                if previous ~= key and NextUI.Favorites[previous] then
                    NextUI.Favorites[previous] = nil
                    NextUI.Favorites[key] = true
                    migrated = true
                end
            end
            if migrated then
                NextUI:SaveFavorites()
            end
            return key
        end

        local function openFavorites()
            openPanel(380, function(pop)
                local title = Text(pop, NextUI:Message("ui.favoritesTitle", "Favorites"), {
                    Size = UDim2.new(1, 0, 0, 24),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    ZIndex = 32,
                })
                Pad(8, 0, 0, 0).Parent = title
                local sbox = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 30),
                    BackgroundColor3 = "$Element",
                    LayoutOrder = 1,
                    ZIndex = 32,
                    Parent = pop,
                }, { Corner(6), Stroke("Border", 0.3) })
                Icon(
                    sbox,
                    "search",
                    14,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), ZIndex = 33 }
                )
                local input = New("TextBox", {
                    Position = UDim2.fromOffset(30, 0),
                    Size = UDim2.new(1, -38, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    PlaceholderText = NextUI:Message("ui.favoritesSearchPlaceholder", "Search to add favorites..."),
                    PlaceholderColor3 = "$Sub",
                    Font = T.Font,
                    TextSize = 12,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    ZIndex = 33,
                    Parent = sbox,
                })
                local wrap = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 250),
                    BackgroundTransparency = 1,
                    LayoutOrder = 2,
                    ZIndex = 32,
                    Parent = pop,
                })
                local list = New("ScrollingFrame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 32,
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.new(),
                    Parent = wrap,
                }, { List(4), Pad(0, 0, 8, 0) })
                Scroller(list)

                local function jumpTo(e)
                    if not e.frame.Parent or not context.isControlVisible(e.frame) then
                        return
                    end
                    closePicker()
                    e.ctx.tab:Select()
                    local changed = e.ctx.reveal and e.ctx.reveal()
                    task.delay(changed and 0.28 or 0.08, function()
                        local page = e.ctx.tab._page
                        if not page or not e.frame.Parent then
                            return
                        end
                        local y = (e.frame.AbsolutePosition.Y - page.AbsolutePosition.Y) / uiScaleOf(main)
                            + page.CanvasPosition.Y
                            - 24
                        page.CanvasPosition = Vector2.new(0, math.max(0, y))
                        local fl = New("Frame", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = "$Accent",
                            BackgroundTransparency = 0.7,
                            BorderSizePixel = 0,
                            ZIndex = 3,
                            Parent = e.frame,
                        }, { Corner(5) })
                        Tween(fl, { BackgroundTransparency = 1 }, 0.9)
                        task.delay(0.95, function()
                            fl:Destroy()
                        end)
                    end)
                end

                local function rebuild()
                    for _, c in ipairs(list:GetChildren()) do
                        if c:IsA("GuiObject") then
                            c:Destroy()
                        end
                    end
                    local q = input.Text:lower():match("^%s*(.-)%s*$")
                    local n = 0
                    for _, e in ipairs(NextUI._index) do
                        if
                            e.ctx.win == win
                            and e.frame.Parent
                            and e.visible ~= false
                            and context.isControlVisible(e.frame)
                        then
                            local key = favKey(e)
                            local fav = NextUI.Favorites[key] == true
                            local hay = (e.title .. " " .. tostring(e.desc or "")):lower()
                            local match = (q == "" and fav) or (q ~= "" and hay:find(q, 1, true) ~= nil)
                            if match and n < 60 then
                                n = n + 1
                                local b = New("TextButton", {
                                    Size = UDim2.new(1, 0, 0, 40),
                                    BackgroundColor3 = "$Element",
                                    AutoButtonColor = false,
                                    Text = "",
                                    ZIndex = 33,
                                    LayoutOrder = n,
                                    Parent = list,
                                }, { Corner(5), Stroke("Border", 0.3) })
                                Text(b, e.title, {
                                    Position = UDim2.fromOffset(12, 4),
                                    Size = UDim2.new(1, -50, 0, 18),
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    ZIndex = 34,
                                })
                                Text(b, TC(e.ctx.tabName) .. (e.ctx.section and (" > " .. TC(e.ctx.section)) or ""), {
                                    Position = UDim2.fromOffset(12, 22),
                                    Size = UDim2.new(1, -50, 0, 14),
                                    TextSize = 11,
                                    TextColor3 = "$Sub",
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    ZIndex = 34,
                                })
                                local star = New("TextButton", {
                                    AnchorPoint = Vector2.new(1, 0.5),
                                    Position = UDim2.new(1, -6, 0.5, 0),
                                    Size = UDim2.fromOffset(28, 28),
                                    BackgroundTransparency = 1,
                                    Text = "",
                                    ZIndex = 35,
                                    Parent = b,
                                })
                                Icon(star, "star", 16, fav and "Accent" or "Sub", {
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    ZIndex = 36,
                                    ImageTransparency = fav and 0 or 0.4,
                                })
                                star.MouseButton1Click:Connect(function()
                                    NextUI:ToggleFavorite(key)
                                    rebuild()
                                end)
                                b.MouseButton1Click:Connect(function()
                                    jumpTo(e)
                                end)
                            end
                        end
                    end
                    if n == 0 then
                        Text(
                            list,
                            q == ""
                                    and NextUI:Message(
                                        "ui.noFavorites",
                                        "No favorites yet. Search above and click the star to add one."
                                    )
                                or NextUI:Message("ui.noResults", "No results"),
                            {
                                Size = UDim2.new(1, 0, 0, 40),
                                TextWrapped = true,
                                TextColor3 = "$Sub",
                                TextSize = 12,
                                ZIndex = 33,
                            }
                        )
                    end
                end
                local disconnect = NextUI:On("LocalizationChanged", rebuild)
                context.connect(pop.Destroying, disconnect)
                context.connect(pop.Destroying, NextUI:On("VisibilityChanged", rebuild))
                input:GetPropertyChangedSignal("Text"):Connect(rebuild)
                rebuild()
            end)
        end
        function win:OpenFavorites()
            openFavorites()
        end
    end
end
