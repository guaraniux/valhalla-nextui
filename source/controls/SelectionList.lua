-- Propósito: Ofrece selección visual y prioridades editables sin conocer políticas de la aplicación.
local SelectionCard = require("rendering.SelectionCard")
local InfoCard = require("rendering.InfoCard")
local Geometry = require("rendering.ScrollGeometry")
return function(context)
    local ui, New = context.NextUI, context.New
    local function create(options, priority)
        assert(
            options.DetailsPosition == nil or options.DetailsPosition == "Above" or options.DetailsPosition == "Below",
            "DetailsPosition must be Above or Below"
        )
        local root = New("Frame", {
            Name = priority and "PriorityList" or "ChoiceCards",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local tiles = not priority and options.Layout == "Tiles"
        local imageAspectRatio = tiles and options.ImageAspectRatio
        if imageAspectRatio then
            assert(
                type(imageAspectRatio) == "number" and imageAspectRatio > 0 and imageAspectRatio < math.huge,
                "ImageAspectRatio must be a positive finite number"
            )
        end
        local compact = options.Compact == true and not tiles
        local fixedColumns = not priority and options.Columns
        if fixedColumns then
            assert(
                type(fixedColumns) == "number" and fixedColumns >= 1 and fixedColumns <= 6 and fixedColumns % 1 == 0,
                "Columns must be an integer between one and six"
            )
        end
        local height = tiles and 136 or compact and 48 or 80
        local items, byId, rows = {}, {}, {}
        local selected, preferences = "", { order = {}, excluded = {} }
        local displayOrder
        local reorderable = options.Reorderable ~= false
        local object, alive, busy = { Gui = root }, true, false
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(visible)
            setVisible(visible)
        end
        local function normalize(value)
            value = type(value) == "table" and value or {}
            local result, known = { order = {}, excluded = {} }, {}
            for _, id in ipairs(type(value.order) == "table" and value.order or {}) do
                if type(id) == "string" and not known[id] then
                    table.insert(result.order, id)
                    known[id] = true
                end
            end
            for _, item in ipairs(items) do
                if not known[item.Id] then
                    table.insert(result.order, item.Id)
                    known[item.Id] = true
                end
            end
            for id, excluded in pairs(type(value.excluded) == "table" and value.excluded or {}) do
                if type(id) == "string" and excluded == true then
                    result.excluded[id] = true
                end
            end
            return result
        end
        function object:Get()
            return priority and { order = table.clone(preferences.order), excluded = table.clone(preferences.excluded) }
                or selected
        end
        local function fire(silent)
            if options.Flag then
                ui:SetFlag(options.Flag, object:Get())
            end
            if not silent and not ui._applyingConfig then
                context.safe(options.Callback, object:Get())
            end
        end
        local function layout()
            if not alive or busy then
                return
            end
            busy = true
            local order = priority and (displayOrder or preferences.order) or {}
            if not priority then
                for _, item in ipairs(items) do
                    table.insert(order, item.Id)
                end
            end
            local count = 0
            for _, id in ipairs(order) do
                if byId[id] then
                    count += 1
                end
            end
            local width = root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01)
            local columns = priority and 1
                or fixedColumns and math.max(1, math.min(count, fixedColumns))
                or compact and 1
                or math.max(1, math.min(count, 3, math.floor((width + 8) / 172)))
            local rowHeight = height
            local index = 0
            for _, id in ipairs(order) do
                local item, record = byId[id], rows[id]
                if item and record then
                    index += 1
                    local excluded = preferences.excluded[id] == true
                    record.card.Label.Text = ui:ResolveText(context.optionText(item, "Title", id))
                    record.caption.Text = priority
                            and (excluded and ui:Localize("excluded", "Excluded") or tostring(index))
                        or ui:ResolveText(context.optionText(item, "Details", ""))
                    if priority and options.ShowDetails then
                        local details = ui:ResolveText(context.optionText(item, "Details", ""))
                        if details ~= "" then
                            record.caption.Text ..= " · " .. details
                        end
                    end
                    record.card.Label.TextColor3 = excluded and priority and context.T.Sub or context.T.Text
                    record.card:SetImage(item.Image)
                    record.card:SetBadge(item.Badge)
                    record.card:SetSelected(not priority and (selected == id or item.Highlighted == true))
                    record.card:SetDimmed(item.Dimmed == true)
                    if record.mark then
                        record.mark.ImageTransparency = excluded and 1 or 0
                    end
                    local x, cellWidth = Geometry.cell(width, index, columns)
                    if not priority and index == count and (count - 1) % columns == 0 then
                        cellWidth = width
                    end
                    record.layout = { index = index, x = x, width = cellWidth }
                    if tiles then
                        rowHeight = math.max(rowHeight, record.card:MinimumHeight(cellWidth))
                    end
                end
            end
            local stride = rowHeight + Geometry.gap
            for _, record in pairs(rows) do
                local geometry = record.layout
                if geometry then
                    record.card.Gui.Position =
                        UDim2.fromOffset(geometry.x, math.floor((geometry.index - 1) / columns) * stride)
                    record.card.Gui.Size = UDim2.fromOffset(geometry.width, rowHeight)
                    record.card:Layout()
                end
            end
            root.Size = UDim2.new(1, 0, 0, math.max(0, math.ceil(count / columns) * stride - 8))
            root.Visible = count > 0
            busy = false
        end
        function object:Set(value, silent)
            if not alive then
                return false
            end
            if priority then
                preferences = normalize(value)
            else
                selected = type(value) == "string" and value or ""
            end
            layout()
            fire(silent)
        end
        function object:SetDisplayOrder(value)
            if not alive or not priority then
                return false
            end
            if value == nil then
                displayOrder = nil
            else
                local nextOrder, seen = {}, {}
                for _, id in ipairs(value) do
                    if type(id) == "string" and byId[id] and not seen[id] then
                        table.insert(nextOrder, id)
                        seen[id] = true
                    end
                end
                for _, id in ipairs(preferences.order) do
                    if byId[id] and not seen[id] then
                        table.insert(nextOrder, id)
                        seen[id] = true
                    end
                end
                displayOrder = nextOrder
            end
            layout()
            return true
        end
        local function button(record, id, name, offset, icon, callback)
            local control = New("TextButton", {
                Name = name,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -offset, 0.5, 0),
                Size = UDim2.fromOffset(26, 26),
                BackgroundColor3 = "$Hover",
                Text = "",
                AutoButtonColor = false,
                Parent = record.card.Gui,
            }, { context.Corner(4) })
            local mark = context.Icon(
                control,
                icon,
                14,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
            )
            if name == "MoveUp" then
                mark.Rotation = 180
            end
            control.MouseButton1Click:Connect(function()
                if not options.ReadOnly and not object:IsLocked() and byId[id] then
                    callback()
                end
            end)
            return mark
        end
        function object:SetItems(value)
            if not alive then
                return false
            end
            local nextItems, nextById = {}, {}
            for _, item in ipairs(value or {}) do
                assert(
                    type(item.Id) == "string" and item.Id ~= "" and not nextById[item.Id],
                    "Selection lists require unique IDs"
                )
                table.insert(nextItems, item)
                nextById[item.Id] = item
                local id = item.Id
                if not rows[id] then
                    local caption = InfoCard.caption(context, root, "", "SelectionDetails")
                    local record = {
                        caption = caption,
                        card = SelectionCard.create(
                            context,
                            root,
                            options.PlaceholderIcon,
                            caption,
                            priority and (reorderable and 112 or 48) or 10,
                            compact,
                            tiles,
                            imageAspectRatio,
                            options.DetailsPosition
                        ),
                    }
                    rows[id] = record
                    if priority then
                        local function move(delta)
                            local nextValue = object:Get()
                            local index = table.find(nextValue.order, id)
                            if index and index + delta >= 1 and index + delta <= #nextValue.order then
                                table.remove(nextValue.order, index)
                                table.insert(nextValue.order, index + delta, id)
                                object:Set(nextValue)
                            end
                        end
                        if reorderable then
                            button(record, id, "MoveUp", 74, "chevron-down", function()
                                move(-1)
                            end)
                            button(record, id, "MoveDown", 42, "chevron-down", function()
                                move(1)
                            end)
                        end
                        record.mark = button(record, id, "Include", 10, "check", function()
                            local nextValue = object:Get()
                            nextValue.excluded[id] = not nextValue.excluded[id] or nil
                            object:Set(nextValue)
                        end)
                    else
                        local select = New("TextButton", {
                            Name = "Select",
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            Parent = record.card.Gui,
                        })
                        select.MouseButton1Click:Connect(function()
                            if not options.ReadOnly and not object:IsLocked() and byId[id] and not byId[id].Locked then
                                object:Set(id)
                            end
                        end)
                    end
                end
            end
            for id, record in pairs(rows) do
                if not nextById[id] then
                    record.card.Gui:Destroy()
                    rows[id] = nil
                end
            end
            items, byId = nextItems, nextById
            if priority then
                local previous = table.concat(preferences.order, "\0")
                preferences = normalize(preferences)
                if previous ~= table.concat(preferences.order, "\0") then
                    fire(true)
                end
            end
            layout()
        end
        context.lockable(root, options, object)
        object:SetItems(options.Items)
        context.register(options.Flag, object, options.Default)
        object:Set(options.Default, true)
        local resize = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
        root.Destroying:Connect(function()
            alive = false
            resize:Disconnect()
        end)
        ui:BindLocalization(root, layout)
        ui:_AddPaint(layout, root)
        function object:Destroy()
            root:Destroy()
        end
        return object
    end
    function context.self:AddChoiceCards(options)
        return create(options, false)
    end
    function context.self:AddPriorityList(options)
        return create(options, true)
    end
end
