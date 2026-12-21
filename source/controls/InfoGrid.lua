-- Propósito: Presenta imágenes y datos explícitos en tarjetas reutilizables, sin consultar datos del juego.
local InfoGridLayout = require("rendering.InfoGridLayout")
local createImageFallback = require("assets.ImageFallback")
local InfoCard = require("rendering.InfoCard")

return function(context)
    local nextUI = context.NextUI
    local New, Text, Icon = context.New, context.Text, context.Icon
    local Corner = context.Corner
    local bindImageFallback = createImageFallback(context)

    function context.self:AddInfoGrid(options)
        local fields = options.Fields
        local showImage = options.ShowImage ~= false
        assert(
            options.Columns == nil or options.Columns == 1 or options.Columns == 2,
            "InfoGrid Columns must be one or two"
        )
        assert(type(fields) == "table" and #fields > 0, "InfoGrid requires fields")
        local ids = {}
        for _, field in ipairs(fields) do
            assert(type(field.Id) == "string" and not ids[field.Id], "InfoGrid requires unique field IDs")
            ids[field.Id] = true
        end
        local root = New(options.Dimmable == true and "CanvasGroup" or "Frame", {
            Name = options.Name or "InfoGrid",
            Size = UDim2.new(1, 0, 0, 124),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local alive, busy = true, false
        local connections, records, byId = {}, {}, {}
        local function card(name)
            return InfoCard.create(context, root, name)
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
            local iconBox = InfoCard.icon(context, frame, field.Icon)
            local label = InfoCard.caption(context, frame, "", field.Id .. "Label")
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
        local function layout()
            if not alive or busy then
                return
            end
            busy = true
            -- Nota: CanvasGroup recorta sus hijos; reserva un píxel para conservar los bordes completos.
            local inset = options.Dimmable == true and 1 or 0
            local width = root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - inset * 2
            local geometry =
                InfoGridLayout.compute(width, #records, nil, showImage, options.Columns, options.Compact == true)
            local textWidth = math.max(1, geometry.fieldWidth - 62)
            local height = options.Compact == true and 64 or 58
            for _, record in ipairs(records) do
                record.labelHeight = InfoCard.measure(context, record.label, textWidth)
                record.valueHeight = InfoCard.measure(context, record.value, textWidth)
                height = math.max(height, record.labelHeight + 4 + record.valueHeight + 20)
            end
            geometry =
                InfoGridLayout.compute(width, #records, height, showImage, options.Columns, options.Compact == true)
            if photo then
                photo.Position = UDim2.fromOffset(inset, inset)
                photo.Size = UDim2.fromOffset(geometry.photoWidth, geometry.photoHeight)
                image.Size = UDim2.fromOffset(geometry.imageSize, geometry.imageSize)
            end
            for index, record in ipairs(records) do
                record.frame.Position = UDim2.fromOffset(
                    inset + geometry.gridX + ((index - 1) % geometry.columns) * (geometry.fieldWidth + geometry.gap),
                    inset + geometry.gridY + math.floor((index - 1) / geometry.columns) * (height + geometry.gap)
                )
                record.frame.Size = UDim2.fromOffset(geometry.fieldWidth, height)
                record.icon.Position = UDim2.fromOffset(10, (height - 32) / 2)
                InfoCard.placeText(
                    record.label,
                    record.value,
                    textWidth,
                    height,
                    record.labelHeight,
                    record.valueHeight
                )
            end
            if root.Size.Y.Offset ~= geometry.height + inset * 2 then
                root.Size = UDim2.new(1, 0, 0, geometry.height + inset * 2)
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
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(visible)
            setVisible(visible)
        end
        function object:Set(id, value)
            local record = byId[id]
            if not alive or not record then
                return false
            end
            record.rawValue = value
            refresh()
            return true
        end
        function object:SetFieldTitle(id, value)
            local record = byId[id]
            if not alive or not record then
                return false
            end
            record.title = value
            refresh()
            return true
        end
        function object:SetDimmed(value)
            if not alive or options.Dimmable ~= true then
                return false
            end
            root.GroupTransparency = value == true and 0.5 or 0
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
