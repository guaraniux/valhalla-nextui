-- Propósito: Construye el control Title.
return function(context)
    local TC = context.TC
    local T = context.T
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddTitle(text)
        local l = Text(getParent(), TC(text), { Size = UDim2.new(1, 0, 0, 26), Font = T.FontBold, TextSize = 15 })
        return {
            Set = function(_, s)
                l.Text = TC(s)
            end,
        }
    end
end
