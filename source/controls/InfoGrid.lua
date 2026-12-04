-- Propósito: Presenta imágenes y datos explícitos en tarjetas reutilizables, sin consultar datos del juego.
local InfoGridLayout = require("rendering.InfoGridLayout")
local createImageFallback = require("assets.ImageFallback")

return function(context)
    local nextUI = context.NextUI
    local New, Text, Icon = context.New, context.Text, context.Icon
    local Corner, Stroke = context.Corner, context.Stroke
    local bindImageFallback = createImageFallback(context)

    function context.self:AddInfoGrid(options)
        local fields = options.Fields
        local showImage = options.ShowImage ~= false
        assert(type(fields) == "table" and #fields > 0, "InfoGrid requires fields")
        local ids = {}
        for _, field in ipairs(fields) do
            assert(type(field.Id) == "string" and not ids[field.Id], "InfoGrid requires unique field IDs")
            ids[field.Id] = true
        end
        local root = New("Frame", {
            Name = options.Name or "InfoGrid",
            Size = UDim2.new(1, 0, 0, 124),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local alive, busy = true, false
        local connections, records, byId = {}, {}, {}
        local function card(name)
            return New("Frame", {
                Name = name,
                BackgroundColor3 = "$Element",
                BorderSizePixel = 0,
                Parent = root,
            }, { Corner(6), Stroke("Border", 0.3) })
        end
        local photo, image, imageFallback
        if showImage then
            photo = card("ImageCard")
            image = New("ImageLabel", {
                Name = "Image",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                Image = "",
                Parent = photo,
            }, { Corner(6) })
            local placeholder = Icon(photo, options.PlaceholderIcon or "photo", 24, "Sub", {
                Name = "Placeholder",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
            })
            imageFallback = bindImageFallback(image, placeholder)
        end
        for _, field in ipairs(fields) do
            local frame = card(field.Id .. "Card")
            local iconBox = New("Frame", {
                Size = UDim2.fromOffset(32, 32),
                BackgroundColor3 = "$Hover",
                BorderSizePixel = 0,
                Parent = frame,
            }, { Corner(6) })
            Icon(iconBox, field.Icon or "info-circle", 16, "Accent", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
            })
            local label = Text(frame, "", {
                Name = field.Id .. "Label",
                TextSize = 11,
                TextColor3 = "$Sub",
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
                RichText = false,
            })
            local value = Text(frame, "", {
                Name = field.Id .. "Value",
                TextSize = 13,
                Font = field.Monospace and Enum.Font.Code or context.T.Font,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
                RichText = false,
            })
            local record = {
                frame = frame,
                icon = iconBox,
                label = label,
                value = value,
                title = context.optionText(field, "Title", field.Id),
                rawValue = field.Value,
            }
            table.insert(records, record)
            byId[field.Id] = record
        end
        local function measure(label, width)
            local ok, bounds = pcall(function()
                return context.TextService:GetTextSize(
                    label.Text,
                    label.TextSize,
                    label.Font,
                    Vector2.new(width, 100000)
                )
            end)
            if ok then
                return math.max(label.TextSize, math.ceil(bounds.Y))
            end
            return math.max(1, math.ceil(context.textWidth(label.Text, label.TextSize, label.Font) / width))
                * label.TextSize
        end
        local function layout()
            if not alive or busy then
                return
            end
            busy = true
            local width = root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01)
            local geometry = InfoGridLayout.compute(width, #records, nil, showImage)
            local textWidth = math.max(1, geometry.fieldWidth - 62)
            local height = 58
            for _, record in ipairs(records) do
                record.labelHeight = measure(record.label, textWidth)
                record.valueHeight = measure(record.value, textWidth)
                height = math.max(height, record.labelHeight + 4 + record.valueHeight + 20)
            end
            geometry = InfoGridLayout.compute(width, #records, height, showImage)
            if photo then
                photo.Position = UDim2.fromOffset(0, 0)
                photo.Size = UDim2.fromOffset(geometry.photoWidth, geometry.photoHeight)
                image.Size = UDim2.fromOffset(geometry.imageSize, geometry.imageSize)
            end
            for index, record in ipairs(records) do
                record.frame.Position = UDim2.fromOffset(
                    geometry.gridX + ((index - 1) % geometry.columns) * (geometry.fieldWidth + geometry.gap),
                    geometry.gridY + math.floor((index - 1) / geometry.columns) * (height + geometry.gap)
                )
                record.frame.Size = UDim2.fromOffset(geometry.fieldWidth, height)
                record.icon.Position = UDim2.fromOffset(10, (height - 32) / 2)
                local y = (height - record.labelHeight - 4 - record.valueHeight) / 2
                record.label.Position = UDim2.fromOffset(52, y)
                record.label.Size = UDim2.fromOffset(textWidth, record.labelHeight)
                record.value.Position = UDim2.fromOffset(52, y + record.labelHeight + 4)
                record.value.Size = UDim2.fromOffset(textWidth, record.valueHeight)
            end
            if root.Size.Y.Offset ~= geometry.height then
                root.Size = UDim2.new(1, 0, 0, geometry.height)
            end
            busy = false
        end
        local function refresh()
            for _, record in ipairs(records) do
                record.label.Text = nextUI:ResolveText(record.title)
                record.value.Text = nextUI:ResolveText(record.rawValue == nil and "—" or record.rawValue)
            end
            layout()
        end
        local object = { Gui = root }
        function object:Set(id, value)
            local record = byId[id]
            if not alive or not record then
                return false
            end
            record.rawValue = value
            refresh()
            return true
        end
        function object:SetValues(values)
            if not alive or type(values) ~= "table" then
                return false
            end
            for id in pairs(values) do
                if not byId[id] then
                    return false
                end
            end
            for id, value in pairs(values) do
                byId[id].rawValue = value
            end
            refresh()
            return true
        end
        function object:SetImage(source)
            return imageFallback and imageFallback:Set(source) or false
        end
        local function dispose()
            if not alive then
                return
            end
            alive = false
            if imageFallback then
                imageFallback:Destroy()
            end
            for _, connection in ipairs(connections) do
                connection:Disconnect()
            end
            table.clear(connections)
        end
        function object:Destroy()
            dispose()
            root:Destroy()
        end
        table.insert(connections, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
        table.insert(connections, root.Destroying:Connect(dispose))
        nextUI:BindLocalization(root, refresh)
        object:SetImage(options.Image)
        return object
    end
end
