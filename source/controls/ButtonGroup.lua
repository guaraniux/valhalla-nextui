-- Propósito: Construye el control ButtonGroup.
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
    local safe = context.safe
    local self = context.self
    local getParent = context.getParent
    local index = context.index
    local register = context.register
    local bindVisibility = context.bindVisibility
    function self:AddButtonGroup(o)
        o = o or {}
        local values, valueIndexes = {}, {}
        for _, item in ipairs(o.Values or {}) do
            local value, title
            if type(item) == "table" then
                value = item.Value
                title = item.Title or item.Name or value
            else
                value, title = item, item
            end
            if value ~= nil then
                table.insert(values, {
                    Value = value,
                    Title = tostring(title or value),
                    TitleKey = type(item) == "table" and item.TitleKey or nil,
                    TitleValues = type(item) == "table" and item.TitleValues or nil,
                })
                valueIndexes[value] = #values
            end
        end
        if #values == 0 then
            error("[NextUI] AddButtonGroup requires at least one value", 2)
        end

        local title = o.Title or o.Name
        local holder = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = getParent(),
        }, { List(4) })
        local titleLabel
        if title and title ~= "" then
            titleLabel = Text(
                holder,
                TC(title),
                { Size = UDim2.new(1, 0, 0, 26), Font = T.FontBold, TextSize = 15, LayoutOrder = 1 }
            )
        end
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, tonumber(o.Height) or 38),
            BackgroundColor3 = "$Element",
            LayoutOrder = 2,
            Parent = holder,
        }, { Corner(6), Stroke("Border", 0.3), Pad(3, 3, 3, 3) })
        local slider = New("Frame", {
            Size = UDim2.new(1 / #values, 0, 1, 0),
            BackgroundColor3 = "$Hover",
            BorderSizePixel = 0,
            ZIndex = 1,
            Parent = f,
        }, { Corner(4) })
        local buttons = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 2,
            Parent = f,
        }, {
            New(
                "UIListLayout",
                { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }
            ),
        })
        local entries = {}
        local obj, selected = { Gui = holder }, nil
        local function isActive(value)
            return value == selected and (o.SelectionWhen == nil or NextUI.Flags[o.SelectionWhen] == true)
        end
        local function paint(instant)
            local selectedIndex = valueIndexes[selected]
            if not selectedIndex then
                return
            end
            local showSelection = o.SelectionWhen == nil or NextUI.Flags[o.SelectionWhen] == true
            slider.Visible = showSelection
            local position = UDim2.new((selectedIndex - 1) / #values, 0, 0, 0)
            if instant then
                slider.Position = position
            else
                Tween(slider, { Position = position }, 0.16)
            end
            for _, entry in ipairs(entries) do
                local active = isActive(entry.value)
                entry.icon.Visible = active and entry.icon.Image ~= ""
                entry.label.TextColor3 = active and T.Accent or (entry.hovered and T.Text or T.Sub)
            end
        end

        for index, item in ipairs(values) do
            local button = New("TextButton", {
                Size = UDim2.new(1 / #values, 0, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = index,
                ZIndex = 2,
                Parent = buttons,
            })
            local icon = Icon(button, o.Icon or "check", 12, "Accent", {
                Position = UDim2.new(0, 8, 0.5, -6),
                ZIndex = 3,
            })
            local label = Text(button, TC(context.optionText(item, "Title")), {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextSize = 12,
                Font = T.FontBold,
                TextColor3 = "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 3,
            })
            local entry = { value = item.Value, icon = icon, label = label, hovered = false }
            table.insert(entries, entry)
            button.MouseEnter:Connect(function()
                entry.hovered = true
                label.TextColor3 = isActive(entry.value) and T.Accent or T.Text
            end)
            button.MouseLeave:Connect(function()
                entry.hovered = false
                label.TextColor3 = isActive(entry.value) and T.Accent or T.Sub
            end)
            button.MouseButton1Click:Connect(function()
                obj:Set(item.Value)
            end)
        end

        local searchEntry = index(title, o.Description, holder, o.TitleKey and (o.Flag or o.TitleKey))
        local setVisible = bindVisibility(holder, o.VisibleWhen, searchEntry)
        function obj:Set(value, silent)
            if not valueIndexes[value] then
                return false
            end
            selected = value
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, value)
            end
            if not silent then
                safe(o.Callback, value)
            end
            return true
        end
        function obj:Get()
            return selected
        end
        function obj:SetTitle(title)
            local translatedTitle = o.TitleKey and tostring(title or "") or TC(tostring(title or ""))
            if not titleLabel then
                titleLabel = Text(
                    holder,
                    translatedTitle,
                    { Size = UDim2.new(1, 0, 0, 26), Font = T.FontBold, TextSize = 15, LayoutOrder = 1 }
                )
            else
                titleLabel.Text = translatedTitle
            end
            if searchEntry then
                searchEntry.title = translatedTitle
            end
        end
        function obj:SetVisible(visible)
            setVisible(visible)
        end
        context.bindOption(holder, o, "Title", function(title)
            obj:SetTitle(title)
        end)
        NextUI:_AddPaint(function()
            paint(true)
        end, f)
        if o.SelectionWhen then
            assert(type(o.SelectionWhen) == "string" and o.SelectionWhen ~= "", "SelectionWhen requires a flag")
            local disconnect = NextUI:On("FlagChanged", function(flag)
                if flag == o.SelectionWhen then
                    paint(true)
                end
            end)
            context.connect(holder.Destroying, disconnect)
        end
        local default = o.Default
        if default == nil then
            default = values[1].Value
        end
        register(o.Flag, obj, default)
        obj:Set(default, true)
        return obj
    end
end
