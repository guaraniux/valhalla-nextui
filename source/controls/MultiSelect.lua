-- Propósito: Construye el control MultiSelect.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local textWidth = context.textWidth
    local safe = context.safe
    local Scroller = context.Scroller
    local lockable = context.lockable
    local self = context.self
    local getParent = context.getParent
    local hgt = context.hgt
    local head = context.head
    local register = context.register
    function self:AddMultiSelect(o)
        local values = o.Values or {}
        local limit = o.Limit
        local base = hgt(o)
        local outer = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = getParent(),
        })
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = outer,
        }, { List(6) })
        local top = New("Frame", {
            Size = UDim2.new(1, 0, 0, base),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            LayoutOrder = 1,
            Parent = f,
        })
        head(top, o, 4, base)
        local box = New("Frame", {
            Size = UDim2.new(1, 0, 0, 36),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "$Element",
            LayoutOrder = 2,
            Parent = f,
        }, { Corner(5), Stroke("Border", 0.3), Pad(8, 5, 8, 5) })
        local boxBtn = New("TextButton", {
            Position = UDim2.fromOffset(-8, -5),
            Size = UDim2.new(1, 16, 1, 10),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 1,
            Parent = box,
        })
        local placeholder =
            Text(box, context.optionText(o, "Placeholder", NextUI:Message("ui.selectPlaceholder", "Select...")), {
                Size = UDim2.new(1, -24, 0, 26),
                TextColor3 = "$Sub",
                TextSize = 12,
                ZIndex = 2,
            })
        local arrow = Icon(box, "chevron-down", 12, "Sub", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 7),
            ZIndex = 2,
        })
        local chipHost = New("Frame", {
            Size = UDim2.new(1, -22, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 2,
            Parent = box,
        }, {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Wraps = true,
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        })
        local listWrap = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Visible = false,
            LayoutOrder = 3,
            Parent = f,
        })
        local list = New("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = "$Accent",
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Parent = listWrap,
        }, { List(2) })
        Scroller(list)

        local sel, items, chips, paintAll, fire = {}, {}, {}, nil, nil
        local open = false
        local function listH()
            return math.min(#values * 28, 140)
        end
        local function toggle(force)
            if force == nil then
                open = not open
            else
                open = force
            end
            Tween(arrow, { Rotation = open and 180 or 0 })
            if open then
                listWrap.Visible = true
                Tween(listWrap, { Size = UDim2.new(1, 0, 0, listH()) }, 0.18)
            else
                Tween(listWrap, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
                task.delay(0.18, function()
                    if not open then
                        listWrap.Visible = false
                    end
                end)
            end
            return open
        end
        NextUI._drops[f] = toggle

        local function count()
            local n = 0
            for _ in pairs(sel) do
                n = n + 1
            end
            return n
        end
        local function result()
            local t = {}
            for _, v in ipairs(values) do
                if sel[v] then
                    table.insert(t, v)
                end
            end
            return t
        end
        local function chip(v)
            local label = tostring(v)
            local w = math.min(math.ceil(textWidth(label, fs(11), T.Font)) + 34, 200)
            local slot =
                New("Frame", { Size = UDim2.fromOffset(w + 6, 26), BackgroundTransparency = 1, Parent = chipHost })
            local c = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(1, -6, 0, 22),
                BackgroundColor3 = "$Accent",
                BackgroundTransparency = 0.82,
                Parent = slot,
            }, {
                Corner(11),
                New(
                    "UIStroke",
                    { Color = "$Accent", Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
                ),
            })
            Text(c, label, {
                Position = UDim2.fromOffset(10, 0),
                Size = UDim2.new(1, -30, 1, 0),
                TextSize = 11,
                TextColor3 = "$Accent",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            Icon(c, "x", 10, "Accent", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
            New("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromOffset(24, 22),
                BackgroundTransparency = 1,
                Text = "",
                Parent = c,
            }).MouseButton1Click:Connect(function()
                sel[v] = nil
                paintAll()
                fire()
            end)
            return slot
        end
        paintAll = function()
            for _, c in ipairs(chips) do
                c:Destroy()
            end
            chips = {}
            for i, v in ipairs(values) do
                if sel[v] then
                    local c = chip(v)
                    c.LayoutOrder = i
                    table.insert(chips, c)
                end
            end
            placeholder.Visible = #chips == 0
            for v, it in pairs(items) do
                local on = sel[v] == true
                Tween(
                    it.btn,
                    { BackgroundColor3 = on and T.Hover or T.Element, TextColor3 = on and T.Accent or T.Text }
                )
                Tween(it.mark, { ImageTransparency = on and 0 or 1 })
            end
        end
        fire = function(silent)
            local r = result()
            if o.Flag then
                NextUI:SetFlag(o.Flag, r)
            end
            if not silent then
                safe(o.Callback, r)
            end
        end
        local function build()
            for _, it in pairs(items) do
                it.btn:Destroy()
            end
            items = {}
            for i, v in ipairs(values) do
                local b = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundColor3 = "$Element",
                    AutoButtonColor = false,
                    Text = "  " .. tostring(v),
                    Font = T.Font,
                    TextSize = 12,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = i,
                    Parent = list,
                }, { Corner(4) })
                local mark = Icon(b, "check", 14, "Accent", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    ImageTransparency = 1,
                })
                b.MouseButton1Click:Connect(function()
                    if sel[v] then
                        sel[v] = nil
                    else
                        if limit and count() >= limit then
                            return
                        end
                        sel[v] = true
                    end
                    paintAll()
                    fire()
                end)
                items[v] = { btn = b, mark = mark }
            end
        end

        local obj = {}
        function obj:Set(v, silent)
            sel = {}
            for _, x in ipairs(type(v) == "table" and v or {}) do
                sel[x] = true
            end
            paintAll()
            fire(silent)
        end
        function obj:Get()
            return result()
        end
        function obj:Refresh(newValues)
            values, sel = newValues or {}, {}
            build()
            paintAll()
            toggle(false)
            fire(true)
        end

        boxBtn.MouseButton1Click:Connect(function()
            NextUI._toggleDrop(f)
        end)
        NextUI:_AddPaint(paintAll, f)
        register(o.Flag, obj, {})
        build()
        if o.Default ~= nil then
            obj:Set(o.Default, true)
        else
            paintAll()
        end
        lockable(outer, o, obj, f)
        return obj
    end
end
