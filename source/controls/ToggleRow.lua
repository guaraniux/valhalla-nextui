-- Propósito: Compone una fila de interruptores nativos con visibilidad compartida.
local InfoCard = require("rendering.InfoCard")
return function(context)
    function context.self:AddToggleRow(options)
        assert(type(options.Items) == "table" and #options.Items > 0, "ToggleRow requires items")
        for _, item in ipairs(options.Items) do
            assert(type(item) == "table", "ToggleRow items must be toggle options")
            assert(item.VisibleWhen == nil, "ToggleRow visibility belongs to the row")
        end
        local root = context.New("Frame", {
            Name = options.Name or "ToggleRow",
            Size = UDim2.new(1, 0, 0, 58),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local object = { Gui = root, Controls = {} }
        local count, gap = #options.Items, 8
        local function syncHeight()
            local height = 58
            for _, control in ipairs(object.Controls) do
                height = math.max(height, control.Gui.Size.Y.Offset)
            end
            if root.Size.Y.Offset ~= height then
                root.Size = UDim2.new(1, 0, 0, height)
            end
        end
        for index, item in ipairs(options.Items) do
            local column = options.Cards and InfoCard.create(context, root, "Column" .. index)
                or context.New(
                    "Frame",
                    { Name = "Column" .. index, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = root }
                )
            column.Position = UDim2.new((index - 1) / count, gap * (index - 1) / count, 0, 0)
            column.Size = UDim2.new(1 / count, -gap * (count - 1) / count, 1, 0)
            local container = { _ctx = context.self._ctx }
            context.Elements(container, function()
                return column
            end)
            local toggle = table.clone(item)
            toggle.WrapTitle, toggle.VisibleWhen = true, options.VisibleWhen
            toggle.Card = options.Cards == true or item.Card == true
            object.Controls[index] = container:AddToggle(toggle)
            object.Controls[index].Gui:GetPropertyChangedSignal("Size"):Connect(syncHeight)
        end
        syncHeight()
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(value)
            setVisible(value)
            for _, control in ipairs(self.Controls) do
                control:SetVisible(value)
            end
        end
        return object
    end
end
