-- Propósito: Compone controles con las herramientas de su contenedor.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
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
    local isPress = context.isPress
    local attachTip = context.attachTip
    local inside = context.inside
    local safe = context.safe
    local bindVisibility = context.bindVisibility

    local function Elements(self, getParent)
        local function hgt(o)
            return (o.Description and o.Description ~= "") and 58 or 40
        end

        local function row(h)
            return New("Frame", {
                Size = UDim2.new(1, 0, 0, h),
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                Parent = getParent(),
            })
        end

        local function index(title, desc, frame, identity)
            local ctx = self._ctx
            if ctx and title and title ~= "" then
                local translatedTitle = NextUI:ResolveText(TC(title))
                local entry = {
                    title = translatedTitle,
                    desc = desc and NextUI:ResolveText(desc),
                    frame = frame,
                    ctx = ctx,
                    identity = identity,
                }
                entry.legacyFavoriteKey = tostring(ctx.tabName)
                    .. "|"
                    .. tostring(ctx.section or "")
                    .. "|"
                    .. translatedTitle
                if (type(title) == "table" and title.__nextUIText) or (type(desc) == "table" and desc.__nextUIText) then
                    entry.identity = entry.identity or (type(title) == "table" and title.key or nil)
                    NextUI:BindLocalization(frame, function()
                        entry.title = NextUI:ResolveText(TC(title))
                        entry.desc = desc and NextUI:ResolveText(desc)
                    end)
                end
                table.insert(NextUI._index, entry)
                return entry
            end
            return nil
        end

        local function head(f, o, rpad, h, static)
            local d = h > 40 and (not o.WrapTitle or (o.Description and o.Description ~= ""))
            local hasIcon = o.Icon and context.resolveIcon(o.Icon) ~= nil
            local inset = hasIcon and 22 or 0
            if hasIcon then
                Icon(f, o.Icon, 16, "Sub", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.fromOffset(0, o.WrapTitle and not d and h / 2 or 20),
                })
            end
            local badge, bw = Badge(f, o.BadgeKey and NextUI:Message(o.BadgeKey, o.Badge, o.BadgeValues) or o.Badge)
            local label = Text(f, TC(o.Title or o.Name or ""), {
                Position = UDim2.fromOffset(inset, d and 6 or 0),
                Size = UDim2.new(1, -(inset + rpad + (bw and (bw + 6) or 0)), 0, d and 28 or o.WrapTitle and h or 40),
                TextColor3 = static and T.Sub or "$Sub",
                TextTruncate = o.WrapTitle and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
                TextWrapped = o.WrapTitle == true,
            })
            local tipEntry = attachTip(label, TC(o.Title or o.Name or ""))
            if not o.Card then
                attachBadge(label, badge, inset, 20)
                if badge then
                    local changed = badge:GetPropertyChangedSignal("Size"):Connect(function()
                        label.Size = UDim2.new(
                            1,
                            -(inset + rpad + badge.Size.X.Offset + 6),
                            0,
                            d and 28 or o.WrapTitle and h or 40
                        )
                    end)
                    f.Destroying:Connect(function()
                        changed:Disconnect()
                    end)
                end
            end
            local searchEntry = index(o.Title or o.Name, o.Description, f, o.TitleKey and (o.Flag or o.TitleKey))
            local setVisible = bindVisibility(f, o.VisibleWhen, searchEntry)
            context.bindOption(f, o, "Title", function(title)
                label.Text = title
                tipEntry.text = title
                if searchEntry then
                    searchEntry.title = title
                end
            end)
            context.bindOption(f, o, "Description", function(description)
                if searchEntry then
                    searchEntry.desc = description
                end
            end)
            if d then
                attachTip(
                    Text(f, context.optionText(o, "Description"), {
                        Position = UDim2.fromOffset(0, 36),
                        Size = UDim2.new(1, -rpad, 0, 14),
                        TextSize = 11,
                        TextColor3 = "$Sub",
                        TextTransparency = 0.35,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }),
                    context.optionText(o, "Description"),
                    true
                )
            end
            return label,
                function(title)
                    local translatedTitle = TC(title or "")
                    label.Text = translatedTitle
                    tipEntry.text = translatedTitle
                    if searchEntry then
                        searchEntry.title = translatedTitle
                    end
                end,
                searchEntry,
                setVisible,
                badge
        end

        local function right(f, w, ht, props)
            local p = {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -4, 0, 20),
                Size = UDim2.fromOffset(w, ht),
                Parent = f,
            }
            for k, v in pairs(props or {}) do
                p[k] = v
            end
            return p
        end

        local function register(flag, obj, value)
            if flag then
                NextUI:SetFlag(flag, value)
                NextUI.Options[flag] = obj
            end
        end

        local function inlinePopup(f, width)
            local api = { open = false }
            local menu = {}
            local holder = New("Frame", {
                Name = "InlinePopup",
                Size = UDim2.fromOffset(width, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                Visible = false,
                Active = true,
                ZIndex = 31,
                Parent = f,
            }, { Corner(6), Stroke("Border", 0), Pad(8, 8, 8, 8), List(6) })
            local pscale = New("UIScale", { Scale = 1, Parent = holder })
            menu._inline = true
            Elements(menu, function()
                return holder
            end)
            api.Menu, api.Holder = menu, holder

            local conns, catcher = {}, nil
            local function close()
                if not api.open then
                    return
                end
                api.open = false
                for _, c in ipairs(conns) do
                    c:Disconnect()
                end
                conns = {}
                NextUI._toggleDrop(nil)
                if catcher then
                    catcher:Destroy()
                    catcher = nil
                end
                Tween(pscale, { Scale = 0.96 }, 0.1)
                task.delay(0.1, function()
                    if not api.open then
                        holder.Visible = false
                        holder.Parent = f
                    end
                end)
                if api.onToggle then
                    api.onToggle(false)
                end
            end
            api.close = close

            function api.toggle(anchor)
                if api.open then
                    close()
                    return
                end
                local root = f
                while root.Parent and not root.Parent:IsA("ScreenGui") do
                    root = root.Parent
                end
                local sc = root:FindFirstChildOfClass("UIScale")
                if not (root.Parent and sc) then
                    return
                end
                NextUI._toggleDrop(nil)
                api.open = true
                holder.Parent = root
                pscale.Scale = 0.96
                holder.Visible = true
                catcher = New("TextButton", {
                    Name = "InlineCatcher",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.new(0, 0, 0),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 30,
                    Parent = root,
                })
                Tween(catcher, { BackgroundTransparency = 0.4 }, 0.15)
                catcher.InputBegan:Connect(function(i)
                    if not isPress(i) then
                        return
                    end
                    if inside(holder, Vector2.new(i.Position.X, i.Position.Y)) then
                        return
                    end
                    close()
                end)

                local function place()
                    if not api.open then
                        return
                    end
                    holder.AnchorPoint = Vector2.new(0.5, 0.5)
                    holder.Position = UDim2.fromScale(0.5, 0.5)
                end
                table.insert(
                    conns,
                    root:GetPropertyChangedSignal("Visible"):Connect(function()
                        if not root.Visible then
                            close()
                        end
                    end)
                )
                place()
                task.defer(place)
                Tween(pscale, { Scale = 1 }, 0.14)
                if api.onToggle then
                    api.onToggle(true)
                end
            end
            return api
        end

        local function inlineExtras(f, o, obj, boxW)
            local slot = 0
            local function button(bg)
                local rightX = 4 + boxW + 8 + slot * 28
                slot = slot + 1
                return New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -rightX, 0, 20),
                    Size = UDim2.fromOffset(22, 22),
                    BackgroundColor3 = bg or "$Element",
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 2,
                    Parent = f,
                }, { Corner(5), Stroke("Border", 0.3) })
            end

            if o.Options ~= nil then
                local pop = inlinePopup(f, tonumber(o.OptionsWidth) or 340)
                Text(
                    pop.Holder,
                    TC(o.OptionsTitle or NextUI:Message("ui.options", ((o.Title or o.Name or "Options") .. " Options"))),
                    {
                        Size = UDim2.new(1, 0, 0, 20),
                        Font = T.FontBold,
                        TextSize = 12,
                        TextColor3 = "$Sub",
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }
                )
                if type(o.Options) == "function" then
                    safe(o.Options, pop.Menu)
                elseif type(o.Options) == "table" then
                    for _, e in ipairs(o.Options) do
                        local kind = e.Type or "Toggle"
                        local fn = pop.Menu["Add" .. kind]
                        if fn then
                            fn(pop.Menu, e)
                        else
                            warn('[NextUI] Unknown options element type "' .. tostring(kind) .. '"')
                        end
                    end
                end

                local b = button()
                local mark = Icon(
                    b,
                    "settings",
                    14,
                    "Sub",
                    { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }
                )
                if not mark.Visible then
                    mark:Destroy()
                    mark = Text(b, "...", {
                        Size = UDim2.fromScale(1, 1),
                        TextXAlignment = Enum.TextXAlignment.Center,
                        Font = T.FontBold,
                        TextColor3 = "$Sub",
                        ZIndex = 3,
                    })
                end
                local prop = mark:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
                local isOpen, hover = false, false
                local function paint()
                    Tween(b, { BackgroundColor3 = (hover or isOpen) and T.Hover or T.Element }, 0.1)
                    Tween(mark, { [prop] = isOpen and T.Accent or (hover and T.Text or T.Sub) }, 0.1)
                end
                b.MouseEnter:Connect(function()
                    hover = true
                    paint()
                end)
                b.MouseLeave:Connect(function()
                    hover = false
                    paint()
                end)
                pop.onToggle = function(v)
                    isOpen = v
                    hover = false
                    paint()
                end
                b.MouseButton1Click:Connect(function()
                    pop.toggle(b)
                end)
                NextUI:_AddPaint(paint, f)
                obj.Menu = pop.Menu
            end

            if o.Color ~= nil then
                local cs = type(o.Color) == "table" and o.Color
                    or { Default = typeof(o.Color) == "Color3" and o.Color or nil }
                local pop = inlinePopup(f, tonumber(cs.Width) or 260)
                local sw = button(cs.Default or T.Accent)
                local picker = pop.Menu:AddColorPicker({
                    TitleKey = not cs.Title and "ui.color" or nil,
                    Title = cs.Title or "Color",
                    Flag = cs.Flag,
                    Default = cs.Default,
                    DefaultAlpha = cs.DefaultAlpha,
                    Popup = false,
                    Rainbow = cs.Rainbow,
                    RainbowSpeed = cs.RainbowSpeed,
                    RainbowCallback = cs.RainbowCallback,
                    Callback = function(c, a)
                        sw.BackgroundColor3 = c
                        safe(cs.Callback, c, a)
                    end,
                })
                sw.BackgroundColor3 = picker:Get()
                sw.MouseButton1Click:Connect(function()
                    pop.toggle(sw)
                    if pop.open then
                        picker:Expand(true)
                    end
                end)
                obj.ColorPicker = picker
            end
        end

        local container = setmetatable({}, { __index = context })
        container.self = self
        container.getParent = getParent
        container.hgt = hgt
        container.row = row
        container.index = index
        container.head = head
        container.right = right
        container.register = register
        container.inlinePopup = inlinePopup
        container.inlineExtras = inlineExtras
        container.Elements = Elements
        require("controls.Title")(container)
        require("controls.Divider")(container)
        require("controls.ButtonGroup")(container)
        require("controls.Label")(container)
        require("controls.Paragraph")(container)
        require("controls.Button")(container)
        require("controls.Toggle")(container)
        require("controls.ToggleRow")(container)
        require("controls.Columns")(container)
        require("controls.Slider")(container)
        require("controls.NumberInput")(container)
        require("controls.Dropdown")(container)
        require("controls.Textbox")(container)
        require("controls.Keybind")(container)
        require("controls.ColorPicker")(container)
        require("controls.ColorPickerOld")(container)
        require("controls.RangeSlider")(container)
        require("controls.MultiSelect")(container)
        require("controls.Progress")(container)
        require("controls.Image")(container)
        require("controls.InfoGrid")(container)
        require("controls.SelectionList")(container)
        require("controls.Tabs")(container)
        require("controls.ConfigManager")(container)
        for name, constructor in pairs(self) do
            if name:sub(1, 3) == "Add" and type(constructor) == "function" then
                self[name] = function(target, options, ...)
                    return constructor(target, context.localizeOptions(options), ...)
                end
            end
        end
    end

    context.Elements = Elements
end
