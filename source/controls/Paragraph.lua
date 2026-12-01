-- Propósito: Construye el control Paragraph.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddParagraph(o)
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "$Element",
            Parent = getParent(),
        }, { Corner(5), Stroke("Border", 0.3), Pad(12, 10, 12, 12), List(4) })
        local title =
            Text(f, TC(context.optionText(o, "Title", "")), { Size = UDim2.new(1, 0, 0, 18), Font = T.FontBold })
        local body = Text(f, context.optionText(o, "Content", ""), {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            TextColor3 = "$Sub",
            TextSize = 12,
            TextYAlignment = Enum.TextYAlignment.Top,
        })
        return {
            Set = function(_, t, c)
                title.Text = t and TC(t) or title.Text
                body.Text = c or body.Text
            end,
        }
    end
end
