-- Propósito: Construye pestañas y subpestañas y delega las secciones.
local Geometry = require("rendering.ScrollGeometry")
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local glassAlpha = context.glassAlpha
    local uiScaleOf = context.uiScaleOf
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local textWidth = context.textWidth
    local Badge = context.Badge
    local connect = context.connect
    local attachTip = context.attachTip
    local Scroller = context.Scroller
    local Elements = context.Elements
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local collapseHooks = scope.collapseHooks
        local isCollapsed = scope.isCollapsed
        local side = scope.side
        local content = scope.content
        local nextOrder = scope.nextOrder
        local installSections = require("windows.navigation.Sections")(context)
        function win:AddTab(a, icon, parent)
            if type(a) == "table" then
                a = context.localizeOptions(a)
            end
            local name = type(a) == "table" and (a.Title or a.Name) or a
            if type(a) == "table" then
                icon = a.Icon
            end
            local tab = {}
            tab._name, tab._icon, tab._parent = name, icon, parent
            tab._badge = type(a) == "table" and a.Badge or nil
            tab._ctx = {
                win = win,
                tab = tab,
                tabId = (parent and (tostring(parent._ctx.tabId) .. ">") or "")
                    .. tostring(type(a) == "table" and a.TitleKey or name),
                tabName = parent and (tostring(parent._name) .. " > " .. tostring(name)) or name,
            }
            local btn = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 40),
                BackgroundColor3 = "$Element",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = nextOrder(),
                Visible = parent == nil,
                Parent = side,
            }, { Corner(5) })
            local pill = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(3, 0),
                BackgroundColor3 = "$Accent",
                BorderSizePixel = 0,
                Parent = btn,
            }, { Corner(2) })
            local label = Text(btn, TC(name), {
                Position = UDim2.fromOffset(icon and 44 or 16, 0),
                Size = UDim2.new(1, icon and -52 or -24, 1, 0),
                TextColor3 = T.Sub,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            attachTip(label, TC(name))
            local img
            if icon then
                img = Icon(
                    btn,
                    icon,
                    18,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0) }
                )
            end
            local tabBadge, tabBw = Badge(btn, type(a) == "table" and a.Badge or nil)
            if tabBadge then
                tabBadge.AnchorPoint = Vector2.new(1, 8 / 15)
                tabBadge.Position = UDim2.new(1, -10, 0.5, 0)
                label.Size = UDim2.new(1, (icon and -52 or -24) - (tabBw + 6), 1, 0)
            end

            local expandedPos, expandedSize = label.Position, label.Size
            local tipEntry = { label = btn, text = TC(name), cut = false }
            table.insert(NextUI._tips, tipEntry)
            local plainText = label.Text
            tab._titleText = plainText
            local firstChar = (TC(name):match("^" .. utf8.charpattern) or "?"):upper()
            local function applyCollapse(c)
                tipEntry.cut = c
                if tabBadge then
                    tabBadge.Visible = not c
                end
                if icon then
                    label.Text = plainText
                    label.Visible = not c
                    Tween(img, { Position = UDim2.new(0, c and 9 or 16, 0.5, 0) }, 0.2)
                else
                    label.Text = c and firstChar or plainText
                    label.TextXAlignment = c and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
                    label.Position = c and UDim2.fromOffset(0, 0) or expandedPos
                    label.Size = c and UDim2.fromScale(1, 1) or expandedSize
                end
            end
            table.insert(collapseHooks, applyCollapse)
            applyCollapse(isCollapsed())

            local page = New("ScrollingFrame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Visible = false,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = "$Accent",
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = content,
            }, { List(Geometry.pageGap), Pad(Geometry.left, Geometry.top, Geometry.right, Geometry.bottom) })
            tab._page = page
            tab._setPage = function(v)
                page.Visible = v
            end
            local SUBH = 42
            if parent then
                page.Position = UDim2.fromOffset(0, SUBH)
                page.Size = UDim2.new(1, 0, 1, -SUBH)
            end
            tab._sectionContexts = {}
            Scroller(page)
            local full = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = false,
                LayoutOrder = 1,
                Parent = page,
            }, { List(14) })
            local cols = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                Parent = page,
            }, {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 14),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Top,
                }),
            })
            local function column(idx)
                return New("Frame", {
                    Size = UDim2.new(0.5, -7, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = idx,
                    Parent = cols,
                }, { List(14) })
            end
            local colL, colR = column(1), column(2)
            local columnCards = {}
            local function hasVisibleCard(container)
                for _, child in ipairs(container:GetChildren()) do
                    if child:IsA("GuiObject") and child.Visible then
                        return true
                    end
                end
                return false
            end
            local function layoutColumns()
                local compact = o.Responsive ~= false and page.AbsoluteSize.X / math.max(uiScaleOf(main), 0.01) < 600
                local layout = cols:FindFirstChildOfClass("UIListLayout")
                layout.FillDirection = compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
                colL.Size = compact and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -7, 0, 0)
                colR.Size = colL.Size
                for _, entry in ipairs(columnCards) do
                    local target = compact and colL or entry.column
                    if entry.card.Parent ~= target then
                        entry.card.Parent = target
                    end
                end
                full.Visible = hasVisibleCard(full)
                colL.Visible, colR.Visible = hasVisibleCard(colL), hasVisibleCard(colR)
                cols.Visible = colL.Visible or colR.Visible
            end
            connect(page:GetPropertyChangedSignal("AbsoluteSize"), layoutColumns)
            layoutColumns()

            local selected = false
            local function paint()
                Tween(btn, { BackgroundTransparency = selected and glassAlpha("Element", 0) or 1 })
                Tween(pill, { Size = UDim2.fromOffset(3, selected and 22 or 0) })
                Tween(label, { TextColor3 = selected and T.Text or T.Sub })
                if img then
                    Tween(img, { ImageColor3 = selected and T.Accent or T.Sub })
                end
            end
            local subs, bar, strip, barItems = {}, nil, nil, {}
            local noMain = type(a) == "table" and a.MainTab == false
            tab._subs = subs
            -- Nota: Permite actualizar el nombre de pestaña al cambiar de idioma.
            function tab:SetTitle(title)
                name = tostring(title or "")
                tab._name = name
                tab._ctx.tabName = parent and (tostring(parent._name) .. " > " .. name) or name
                plainText = type(a) == "table" and a.TitleKey and name or TC(name)
                tab._titleText = plainText
                firstChar = (plainText:match("^" .. utf8.charpattern) or "?"):upper()
                applyCollapse(isCollapsed())
                tipEntry.text = plainText
                if tab._setStripTitle then
                    tab._setStripTitle(plainText)
                end
                for _, sub in ipairs(subs) do
                    sub._ctx.tabName = tostring(name) .. " > " .. tostring(sub._name)
                end
                for _, sectionContext in ipairs(tab._sectionContexts) do
                    sectionContext.tabName = tab._ctx.tabName
                end
                for _, sub in ipairs(subs) do
                    for _, sectionContext in ipairs(sub._sectionContexts) do
                        sectionContext.tabName = sub._ctx.tabName
                    end
                end
                if win._current == tab then
                    scope.setHeaderTitle(plainText)
                end
            end

            local function paintBar()
                for _, it in ipairs(barItems) do
                    local on = it.view == tab._view
                    Tween(it.label, { TextColor3 = on and T.Text or T.Sub })
                    if it.icon then
                        Tween(it.icon, { ImageColor3 = on and T.Accent or T.Sub })
                    end
                    Tween(it.line, { BackgroundTransparency = on and 0 or 1 })
                end
            end

            local function showView(view)
                if view ~= tab and not (view and view._parent == tab) then
                    view = nil
                end
                view = view or tab._view or tab
                if view == tab and noMain and subs[1] then
                    view = subs[1]
                end
                tab._view = view
                page.Visible = view == tab
                for _, s in ipairs(subs) do
                    s._setPage(s == view)
                end
                win._current = view
                scope.setHeaderTitle(view._titleText)
                paintBar()
            end

            if not parent then
                local function addBarItem(view, text, iconName, badge)
                    local tw = math.ceil(textWidth(text, fs(13), T.FontBold))
                    local b = New("TextButton", {
                        Size = UDim2.fromOffset(tw + 30, SUBH - 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = #barItems + 1,
                        Parent = strip,
                    })
                    local ic
                    if iconName then
                        ic = Icon(
                            b,
                            iconName,
                            16,
                            "Sub",
                            { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
                        )
                        if not ic.Visible then
                            ic:Destroy()
                            ic = nil
                        end
                    end
                    local x0 = ic and 38 or 14
                    local bd, bw = Badge(b, badge)
                    if bd then
                        bd.Position = UDim2.fromOffset(x0 + tw + 6, (SUBH - 1) / 2)
                    end
                    b.Size = UDim2.fromOffset(x0 + tw + 16 + (bw and (bw + 6) or 0), SUBH - 1)
                    local lbl = Text(b, text, {
                        Position = UDim2.fromOffset(x0, 0),
                        Size = UDim2.new(0, tw + 8, 1, 0),
                        Font = T.FontBold,
                        TextSize = 13,
                        TextColor3 = T.Sub,
                    })
                    local line = New("Frame", {
                        AnchorPoint = Vector2.new(0, 1),
                        Position = UDim2.new(0, 8, 1, 0),
                        Size = UDim2.new(1, -16, 0, 2),
                        BackgroundColor3 = "$Accent",
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Parent = b,
                    }, { Corner(1) })
                    b.MouseEnter:Connect(function()
                        if tab._view ~= view then
                            Tween(lbl, { TextColor3 = T.Text }, 0.1)
                        end
                    end)
                    b.MouseLeave:Connect(function()
                        if tab._view ~= view then
                            Tween(lbl, { TextColor3 = T.Sub }, 0.1)
                        end
                    end)
                    b.MouseButton1Click:Connect(function()
                        NextUI._toggleDrop(nil)
                        tab:Select(view)
                    end)
                    table.insert(barItems, { view = view, btn = b, label = lbl, icon = ic, line = line })
                    return function(title)
                        lbl.Text = tostring(title or "")
                        local width = math.ceil(textWidth(lbl.Text, fs(13), T.FontBold))
                        lbl.Size = UDim2.new(0, width + 8, 1, 0)
                        b.Size = UDim2.fromOffset(x0 + width + 16 + (bw and (bw + 6) or 0), SUBH - 1)
                        if bd then
                            bd.Position = UDim2.fromOffset(x0 + width + 6, (SUBH - 1) / 2)
                        end
                    end
                end

                function tab:AddSubTab(sa, sicon)
                    if not bar then
                        bar = New("Frame", {
                            Name = "SubTabs",
                            Size = UDim2.new(1, 0, 0, SUBH),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            Visible = selected,
                            ZIndex = 2,
                            Parent = content,
                        })
                        New("Frame", {
                            AnchorPoint = Vector2.new(0, 1),
                            Position = UDim2.fromScale(0, 1),
                            Size = UDim2.new(1, 0, 0, 1),
                            BackgroundColor3 = "$Border",
                            BackgroundTransparency = 0.3,
                            BorderSizePixel = 0,
                            Parent = bar,
                        })
                        strip = New("ScrollingFrame", {
                            Size = UDim2.new(1, 0, 1, -1),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            ScrollBarThickness = 0,
                            ScrollingDirection = Enum.ScrollingDirection.X,
                            AutomaticCanvasSize = Enum.AutomaticSize.X,
                            CanvasSize = UDim2.new(),
                            Parent = bar,
                        }, {
                            New("UIListLayout", {
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 2),
                                SortOrder = Enum.SortOrder.LayoutOrder,
                            }),
                            Pad(12, 0, 12, 0),
                        })
                        page.Position = UDim2.fromOffset(0, SUBH)
                        page.Size = UDim2.new(1, 0, 1, -SUBH)
                        NextUI:_AddPaint(paintBar, bar)
                        if not noMain then
                            local mainOptions = type(a) == "table" and a or {}
                            local updateMain = addBarItem(
                                tab,
                                TC(mainOptions.MainName or "Main"),
                                type(a) == "table" and a.MainIcon or nil
                            )
                            NextUI:BindLocalization(bar, function()
                                local text = NextUI:ResolveText(
                                    context.optionText(mainOptions, "MainName", NextUI:Localize("mainTab", "Main"))
                                )
                                updateMain(mainOptions.MainNameKey and text or TC(text))
                            end)
                        end
                    end
                    local sub = win:AddTab(sa, sicon, tab)
                    table.insert(subs, sub)
                    sub._setStripTitle = addBarItem(sub, sub._titleText, sub._icon, sub._badge)
                    if selected then
                        showView(tab._view)
                    else
                        paintBar()
                    end
                    return sub
                end

                function tab:Select(view)
                    if win._clearSearch then
                        win._clearSearch()
                    end
                    for _, t in ipairs(win.Tabs) do
                        if t ~= tab then
                            t._set(false)
                        end
                    end
                    selected = true
                    if bar then
                        bar.Visible = true
                    end
                    showView(view)
                    paint()
                end
                function tab:SelectMain()
                    tab:Select(tab)
                end
                tab._set = function(v)
                    selected = v and true or false
                    if bar then
                        bar.Visible = selected
                    end
                    if not selected then
                        page.Visible = false
                        for _, s in ipairs(subs) do
                            s._setPage(false)
                        end
                    end
                    paint()
                end
            else
                function tab:Select()
                    parent:Select(tab)
                end
                tab._set = function() end
            end

            btn.MouseButton1Click:Connect(function()
                NextUI._toggleDrop(nil)
                tab:Select()
            end)
            NextUI:_AddPaint(paint, btn)

            local createCard = installSections({
                tab = tab,
                win = win,
                full = full,
                colL = colL,
                colR = colR,
                columnCards = columnCards,
                layoutColumns = layoutColumns,
            })
            local default
            Elements(tab, function()
                if not default then
                    default = createCard({ Side = "Full" })
                end
                return default.Body
            end)

            function tab:AddSection(a2, ic)
                local co = type(a2) == "table" and a2 or { Title = a2, Icon = ic }
                return createCard(co)
            end

            if type(a) == "table" then
                context.bindOption(btn, a, "Title", function(title)
                    tab:SetTitle(title)
                end)
            end
            if parent then
                return tab
            end
            table.insert(win.Tabs, tab)
            if #win.Tabs == 1 then
                tab:Select()
            end
            return tab
        end
    end
end
