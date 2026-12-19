-- Propósito: Construye el control Dropdown.
local Geometry = require("rendering.ScrollGeometry")
local SelectionCard = require("rendering.SelectionCard")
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
    local safe = context.safe
    local Scroller = context.Scroller
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddDropdown(o)
        local values, multi = o.Values or {}, o.Multi == true
        local valueLabels = o.ValueLabels or {}
        local cards, valueImages = o.Style == "Cards", o.ValueImages or {}
        local valueDetails = o.ValueDetails or {}
        assert(not cards or not multi, "Card dropdowns require a single selection")
        local function display(value)
            return NextUI:ResolveText(valueLabels[value] or value)
        end
        local h = cards and 80 or hgt(o)
        local f = row(h)
        local caption, setTitle = head(f, o, 126, h)
        local boxStroke = Stroke("Border", 0.3)
        local box = New("Frame", right(f, 112, 26, { BackgroundColor3 = "$Element" }), { Corner(4), boxStroke })
        local shown = Text(box, "", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -26, 1, 0),
            TextSize = 11,
            TextColor3 = "$Sub",
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local arrow = Icon(
            box,
            "chevron-down",
            12,
            "Sub",
            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0) }
        )
        local preview
        if cards then
            f.ClipsDescendants = false
            f.BorderSizePixel = 0
            preview = SelectionCard.create(context, f, o.PlaceholderIcon, caption)
            box:Destroy()
            box, boxStroke, shown = preview.Gui, preview.Border, preview.Label
            arrow = Icon(box, "chevron-down", 16, "Sub", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
            })
        end

        local win = (self._ctx and self._ctx.win) or NextUI.Windows[#NextUI.Windows]
        local obj, sel, cur, items = { Gui = f }, {}, nil, {}
        function obj:SetTitle(title)
            setTitle(title)
        end
        local popup, open = nil, false
        local ROW, MAXV = 28, 6
        local padding, searchSpace = cards and Geometry.left or 6, cards and 36 or 32

        local function useSearch()
            if o.Search ~= nil then
                return o.Search == true
            end
            return #values >= 8
        end
        local function columns(width)
            return cards and width >= 360 and 2 or 1
        end
        local function popHeight(n, withSearch, width)
            if cards then
                return Geometry.top
                    + Geometry.bottom
                    + (withSearch and searchSpace or 0)
                    + math.max(1, math.min(3, math.ceil(n / columns(width)))) * 80
                    - 8
                    + 2
            end
            return 12 + (withSearch and 32 or 0) + math.max(1, math.min(n, MAXV)) * ROW
        end
        local function result()
            if not multi then
                return cur
            end
            local t = {}
            for _, v in ipairs(values) do
                if sel[v] then
                    table.insert(t, v)
                end
            end
            return t
        end
        local function paint()
            for v, it in pairs(items) do
                it.label.Text = display(v)
                local on = multi and sel[v] or (cur == v)
                Tween(it.btn, { BackgroundColor3 = on and T.Hover or T.Element })
                Tween(it.label, { TextColor3 = on and T.Accent or T.Text })
                if it.card then
                    it.card:SetDetails(valueDetails[v])
                    it.card:SetSelected(on)
                    it.card:Layout()
                else
                    Tween(it.mark, { ImageTransparency = on and 0 or 1 })
                end
            end
            if multi then
                local r = result()
                local labels = {}
                for _, value in ipairs(r) do
                    labels[#labels + 1] = display(value)
                end
                shown.Text = #labels > 0 and table.concat(labels, ", ") or NextUI:Localize("none", "None")
            else
                shown.Text = cur and display(cur) or NextUI:Localize("none", "None")
            end
            if preview then
                preview:SetImage(cur and valueImages[cur])
                preview:SetDetails(cur and valueDetails[cur])
                preview:Layout()
            end
        end
        local function fire(silent)
            if o.Flag then
                NextUI:SetFlag(o.Flag, result())
            end
            if not silent then
                safe(o.Callback, result())
            end
        end

        local function close()
            if not open then
                return
            end
            open = false
            Tween(arrow, { Rotation = 0 })
            Tween(boxStroke, { Color = T.Border, Transparency = 0.3 })
            local p = popup
            popup, items = nil, {}
            if p then
                p.catcher:Destroy()
                Tween(p.group, { GroupTransparency = 1 }, 0.1)
                Tween(p.scale, { Scale = 0.96 }, 0.1)
                Tween(p.shadow, { GroupTransparency = 1 }, 0.1)
                task.delay(0.12, function()
                    p.holder:Destroy()
                end)
            end
            paint()
            safe(o.OnClose)
        end
        local function choose(v)
            if obj:IsLocked() or not open then
                return
            end
            if multi then
                sel[v] = not sel[v] or nil
            else
                cur = v
            end
            paint()
            fire()
            if not multi then
                close()
            end
        end

        local function openPop()
            if obj:IsLocked() then
                return
            end
            local main, sc = win and win._main, win and win._scale
            if not main then
                return
            end
            open = true
            local k = sc.Scale
            local rel = (box.AbsolutePosition - main.AbsolutePosition) / k
            local bw, bh = box.AbsoluteSize.X / k, box.AbsoluteSize.Y / k
            local mainW, mainH = main.AbsoluteSize.X / k, main.AbsoluteSize.Y / k
            local withSearch = useSearch()
            local popW = cards and math.min(math.max(bw, 360), mainW - 16) or math.max(bw, 170)
            local popH = popHeight(#values, withSearch, popW)
            if cards then
                popH = math.min(popH, math.max(1, mainH - 16))
            end
            local below = rel.Y + bh + 4
            local flip = below + popH > mainH - 28 and rel.Y - 4 - popH > 8
            local px = math.clamp(rel.X + bw, math.min(popW + 8, mainW - 8), mainW - 8)
            local py = flip and (rel.Y - 4) or below
            if cards then
                py = math.clamp(flip and py - popH or py, 8, math.max(8, mainH - 8 - popH))
            end

            local catcher = New("TextButton", {
                Name = "DropCatcher",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 39,
                Parent = main,
            })
            local holder = New("Frame", {
                Name = "DropPopup",
                AnchorPoint = Vector2.new(1, not cards and flip and 1 or 0),
                Position = UDim2.fromOffset(px, py),
                Size = UDim2.fromOffset(popW, popH),
                BackgroundTransparency = 1,
                ZIndex = 40,
                Parent = main,
            })
            local pscale = New("UIScale", { Scale = 0.96, Parent = holder })
            local shadow = New("CanvasGroup", {
                Name = "Shadow",
                Position = UDim2.fromOffset(-16, -10),
                Size = UDim2.new(1, 32, 1, 32),
                BackgroundTransparency = 1,
                GroupTransparency = 1,
                ZIndex = 40,
                Parent = holder,
            })
            for n = 1, 6 do
                local inset = (n - 1) * 3
                New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
                    BackgroundColor3 = Color3.new(0, 0, 0),
                    BackgroundTransparency = 0.92,
                    BorderSizePixel = 0,
                    ZIndex = 40,
                    Parent = shadow,
                }, { New("UICorner", { CornerRadius = UDim.new(0, 6 + (7 - n) * 3) }) })
            end
            local group = New("CanvasGroup", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Card",
                BorderSizePixel = 0,
                GlassKey = "Popup",
                GroupTransparency = 1,
                ZIndex = 41,
                Parent = holder,
            }, { Corner(6), Stroke("Border", 0) })

            local searchBox
            if withSearch then
                local sbox = New("Frame", {
                    Position = UDim2.fromOffset(padding, cards and Geometry.top or padding),
                    Size = UDim2.new(1, cards and 0 or -padding * 2, 0, 28),
                    BackgroundColor3 = "$Element",
                    Parent = group,
                }, { Corner(4), Stroke("Border", 0.3) })
                Icon(
                    sbox,
                    "search",
                    12,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) }
                )
                searchBox = New("TextBox", {
                    Position = UDim2.fromOffset(26, 0),
                    Size = UDim2.new(1, -32, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    PlaceholderText = context.optionText(
                        o,
                        "Placeholder",
                        NextUI:Message("ui.searchPlaceholder", "Search...")
                    ),
                    PlaceholderColor3 = "$Sub",
                    Font = T.Font,
                    TextSize = 11,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    Parent = sbox,
                })
            end
            local listY = (cards and Geometry.top or padding) + (withSearch and searchSpace or 0)
            local list = New("ScrollingFrame", {
                Position = UDim2.fromOffset(cards and 0 or padding, listY),
                Size = UDim2.new(1, cards and 0 or -padding * 2, 0, popH - listY - padding),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutomaticCanvasSize = cards and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = group,
            }, cards and {} or { List(2), Pad(0, 0, 8, 0) })
            Scroller(list)

            local newItems, order = {}, {}
            for idx, v in ipairs(values) do
                local card = cards and SelectionCard.create(context, list, o.PlaceholderIcon)
                local b = card and card.Gui
                    or New("TextButton", {
                        Size = UDim2.new(1, 0, 0, 26),
                        BackgroundColor3 = "$Element",
                        AutoButtonColor = false,
                        Text = "",
                        LayoutOrder = idx,
                        Parent = list,
                    }, { Corner(4) })
                local lbl = card and card.Label
                    or Text(b, display(v), {
                        Position = UDim2.fromOffset(10, 0),
                        Size = UDim2.new(1, -34, 1, 0),
                        TextSize = 12,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                local mark = not cards
                    and Icon(b, "check", 14, "Accent", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -8, 0.5, 0),
                        ImageTransparency = 1,
                    })
                local button = b
                if card then
                    card:SetImage(valueImages[v])
                    button = New("TextButton", {
                        Name = "Select",
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 5,
                        Parent = b,
                    })
                end
                local it = { btn = b, label = lbl, mark = mark, value = v, card = card }
                newItems[v] = it
                table.insert(order, it)
                b.MouseEnter:Connect(function()
                    local on = multi and sel[v] or (cur == v)
                    if not on then
                        Tween(b, { BackgroundColor3 = T.Element:Lerp(T.Hover, 0.6) }, 0.08)
                    end
                end)
                b.MouseLeave:Connect(function()
                    local on = multi and sel[v] or (cur == v)
                    Tween(b, { BackgroundColor3 = on and T.Hover or T.Element }, 0.08)
                end)
                button.MouseButton1Click:Connect(function()
                    choose(v)
                end)
            end
            local empty = Text(
                list,
                #values == 0 and NextUI:Message("ui.noItems", "No items")
                    or NextUI:Message("ui.noMatches", "No matches"),
                {
                    Size = UDim2.new(1, 0, 0, 26),
                    TextColor3 = "$Sub",
                    TextSize = 12,
                    LayoutOrder = 99999,
                    Visible = #values == 0,
                }
            )
            Pad(10, 0, 0, 0).Parent = empty

            local function applyFilter(q)
                q = q:lower():match("^%s*(.-)%s*$")
                local n = 0
                local cols = columns(popW)
                for _, it in ipairs(order) do
                    local show = q == ""
                        or display(it.value):lower():find(q, 1, true) ~= nil
                        or tostring(it.value):lower():find(q, 1, true) ~= nil
                    it.btn.Visible = show
                    if show then
                        if cards then
                            local x, width = Geometry.cell(popW, n + 1, cols, Geometry.left, Geometry.right)
                            it.btn.Size = UDim2.fromOffset(width, 72)
                            it.btn.Position = UDim2.fromOffset(x, 1 + math.floor(n / cols) * 80)
                            it.card:Layout()
                        end
                        n = n + 1
                    end
                end
                empty.Visible = n == 0
                list.CanvasPosition = Vector2.zero
                local newH = popHeight(n, withSearch, popW)
                if cards then
                    newH = math.min(newH, math.max(1, mainH - 16))
                    list.CanvasSize = UDim2.fromOffset(0, math.max(26, math.ceil(n / columns(popW)) * 80 - 8 + 2))
                    holder.Position = UDim2.fromOffset(
                        px,
                        math.clamp(flip and rel.Y - 4 - newH or below, 8, math.max(8, mainH - 8 - newH))
                    )
                end
                Tween(holder, { Size = UDim2.fromOffset(popW, newH) }, 0.12)
                Tween(list, { Size = UDim2.new(1, cards and 0 or -padding * 2, 0, newH - listY - padding) }, 0.12)
            end
            if cards then
                applyFilter("")
            end
            if searchBox then
                searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                    applyFilter(searchBox.Text)
                end)
                searchBox.FocusLost:Connect(function(enter)
                    if not enter then
                        return
                    end
                    for _, it in ipairs(order) do
                        if it.btn.Visible then
                            choose(it.value)
                            break
                        end
                    end
                end)
            end

            popup = { holder = holder, catcher = catcher, group = group, scale = pscale, shadow = shadow }
            items = newItems
            paint()
            catcher.MouseButton1Click:Connect(close)
            Tween(group, { GroupTransparency = 0 }, 0.14)
            Tween(pscale, { Scale = 1 }, 0.14)
            Tween(shadow, { GroupTransparency = 0 }, 0.14)
            Tween(arrow, { Rotation = 180 })
            Tween(boxStroke, { Color = T.Accent, Transparency = 0 })
            if searchBox then
                task.defer(function()
                    if searchBox.Parent then
                        searchBox:CaptureFocus()
                    end
                end)
            end
        end

        local function toggle(force)
            local want
            if force == nil then
                want = not open
            else
                want = force
            end
            if want == open then
                return open
            end
            if want then
                openPop()
            else
                close()
            end
            return open
        end
        NextUI._drops[f] = toggle

        function obj:IsOpen()
            return open
        end

        function obj:Set(v, silent)
            sel, cur = {}, nil
            if multi then
                for _, x in ipairs(type(v) == "table" and v or {}) do
                    sel[x] = true
                end
            else
                cur = v
            end
            paint()
            fire(silent)
        end
        function obj:Get()
            return result()
        end
        function obj:SetValueLabels(labels)
            valueLabels = labels or {}
            close()
            paint()
        end
        function obj:SetValueImages(images)
            valueImages = images or {}
            close()
            paint()
        end
        function obj:SetValueDetails(details)
            valueDetails = details or {}
            close()
            paint()
        end
        function obj:Refresh(newValues)
            values, sel, cur = newValues or {}, {}, nil
            close()
            paint()
            fire(true)
        end

        New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
            function()
                NextUI._toggleDrop(f)
            end
        )
        NextUI:BindLocalization(f, paint)
        NextUI:_AddPaint(paint, f)
        paint()
        register(o.Flag, obj, multi and {} or nil)
        if o.Default ~= nil then
            obj:Set(o.Default, true)
        end
        lockable(f, o, obj)
        f.Destroying:Connect(function()
            NextUI._drops[f] = nil
            if popup then
                popup.catcher:Destroy()
                popup.holder:Destroy()
                popup = nil
            end
        end)
        return obj
    end
end
