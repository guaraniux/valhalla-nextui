-- Propósito: Construye el control Label.
return function(context)
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddLabel(text)
        local l = Text(getParent(), text, { Size = UDim2.new(1, 0, 0, 20), TextColor3 = "$Sub", TextSize = 12 })
        return {
            Set = function(_, s)
                l.Text = s
            end,
        }
    end
end
