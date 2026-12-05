-- Propósito: Presenta una miniatura, etiqueta y borde de selección reutilizando superficies y carga nativas.
local InfoCard = require("rendering.InfoCard")
local createImageFallback = require("assets.ImageFallback")
local Card = {}
function Card.create(context, parent, placeholderIcon, caption)
    local root = InfoCard.create(context, parent, "SelectionCard")
    root.Size = UDim2.fromScale(1, 1)
    local border = root:FindFirstChildOfClass("UIStroke")
    local photo = context.New("Frame", {
        Position = UDim2.new(0, 12, 0.5, -24),
        Size = UDim2.fromOffset(48, 48),
        BackgroundTransparency = 1,
        Parent = root,
    })
    local image = context.New("ImageLabel", {
        Name = "SelectionImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = "",
        ScaleType = Enum.ScaleType.Fit,
        Parent = photo,
    })
    local fallback = context.Icon(photo, placeholderIcon or "photo", 24, "Sub", {
        Name = "SelectionPlaceholder",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    local loader = createImageFallback(context)(image, fallback)
    local label = context.Text(root, "", {
        Name = "SelectionLabel",
        Position = UDim2.new(0, 72, 0, caption and 34 or 0),
        Size = caption and UDim2.new(1, -104, 0, 32) or UDim2.new(1, -84, 1, 0),
        TextSize = 13,
        TextWrapped = true,
        RichText = false,
        TextYAlignment = Enum.TextYAlignment.Center,
    })
    if caption then
        caption.Parent = root
        caption.Position, caption.Size = UDim2.fromOffset(72, 14), UDim2.new(1, -104, 0, 16)
        caption.TextSize = math.floor(11 * (context.NextUI.TextScale or 1) + 0.5)
        caption.TextColor3 = context.T.Sub
    end
    local self = { Gui = root, Label = label, Border = border }
    function self:SetImage(source)
        return loader:Set(source)
    end
    function self:SetSelected(selected)
        context.Tween(
            border,
            { Color = selected and context.T.Accent or context.T.Border, Transparency = selected and 0 or 0.3 }
        )
    end
    root.Destroying:Connect(function()
        loader:Destroy()
    end)
    return self
end
return Card
