-- Propósito: Construye categorías de navegación de la barra lateral.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Pad = context.Pad
    local Text = context.Text
    return function(scope)
        local win = scope.win
        local collapseHooks = scope.collapseHooks
        local isCollapsed = scope.isCollapsed
        local side = scope.side
        local nextOrder = scope.nextOrder
        function win:AddCategory(name)
            local holder = New(
                "Frame",
                { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = side }
            )
            local lbl = Text(holder, TC(name), {
                Size = UDim2.fromScale(1, 1),
                Font = T.FontBold,
                TextSize = 12,
                TextColor3 = "$Sub",
                TextTransparency = 0.25,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            Pad(6, 0, 0, 0).Parent = lbl
            local line = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.6),
                Size = UDim2.fromOffset(18, 2),
                BackgroundColor3 = "$Border",
                BorderSizePixel = 0,
                Visible = false,
                Parent = holder,
            }, { Corner(1) })
            local function apply(c)
                lbl.Visible = not c
                line.Visible = c
            end
            table.insert(collapseHooks, apply)
            apply(isCollapsed())
        end
    end
end
