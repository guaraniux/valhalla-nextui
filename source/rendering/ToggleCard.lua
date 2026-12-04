-- Propósito: Distribuye título, icono e interruptor con el formato de las tarjetas de información.
local InfoCard = require("rendering.InfoCard")

return function(context, frame, label, switch, icon)
    local badge = InfoCard.icon(context, frame, icon)
    label.TextSize, label.TextWrapped = 11, true
    label.TextYAlignment = Enum.TextYAlignment.Top
    local alive, busy = true, false
    local function layout()
        if not alive or busy then
            return
        end
        busy = true
        local width = math.max(1, frame.AbsoluteSize.X / math.max(context.uiScaleOf(frame), 0.01) - 62)
        local bounds =
            context.TextService:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(width, 100000))
        local titleHeight = math.max(11, math.ceil(bounds.Y))
        local height = math.max(58, titleHeight + 4 + switch.Size.Y.Offset + 20)
        local top = (height - titleHeight - 4 - switch.Size.Y.Offset) / 2
        frame.Size = UDim2.new(1, 0, 0, height)
        local columnHeight = frame.Parent.AbsoluteSize.Y / math.max(context.uiScaleOf(frame), 0.01)
        frame.Position = UDim2.fromOffset(0, math.max(0, (columnHeight - height) / 2))
        badge.Position = UDim2.fromOffset(10, (height - 32) / 2)
        label.Position, label.Size = UDim2.fromOffset(52, top), UDim2.fromOffset(width, titleHeight)
        switch.AnchorPoint = Vector2.new(0, 0)
        switch.Position = UDim2.fromOffset(52, top + titleHeight + 4)
        busy = false
    end
    local resize = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    local text = label:GetPropertyChangedSignal("Text"):Connect(layout)
    local column = frame.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    frame.Destroying:Connect(function()
        alive = false
        resize:Disconnect()
        text:Disconnect()
        column:Disconnect()
    end)
    layout()
end
