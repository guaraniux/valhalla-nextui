-- Propósito: Construye el control Label.
return function(context)
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddLabel(text)
        local current = text
        local l = Text(
            getParent(),
            context.NextUI:ResolveText(current),
            { Size = UDim2.new(1, 0, 0, 20), TextColor3 = "$Sub", TextSize = 12 }
        )
        context.NextUI:BindLocalization(l, function()
            l.Text = context.NextUI:ResolveText(current)
        end)
        return {
            Set = function(_, s)
                current = s
                l.Text = context.NextUI:ResolveText(current)
            end,
        }
    end
end
