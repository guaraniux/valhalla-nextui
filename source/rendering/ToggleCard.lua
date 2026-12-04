-- Propósito: Distribuye título, icono e interruptor con el formato de las tarjetas de información.
local InfoCard = require("rendering.InfoCard")

return function(context, frame, label, switch, icon, badge, options)
    local iconBox = InfoCard.icon(context, frame, icon)
    local caption
    if options.CaptionKey or options.Caption then
        caption = InfoCard.caption(context, frame, context.optionText(options, "Caption"))
    end
    if badge then
        badge.Name = "CardBadge"
        badge.AnchorPoint = Vector2.new(0, 0)
    end
    label.TextWrapped = true
    label.TextYAlignment = caption and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
    local alive, busy = true, false
    local function layout()
        if not alive or busy then
            return
        end
        busy = true
        local width = math.max(
            1,
            frame.AbsoluteSize.X / math.max(context.uiScaleOf(frame), 0.01)
                - 52
                - switch.Size.X.Offset
                + switch.Position.X.Offset
                - 10
        )
        local titleHeight = InfoCard.measure(context, label, width)
        local captionHeight = caption and InfoCard.measure(context, caption, width) or 0
        local contentHeight = titleHeight + (caption and captionHeight + 4 or badge and 19 or 0)
        local height = math.max(58, contentHeight + 20)
        frame.Size = UDim2.new(1, 0, 0, height)
        local columnHeight = frame.Parent.AbsoluteSize.Y / math.max(context.uiScaleOf(frame), 0.01)
        frame.Position = UDim2.fromOffset(0, math.max(0, (columnHeight - height) / 2))
        iconBox.Position = UDim2.fromOffset(10, (height - 32) / 2)
        if caption then
            InfoCard.placeText(caption, label, width, height, captionHeight, titleHeight)
        else
            local top = (height - contentHeight) / 2
            label.Position, label.Size = UDim2.fromOffset(52, top), UDim2.fromOffset(width, titleHeight)
            if badge then
                badge.Position = UDim2.fromOffset(52, top + titleHeight + 4)
            end
        end
        switch.AnchorPoint = Vector2.new(1, 0.5)
        switch.Position = UDim2.new(switch.Position.X.Scale, switch.Position.X.Offset, 0.5, 0)
        busy = false
    end
    local resize = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    local text = label:GetPropertyChangedSignal("Text"):Connect(layout)
    local captionText = caption and caption:GetPropertyChangedSignal("Text"):Connect(layout)
    local column = frame.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    frame.Destroying:Connect(function()
        alive = false
        resize:Disconnect()
        text:Disconnect()
        if captionText then
            captionText:Disconnect()
        end
        column:Disconnect()
    end)
    layout()
end
