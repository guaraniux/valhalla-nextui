-- Propósito: Construye el control Divider.
return function(context)
    local New = context.New
    local self = context.self
    local getParent = context.getParent
    function self:AddDivider()
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            Parent = getParent(),
        })
    end
end
