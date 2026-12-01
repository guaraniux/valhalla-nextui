-- Propósito: Presenta un fondo opcional adaptado al tema sin modificar su paleta.
return function(context)
    local New = context.New
    return function(scope)
        local options = scope.o.Background
        if type(options) ~= "table" or not options.Image then
            return
        end
        local image = New("ImageLabel", {
            Name = "BackgroundImage",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = context.imageSrc(options.Image),
            ImageColor3 = options.Tint or "$Accent",
            ImageTransparency = 1 - math.clamp(tonumber(options.Opacity) or 0.18, 0, 1),
            ScaleType = Enum.ScaleType.Crop,
            Active = false,
            ZIndex = 0,
            Parent = scope.content,
        })
        task.spawn(function()
            local loaded = context.loadIcon(image, options.Image)
            if not loaded and image.Parent then
                image.Visible = false
            end
        end)
        -- Nota: El color ya está enlazado mediante New; no se cambia ningún token del tema.
        scope.win.BackgroundImage = image
    end
end
