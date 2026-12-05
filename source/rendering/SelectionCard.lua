-- Propósito: Presenta una miniatura, etiqueta y borde de selección reutilizando superficies y carga nativas.
local InfoCard = require("rendering.InfoCard")
local createImageFallback = require("assets.ImageFallback")
local Card = {}
function Card.create(context, parent, placeholderIcon, caption, trailingInset, compact)
    trailingInset = trailingInset or (caption and 32 or 10)
    local imageSize = compact and 32 or 48
    local textX = imageSize + 20
    local root = InfoCard.create(context, parent, "SelectionCard")
    root.Size = UDim2.fromScale(1, 1)
    local border = root:FindFirstChildOfClass("UIStroke")
    local photo = context.New("Frame", {
        Position = UDim2.new(0, 10, 0.5, -imageSize / 2),
        Size = UDim2.fromOffset(imageSize, imageSize),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = root,
    })
    local image = context.New("ImageLabel", {
        Name = "SelectionImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = "",
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Fit,
        Parent = photo,
    })
    local fallback = context.Icon(photo, placeholderIcon or "photo", compact and 16 or 24, "Sub", {
        Name = "SelectionPlaceholder",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    local loader = createImageFallback(context)(image, fallback)
    local label = context.Text(root, "", {
        Name = "SelectionLabel",
        Position = UDim2.fromOffset(textX, 0),
        Size = UDim2.new(1, -textX - trailingInset, 1, 0),
        TextSize = 13,
        TextWrapped = not compact,
        TextTruncate = compact and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
        RichText = false,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    if caption then
        caption.Parent = root
        if compact then
            caption.TextWrapped = false
            caption.TextTruncate = Enum.TextTruncate.AtEnd
        end
        caption.TextSize = math.floor(11 * (context.NextUI.TextScale or 1) + 0.5)
        caption.TextColor3 = context.T.Sub
    end
    local self = { Gui = root, Label = label, Border = border }
    function self:Layout()
        local width = math.max(1, root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - textX - trailingInset)
        local height = root.AbsoluteSize.Y / math.max(context.uiScaleOf(root), 0.01)
        local valueHeight = compact and label.TextSize or InfoCard.measure(context, label, width)
        if caption then
            InfoCard.placeText(
                caption,
                label,
                width,
                height,
                compact and caption.TextSize or InfoCard.measure(context, caption, width),
                valueHeight,
                textX
            )
        else
            label.Position = UDim2.fromOffset(textX, (height - valueHeight) / 2)
            label.Size = UDim2.fromOffset(width, valueHeight)
        end
    end
    local resize = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        self:Layout()
    end)
    self:Layout()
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
        resize:Disconnect()
        loader:Destroy()
    end)
    return self
end
return Card
