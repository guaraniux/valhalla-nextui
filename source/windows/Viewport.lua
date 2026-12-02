-- Propósito: Ajusta la ventana al viewport y sus áreas seguras.
return function(context)
    local GuiService = context.GuiService
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local connect = context.connect
    return function(scope)
        local o = scope.o
        local gui = scope.gui
        local safeMargin = math.max(0, tonumber(o.SafeMargin) or 12)
        local viewport = New("Frame", { Name = "Viewport", BackgroundTransparency = 1, Parent = gui })
        local viewportScale = New("UIScale", { Parent = viewport })
        local function availableArea()
            local topLeft, bottomRight = Vector2.zero, Vector2.zero
            pcall(function()
                topLeft, bottomRight = GuiService:GetGuiInset()
            end)
            local resolution = gui.AbsoluteSize
            if resolution.X <= 0 or resolution.Y <= 0 then
                local camera = workspace.CurrentCamera
                resolution = camera and camera.ViewportSize or Vector2.new(1280, 720)
            end
            local origin = topLeft + Vector2.new(safeMargin, safeMargin)
            return origin,
                Vector2.new(
                    math.max(1, resolution.X - origin.X - bottomRight.X - safeMargin),
                    math.max(1, resolution.Y - origin.Y - bottomRight.Y - safeMargin)
                )
        end
        local size = o.Size or Vector2.new(820, 520)
        local main = New("Frame", {
            Size = UDim2.fromOffset(size.X, size.Y),
            Position = UDim2.new(0.5, -size.X / 2, 0.5, -size.Y / 2),
            BackgroundColor3 = "$Window",
            ClipsDescendants = false,
            Parent = viewport,
        }, { Corner(8), Stroke("Border", 0.1) })
        local scale = New("UIScale", { Parent = main })
        local function maxFit()
            local origin, available = availableArea()
            local factor = o.Responsive == false and 1
                or math.min(1, available.X / math.min(size.X, 460), available.Y / math.min(size.Y, 360))
            viewportScale.Scale = factor
            viewport.Position = UDim2.fromOffset(origin.X, origin.Y)
            viewport.Size = UDim2.fromOffset(available.X / factor, available.Y / factor)
            return Vector2.new(math.min(size.X, available.X / factor), math.min(size.Y, available.Y / factor))
        end
        local function clampMain()
            local bounds = viewport.AbsoluteSize / viewportScale.Scale
            local current = main.Position
            local x = current.X.Scale * bounds.X + current.X.Offset
            local y = current.Y.Scale * bounds.Y + current.Y.Offset
            main.Position = UDim2.fromOffset(
                math.clamp(x, 0, math.max(0, bounds.X - main.Size.X.Offset)),
                math.clamp(y, 0, math.max(0, bounds.Y - main.Size.Y.Offset))
            )
        end
        local startFit = maxFit()
        main.Size = UDim2.fromOffset(startFit.X, startFit.Y)
        main.Position = UDim2.new(0.5, -startFit.X / 2, 0.5, -startFit.Y / 2)
        connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
            local fit = maxFit()
            local current = main.Size
            main.Size = o.Resizable == false and UDim2.fromOffset(fit.X, fit.Y)
                or UDim2.fromOffset(math.min(current.X.Offset, fit.X), math.min(current.Y.Offset, fit.Y))
            clampMain()
        end)
        local function snapMain()
            if scale.Scale ~= 1 then
                return
            end
            local a = main.AbsolutePosition
            local dx, dy = math.floor(a.X + 0.5) - a.X, math.floor(a.Y + 0.5) - a.Y
            if math.abs(dx) < 0.01 and math.abs(dy) < 0.01 then
                return
            end
            local p = main.Position
            main.Position = UDim2.new(
                p.X.Scale,
                p.X.Offset + dx / viewportScale.Scale,
                p.Y.Scale,
                p.Y.Offset + dy / viewportScale.Scale
            )
        end

        scope.size = size
        scope.main = main
        scope.scale = scale
        scope.viewportScale = viewportScale
        scope.startFit = startFit
        scope.maxFit = maxFit
        scope.clampMain = clampMain
        scope.snapMain = snapMain
    end
end
