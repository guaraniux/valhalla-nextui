-- Propósito: Compone controles nativos arbitrarios en columnas transparentes de alto compartido.
return function(context)
    function context.self:AddColumns(options)
        local count, gap = options.Columns or 2, options.Gap or 8
        assert(
            type(count) == "number" and count >= 1 and count <= 6 and count % 1 == 0,
            "Columns requires 1 to 6 columns"
        )
        assert(type(gap) == "number" and gap >= 0 and gap < math.huge, "Columns requires a finite nonnegative gap")
        local root = context.New("Frame", {
            Name = options.Name or "Columns",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local object, connections, alive = { Gui = root, Columns = {} }, {}, true
        local function layout()
            if not alive then
                return
            end
            local height = 0
            for _, column in ipairs(object.Columns) do
                height = math.max(height, column.Gui.AbsoluteSize.Y / math.max(context.uiScaleOf(root), 0.01))
            end
            height = math.ceil(height)
            if root.Size.Y.Offset ~= height then
                root.Size = UDim2.new(1, 0, 0, height)
            end
        end
        for index = 1, count do
            local column = context.New("Frame", {
                Name = "Column" .. index,
                Position = UDim2.new((index - 1) / count, gap * (index - 1) / count, 0, 0),
                Size = UDim2.new(1 / count, -gap * (count - 1) / count, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Parent = root,
            }, { context.List(options.Spacing or 6) })
            local container = { Gui = column, _ctx = context.self._ctx }
            context.Elements(container, function()
                return column
            end)
            object.Columns[index] = container
            connections[#connections + 1] = column:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
        end
        root.Destroying:Connect(function()
            alive = false
            for _, connection in ipairs(connections) do
                connection:Disconnect()
            end
            table.clear(connections)
        end)
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(value)
            setVisible(value)
        end
        layout()
        return object
    end
end
