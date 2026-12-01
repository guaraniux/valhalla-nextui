-- Propósito: Compone cabecera, área de contenido y pie de la ventana.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local IconAssets = context.IconAssets
    local New = context.New
    local Corner = context.Corner
    local GlassLayer = context.GlassLayer
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local tabW = scope.tabW
        local setCollapsed = scope.setCollapsed
        local header = New("Frame", {
            Position = UDim2.fromOffset(tabW + 1, 0),
            Size = UDim2.new(1, -(tabW + 1), 0, 60),
            BackgroundColor3 = "$Panel",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(header, "Panel", {
            { Size = UDim2.new(0, 12, 1, 0) },
            { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 12) },
        })
        New("Frame", {
            Size = UDim2.new(0, 12, 1, 0),
            BackgroundColor3 = "$Panel",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = header,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundColor3 = "$Panel",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = header,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BorderSizePixel = 0,
            Parent = header,
        })
        local searchW = o.Search ~= false and (o.SearchWidth or 180) or 0
        local titleX = o.Collapsible ~= false and 52 or 18
        local titleRightPadding = (o.ThemePicker ~= false and 106 or 74) + 10
        local function titleSize(searchWidth)
            return UDim2.new(1, -(titleX + titleRightPadding + (searchWidth > 0 and searchWidth + 8 or 0)), 1, 0)
        end
        local headerTitle = Text(header, "", {
            Name = "PageTitle",
            Position = UDim2.fromOffset(titleX, 0),
            Size = titleSize(o.Search ~= false and 30 or 0),
            TextColor3 = "$Sub",
            TextSize = 15,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
        })
        scope.setHeaderTitle = function(title)
            headerTitle.Text = tostring(title or "")
        end
        scope.setHeaderSearchWidth = function(width)
            Tween(headerTitle, { Size = titleSize(width) }, 0.22)
        end
        if o.Collapsible ~= false then
            local cbtn = New("TextButton", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 14, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local cname
            for _, n in ipairs({ "panel-left", "sidebar", "menu", "align-justify" }) do
                if IconAssets["lucide-" .. n] or IconAssets[n] then
                    cname = n
                    break
                end
            end
            local cic
            if cname then
                cic = Icon(
                    cbtn,
                    cname,
                    16,
                    "Sub",
                    { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
                )
            else
                cic = Text(cbtn, "=", {
                    Size = UDim2.fromScale(1, 1),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    Font = T.FontBold,
                    TextSize = 18,
                    TextColor3 = "$Sub",
                })
            end
            local prop = cic:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
            cbtn.MouseEnter:Connect(function()
                Tween(cbtn, { BackgroundTransparency = 0 })
                Tween(cic, { [prop] = T.Text })
            end)
            cbtn.MouseLeave:Connect(function()
                Tween(cbtn, { BackgroundTransparency = 1 })
                Tween(cic, { [prop] = T.Sub })
            end)
            cbtn.MouseButton1Click:Connect(function()
                setCollapsed(not scope.isCollapsed())
            end)
            local collapseTip = { label = cbtn, text = "Collapse Sidebar", cut = true }
            table.insert(NextUI._tips, collapseTip)
            NextUI:BindLocalization(cbtn, function()
                collapseTip.text = NextUI:Localize("collapseSidebar", "Collapse Sidebar")
            end)
        end

        local content = New("Frame", {
            Position = UDim2.fromOffset(tabW + 1, 60),
            Size = UDim2.new(1, -(tabW + 1), 1, -84),
            BackgroundColor3 = "$Panel",
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = main,
        })

        local footer = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(footer, "Side", {
            { Size = UDim2.new(1, 0, 0, 12) },
        })
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = footer,
        })
        New(
            "Frame",
            { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = "$Border", BorderSizePixel = 0, Parent = footer }
        )
        local footerAlignments = {
            Left = Enum.TextXAlignment.Left,
            Center = Enum.TextXAlignment.Center,
            Right = Enum.TextXAlignment.Right,
        }
        local footerPadding = math.max(0, tonumber(o.FooterPadding) or 0)
        local footerSubtitleLabel = Text(footer, context.optionText(o, "SubTitle", ""), {
            Position = UDim2.fromOffset(footerPadding, 0),
            Size = UDim2.new(1, -2 * footerPadding, 1, 0),
            TextXAlignment = footerAlignments[o.FooterAlignment] or Enum.TextXAlignment.Center,
            TextColor3 = "$Sub",
            TextSize = 12,
        })

        New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = "$Accent",
            BorderSizePixel = 0,
            ZIndex = 20,
            Active = false,
            Parent = main,
        }, {
            Corner(8),
            New("UIGradient", {
                Rotation = 45,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.4, 1),
                    NumberSequenceKeypoint.new(0.7, 0.95),
                    NumberSequenceKeypoint.new(1, 0.82),
                }),
            }),
        })
        -- Nota: Actualiza el pie sin recrear la ventana al cambiar el idioma.
        function win:SetSubTitle(title)
            footerSubtitleLabel.Text = TC(title or "")
        end

        scope.header = header
        scope.searchW = searchW
        scope.content = content
    end
end
