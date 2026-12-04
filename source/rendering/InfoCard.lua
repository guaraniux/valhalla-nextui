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

return InfoCard
