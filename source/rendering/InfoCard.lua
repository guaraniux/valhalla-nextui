-- Propósito: Comparte la superficie y la insignia visual de las tarjetas de información.
local InfoCard = {}

function InfoCard.create(context, parent, name)
    return context.New("Frame", {
        Name = name,
        BackgroundColor3 = "$Element",
        BorderSizePixel = 0,
        Parent = parent,
    }, { context.Corner(6), context.Stroke("Border", 0.3) })
end

function InfoCard.icon(context, parent, name)
    local box = context.New("Frame", {
        Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = "$Hover",
        BorderSizePixel = 0,
        Parent = parent,
    }, { context.Corner(6) })
    context.Icon(box, name or "info-circle", 16, "Accent", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    return box
end

function InfoCard.caption(context, parent, text, name)
    return context.Text(parent, text, {
        Name = name or "CardCaption",
        TextSize = 11,
        TextColor3 = "$Sub",
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        RichText = false,
    })
end

function InfoCard.measure(context, label, width)
    local ok, bounds = pcall(function()
        return context.TextService:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(width, 100000))
    end)
    if ok then
        return math.max(label.TextSize, math.ceil(bounds.Y))
    end
    return math.max(1, math.ceil(context.textWidth(label.Text, label.TextSize, label.Font) / width)) * label.TextSize
end

function InfoCard.placeText(caption, value, width, height, captionHeight, valueHeight, textX)
    textX = textX or 52
    local y = (height - captionHeight - 4 - valueHeight) / 2
    caption.Position, caption.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, captionHeight)
    value.Position = UDim2.fromOffset(textX, y + captionHeight + 4)
    value.Size = UDim2.fromOffset(width, valueHeight)
end

return InfoCard
