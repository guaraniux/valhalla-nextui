-- Propósito: Presenta una miniatura, etiqueta y borde de selección reutilizando superficies y carga nativas.
local InfoCard = require("rendering.InfoCard")
local createImageFallback = require("assets.ImageFallback")
local Card = {}
function Card.create(context, parent, placeholderIcon, caption, trailingInset)
    trailingInset = trailingInset or (caption and 32 or 10)
    local root = InfoCard.create(context, parent, "SelectionCard")
    root.Size = UDim2.fromScale(1, 1)
    local border = root:FindFirstChildOfClass("UIStroke")
    local photo = context.New("Frame", {
        Position = UDim2.new(0, 10, 0.5, -24),
        Size = UDim2.fromOffset(48, 48),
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
    local fallback = context.Icon(photo, placeholderIcon or "photo", 24, "Sub", {
        Name = "SelectionPlaceholder",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    local loader = createImageFallback(context)(image, fallback)
    local label = context.Text(root, "", {
        Name = "SelectionLabel",
        Position = UDim2.fromOffset(68, 0),
        Size = UDim2.new(1, -68 - trailingInset, 1, 0),
        TextSize = 13,
        TextWrapped = true,
        RichText = false,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    if caption then
        caption.Parent = root
        caption.TextSize = math.floor(11 * (context.NextUI.TextScale or 1) + 0.5)
        caption.TextColor3 = context.T.Sub
    end
    local self = { Gui = root, Label = label, Border = border }
    function self:Layout()
        local width = math.max(1, root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - 68 - trailingInset)
        local height = root.AbsoluteSize.Y / math.max(context.uiScaleOf(root), 0.01)
        local valueHeight = InfoCard.measure(context, label, width)
        if caption then
            InfoCard.placeText(
                caption,
                label,
                width,
                height,
                InfoCard.measure(context, caption, width),
                valueHeight,
                68
            )
        else
            label.Position = UDim2.fromOffset(68, (height - valueHeight) / 2)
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
