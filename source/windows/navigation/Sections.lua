-- Propósito: Construye tarjetas, secciones y su estado colapsable.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local resolveIcon = context.resolveIcon
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local Badge = context.Badge
    local attachBadge = context.attachBadge
    local safe = context.safe
    local Switch = context.Switch
    local Elements = context.Elements
    return function(scope)
        local tab = scope.tab
        local win = scope.win
        local full = scope.full
        local colL = scope.colL
        local colR = scope.colR
        local columnCards = scope.columnCards
        local layoutColumns = scope.layoutColumns
        local counter = 0
        local function createCard(co)
            co = context.localizeOptions(co)
            local contentSpacing = co.ContentSpacing == nil and 6 or co.ContentSpacing
            assert(
                type(contentSpacing) == "number" and contentSpacing >= 0 and contentSpacing < math.huge,
                "ContentSpacing must be a nonnegative finite number"
            )
            local target
            if co.Side == "Full" then
                target = full
                full.Visible = true
            elseif co.Side == "Left" then
                target = colL
            elseif co.Side == "Right" then
                target = colR
            else
                counter = counter + 1
                target = counter % 2 == 1 and colL or colR
            end
            local card = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                Parent = target,
            }, { Corner(6), Stroke("Border", 0), List(0) })
            if target ~= full then
                card.LayoutOrder = #columnCards + 1
                table.insert(columnCards, { card = card, column = target })
                layoutColumns()
            end
            local sec = { Gui = card }
            local setVisible = context.bindVisibility(card, co.VisibleWhen, nil, layoutColumns)
            function sec:SetVisible(visible)
                setVisible(visible)
            end
            layoutColumns()
            sec._ctx = {
                win = win,
                tab = tab,
                tabName = tab._ctx.tabName,
                section = co.Title,
                sectionId = co.TitleKey or co.Title,
                tabId = tab._ctx.tabId,
            }
            table.insert(tab._sectionContexts, sec._ctx)
            local header2, divider
            local secLabel
            local collapsible = (co.Title and co.Collapsible) and true or false
            local collapseKey = collapsible
                    and (co.CollapseFlag or ("section:" .. tostring(co.TitleKey and tab._ctx.tabId or tab._ctx.tabName) .. ":" .. tostring(
                        co.TitleKey or co.Title
                    )))
                or nil
            local arrow, setCollapsed
            if co.Title then
                header2 = New(
                    "Frame",
                    { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card }
                )
                local hasIcon = resolveIcon(co.Icon) ~= nil
                if hasIcon then
                    Icon(
                        header2,
                        co.Icon,
                        16,
                        "Accent",
                        { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
                    )
                end
                local secBadge, secBw = Badge(header2, co.Badge)
                secLabel = Text(header2, TC(co.Title), {
                    Position = UDim2.fromOffset(hasIcon and 40 or 14, 0),
                    Size = UDim2.new(
                        1,
                        -((hasIcon and 100 or 76) + (collapsible and 26 or 0) + (secBw and (secBw + 6) or 0)),
                        1,
                        0
                    ),
                    Font = T.FontBold,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                attachBadge(secLabel, secBadge, hasIcon and 40 or 14, 23)
                divider = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = "$Border",
                    BackgroundTransparency = 0.2,
                    BorderSizePixel = 0,
                    LayoutOrder = 2,
                    Parent = card,
                })
                if collapsible then
                    arrow = Icon(header2, "chevron-down", 14, "Sub", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, co.Toggle and -66 or -14, 0.5, 0),
                        ZIndex = 2,
                    })
                    local hit = New("TextButton", {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        Parent = header2,
                    })
                    hit.MouseEnter:Connect(function()
                        Tween(arrow, { ImageColor3 = T.Text })
                    end)
                    hit.MouseLeave:Connect(function()
                        Tween(arrow, { ImageColor3 = T.Sub })
                    end)
                    hit.MouseButton1Click:Connect(function()
                        setCollapsed(not NextUI.Flags[collapseKey])
                    end)
                end
            end
            local collapsed = false
            local wrap = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                BackgroundTransparency = 1,
                ClipsDescendants = collapsible,
                LayoutOrder = 3,
                Parent = card,
            })
            local body = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Parent = wrap,
            }, { List(contentSpacing), Pad(16, 12, 16, 14) })
            local function sync()
                wrap.Size = UDim2.new(1, 0, 0, collapsed and 0 or body.AbsoluteSize.Y)
            end
            body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
            sync()
            local overlay = New("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Card",
                BackgroundTransparency = 0.4,
                BorderSizePixel = 0,
                Active = true,
                Visible = false,
                ZIndex = 5,
                Parent = wrap,
            })
            sec.Body = body
            if collapsible then
                function setCollapsed(v, instant)
                    v = v and true or false
                    local changed = v ~= collapsed
                    collapsed = v
                    NextUI:SetFlag(collapseKey, v)
                    local h = v and 0 or body.AbsoluteSize.Y
                    local rot = v and -90 or 0
                    if instant then
                        wrap.Size = UDim2.new(1, 0, 0, h)
                        arrow.Rotation = rot
                        divider.Visible = not v
                    else
                        if not v then
                            divider.Visible = true
                        end
                        Tween(wrap, { Size = UDim2.new(1, 0, 0, h) }, 0.2)
                        Tween(arrow, { Rotation = rot }, 0.2)
                        if v then
                            task.delay(0.2, function()
                                if collapsed then
                                    divider.Visible = false
                                end
                            end)
                        end
                        if changed then
                            safe(co.OnCollapse, v)
                        end
                    end
                    return changed
                end
                function sec:SetCollapsed(v)
                    setCollapsed(v)
                end
                function sec:Collapse()
                    setCollapsed(true)
                end
                function sec:Expand()
                    setCollapsed(false)
                end
                function sec:ToggleCollapsed()
                    setCollapsed(not collapsed)
                end
                function sec:IsCollapsed()
                    return collapsed
                end
                NextUI.Options[collapseKey] = {
                    Set = function(_, v)
                        setCollapsed(v)
                    end,
                    Get = function()
                        return collapsed
                    end,
                }
                sec._ctx.reveal = function()
                    if collapsed then
                        setCollapsed(false)
                        return true
                    end
                    return false
                end
                setCollapsed(co.Collapsed == true, true)
            end
            if co.Title and co.Toggle then
                local paintSw = Switch({
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -14, 0.5, 0),
                    Size = UDim2.fromOffset(38, 20),
                    BackgroundColor3 = "$Off",
                    Parent = header2,
                })
                local state = false
                local function paint2()
                    paintSw(state)
                    overlay.Visible = co.Dim == true and not state
                end
                function sec:Set(v, silent)
                    state = v and true or false
                    paint2()
                    if co.Flag then
                        NextUI:SetFlag(co.Flag, state)
                    end
                    if not silent then
                        safe(co.Callback, state)
                    end
                end
                function sec:Get()
                    return state
                end
                New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(collapsible and 58 or 70, 46),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = 3,
                    Parent = header2,
                }).MouseButton1Click:Connect(function()
                    sec:Set(not state)
                end)
                NextUI:_AddPaint(paint2, header2)
                if co.Flag then
                    NextUI:SetFlag(co.Flag, false)
                    NextUI.Options[co.Flag] = sec
                end
                sec:Set(co.Default or false, true)
            end
            function sec:SetTitle(title)
                local translatedTitle = tostring(title or "")
                if secLabel then
                    secLabel.Text = co.TitleKey and translatedTitle or TC(translatedTitle)
                end
                sec._ctx.section = translatedTitle
            end
            Elements(sec, function()
                return body
            end)
            context.bindOption(card, co, "Title", function(title)
                sec:SetTitle(title)
            end)
            return sec
        end

        return createCard
    end
end
