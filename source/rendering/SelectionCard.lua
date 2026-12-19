-- Propósito: Presenta una miniatura, etiqueta y borde de selección reutilizando superficies y carga nativas.
local InfoCard = require("rendering.InfoCard")
local createImageFallback = require("assets.ImageFallback")
local Card = {}
function Card.create(
    context,
    parent,
    placeholderIcon,
    caption,
    trailingInset,
    compact,
    tiles,
    imageAspectRatio,
    detailsPosition
)
    compact = compact and not tiles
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
        ScaleType = imageAspectRatio and Enum.ScaleType.Crop or Enum.ScaleType.Fit,
        Parent = photo,
    })
    local fallback = context.Icon(photo, placeholderIcon or "photo", compact and 16 or 24, "Sub", {
        Name = "SelectionPlaceholder",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    if tiles then
        photo.AnchorPoint = Vector2.new(0.5, 0)
        photo.Position = UDim2.new(0.5, 0, 0, 10)
    end
    local loader = createImageFallback(context)(image, fallback)
    local label = context.Text(root, "", {
        Name = "SelectionLabel",
        Position = UDim2.fromOffset(textX, 0),
        Size = UDim2.new(1, -textX - trailingInset, 1, 0),
        TextSize = 13,
        TextWrapped = not compact,
        TextTruncate = (compact or tiles) and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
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
        if tiles then
            caption.TextTruncate = Enum.TextTruncate.AtEnd
        end
    end
    local self, details = { Gui = root, Label = label, Border = border }, nil
    local badge, badgeSignature, badgeResize
    local function tileImage(width)
        local pictureWidth = imageAspectRatio and math.max(1, width - 20) or imageSize
        return pictureWidth,
            imageAspectRatio and math.max(1, math.floor(pictureWidth / imageAspectRatio + 0.5)) or imageSize
    end
    local function tileText(width)
        local valueHeight = math.min(label.TextSize * 2, InfoCard.measure(context, label, width))
        local captionHeight = caption
                and caption.Text ~= ""
                and math.min(caption.TextSize * 2, InfoCard.measure(context, caption, width))
            or 0
        return valueHeight, captionHeight
    end
    function self:MinimumHeight(width)
        if not tiles then
            return 0
        end
        local valueHeight, captionHeight = tileText(math.max(1, width - 20))
        local _, pictureHeight = tileImage(width)
        return math.max(136, pictureHeight + 30 + valueHeight + (captionHeight > 0 and captionHeight + 4 or 0))
    end
    function self:Layout()
        local badgeInset = badge and badge.Size.X.Offset + 8 or 0
        local width = math.max(
            1,
            root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - textX - trailingInset - badgeInset
        )
        local height = root.AbsoluteSize.Y / math.max(context.uiScaleOf(root), 0.01)
        if tiles then
            width = math.max(1, root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - 20)
            local pictureWidth, pictureHeight = tileImage(width + 20)
            photo.Size = UDim2.fromOffset(pictureWidth, pictureHeight)
            local valueHeight, captionHeight = tileText(width)
            local textHeight = valueHeight + (captionHeight > 0 and captionHeight + 4 or 0)
            local top = pictureHeight + 20 + math.max(0, (height - pictureHeight - 30 - textHeight) / 2)
            label.Position = UDim2.fromOffset(10, top)
            label.Size = UDim2.fromOffset(width, valueHeight)
            if caption then
                caption.Visible = captionHeight > 0
                caption.Position = UDim2.fromOffset(10, top + valueHeight + 4)
                caption.Size = UDim2.fromOffset(width, captionHeight)
            end
            return
        end
        local valueHeight = compact and label.TextSize or InfoCard.measure(context, label, width)
        if details and details.Text ~= "" then
            local captionHeight = caption and InfoCard.measure(context, caption, width) or 0
            local detailsHeight = InfoCard.measure(context, details, width)
            local y = (height - valueHeight - detailsHeight - 4 - (caption and captionHeight + 4 or 0)) / 2
            if caption then
                caption.Position, caption.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, captionHeight)
                y += captionHeight + 4
            end
            label.Position, label.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, valueHeight)
            details.Position, details.Size =
                UDim2.fromOffset(textX, y + valueHeight + 4), UDim2.fromOffset(width, detailsHeight)
        elseif caption and detailsPosition == "Below" then
            local captionHeight = compact and caption.TextSize or InfoCard.measure(context, caption, width)
            local y = (height - valueHeight - captionHeight - 4) / 2
            label.Position, label.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, valueHeight)
            caption.Position, caption.Size =
                UDim2.fromOffset(textX, y + valueHeight + 4), UDim2.fromOffset(width, captionHeight)
        elseif caption then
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
    function self:SetBadge(spec)
        local signature = context.badgeSignature(spec)
        if signature == badgeSignature then
            return
        end
        badgeSignature = signature
        if badgeResize then
            badgeResize:Disconnect()
            badgeResize = nil
        end
        if badge then
            badge:Destroy()
            badge = nil
        end
        if signature ~= "" then
            badge = context.Badge(root, spec)
            if badge then
                badge.Name, badge.AnchorPoint = "SelectionBadge", Vector2.new(1, 0)
                badge.Position, badge.ZIndex = UDim2.new(1, -trailingInset, 0, 10), 10
                for _, child in ipairs(badge:GetChildren()) do
                    if child:IsA("GuiObject") then
                        child.ZIndex = 11
                    end
                end
                badgeResize = badge:GetPropertyChangedSignal("Size"):Connect(function()
                    self:Layout()
                end)
            end
        end
        self:Layout()
    end
    function self:SetDetails(text)
        text = context.NextUI:ResolveText(text or "")
        if not details and text ~= "" then
            details = InfoCard.caption(context, root, "", "SelectionDetails")
        end
        if details then
            details.Text, details.Visible = text, text ~= ""
        end
        self:Layout()
    end
    local lastSelected, lastAccent, lastBorder
    function self:SetSelected(selected)
        selected = selected == true
        local desired = selected and context.T.Accent or context.T.Border
        if
            selected == lastSelected
            and lastAccent == context.T.Accent
            and lastBorder == context.T.Border
            and border.Color == desired
        then
            return
        end
        lastSelected, lastAccent, lastBorder = selected, context.T.Accent, context.T.Border
        context.Tween(
            border,
            { Color = selected and context.T.Accent or context.T.Border, Transparency = selected and 0 or 0.3 }
        )
    end
    local dimming
    function self:SetDimmed(dimmed)
        if not dimming and dimmed then
            dimming = context.New("Frame", {
                Name = "Dimmed",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Card",
                BackgroundTransparency = 0.45,
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 9,
                Parent = root,
            }, { context.Corner(6) })
        end
        if dimming then
            dimming.Visible = dimmed == true
        end
    end
    root.Destroying:Connect(function()
        resize:Disconnect()
        if badgeResize then
            badgeResize:Disconnect()
        end
        loader:Destroy()
    end)
    return self
end
return Card
