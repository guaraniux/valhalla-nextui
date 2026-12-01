-- Propósito: Construye la barra lateral y administra su colapso.
return function(context)
    local TC = context.TC
    local T = context.T
    local textWidth = context.textWidth
    local imageSrc = context.imageSrc
    local Players = context.Players
    local INTRO_ICON = context.INTRO_ICON
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local GlassLayer = context.GlassLayer
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local loadIcon = context.loadIcon
    local attachTip = context.attachTip
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local tabW = o.TabWidth or 200
        local fullW, miniW = tabW, o.CollapsedWidth or 60
        local collapsed = false
        local collapseHooks = {}
        local setCollapsed
        local sidebar = New("Frame", {
            Size = UDim2.new(0, tabW, 1, -24),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(sidebar, "Side", {
            { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 12, 1, 0) },
            { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 12) },
        })
        New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 12, 1, 0),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = sidebar,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = sidebar,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundColor3 = "$Border",
            BorderSizePixel = 0,
            Parent = sidebar,
        })
        local logoClip = New("Frame", {
            Size = UDim2.new(1, 0, 0, 64),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = sidebar,
        })
        local logo = New("Frame", {
            Size = UDim2.new(1, 12, 1, 0),
            BackgroundColor3 = "$Accent",
            BorderSizePixel = 0,
            Parent = logoClip,
        }, {
            Corner(8),
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.78),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }),
        })
        local logoText = Text(logoClip, TC(o.Title or o.Name or "NextUI"), {
            Position = UDim2.fromOffset(18, 0),
            Size = UDim2.new(1, -18, 1, 0),
            Font = o.LogoFont or T.FontBold,
            TextSize = 22,
            TextColor3 = "$Accent",
        })
        New("UIStroke", { Color = "$Accent", Transparency = 0.8, Thickness = 1, Parent = logoText })
        local logoFull = TC(o.Title or o.Name or "NextUI")
        local versionLabel
        if o.Version ~= nil and o.Version ~= false then
            local version = "v" .. tostring(o.Version):gsub("^v", "")
            local versionWidth = math.ceil(textWidth(version, context.fs(12), T.Font))
            local titleWidth = math.min(
                math.ceil(textWidth(logoFull, context.fs(22), o.LogoFont or T.FontBold)),
                math.max(0, fullW - versionWidth - 38)
            )
            logoText.Size = UDim2.fromOffset(titleWidth, 64)
            logoText.TextTruncate = Enum.TextTruncate.AtEnd
            versionLabel = Text(logoClip, version, {
                Name = "BrandVersion",
                Position = UDim2.fromOffset(18 + titleWidth + 8, 0),
                Size = UDim2.new(1, -(18 + titleWidth + 8 + 8), 1, 0),
                TextSize = 12,
                TextColor3 = "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
        end
        local logoSource = o.Logo
        if logoSource == nil then
            logoSource = INTRO_ICON
        end
        local localLogo = type(logoSource) == "string" and not logoSource:match("^https?://")
        local initialLogo = localLogo and imageSrc(logoSource) or ""
        local logoImg = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(36, 36),
            Name = "BrandLogo",
            Image = initialLogo,
            ImageColor3 = o.Logo and "$Accent" or Color3.new(1, 1, 1),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Visible = false,
            Parent = logoClip,
        })
        local logoImgOk = initialLogo ~= ""
        local function applyLogo()
            local showImg = collapsed and logoImgOk
            logoImg.Visible = showImg
            logoText.Visible = not showImg
        end
        task.spawn(function()
            if logoSource == false then
                return
            end
            logoImgOk = loadIcon(logoImg, logoSource)
            applyLogo()
        end)

        local profileH = o.Profile ~= false and 56 or 0
        local profileInfo
        local side = New("ScrollingFrame", {
            Position = UDim2.fromOffset(0, 70),
            Size = UDim2.new(1, 0, 1, -(70 + profileH)),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Parent = sidebar,
        }, { List(4), Pad(12, 6, 12, 12) })
        if profileH > 0 then
            local lp = Players.LocalPlayer
            local pf = New("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(0, 0, 1, 0),
                Size = UDim2.new(1, 0, 0, profileH),
                BackgroundTransparency = 1,
                Parent = sidebar,
            })
            New("Frame", {
                Position = UDim2.fromOffset(12, 0),
                Size = UDim2.new(1, -24, 0, 1),
                BackgroundColor3 = "$Border",
                BackgroundTransparency = 0.3,
                BorderSizePixel = 0,
                Parent = pf,
            })
            local av = New("ImageLabel", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 14, 0.5, 0),
                Size = UDim2.fromOffset(32, 32),
                BackgroundColor3 = "$Element",
                Image = "",
                Parent = pf,
            }, { Corner(16), Stroke("Border", 0.3) })
            if lp then
                av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. lp.UserId .. "&w=150&h=150"
            end
            profileInfo = New("Frame", {
                Position = UDim2.fromOffset(54, 0),
                Size = UDim2.new(1, -62, 1, 0),
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                Parent = pf,
            })
            local nameL = Text(profileInfo, lp and lp.DisplayName or "Player", {
                Position = UDim2.fromOffset(0, 10),
                Size = UDim2.new(1, 0, 0, 18),
                Font = T.FontBold,
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local handleL = Text(profileInfo, "@" .. (lp and lp.Name or "player"), {
                Position = UDim2.fromOffset(0, 28),
                Size = UDim2.new(1, 0, 0, 16),
                TextSize = 11,
                TextColor3 = "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            attachTip(nameL, lp and lp.DisplayName or "Player", true)
            attachTip(handleL, "@" .. (lp and lp.Name or "player"), true)
        end
        setCollapsed = function(v, instant)
            -- Nota: La cabecera y el contenido se componen después de la barra lateral.
            local header, content = scope.header, scope.content
            collapsed = v and true or false
            local w = collapsed and miniW or fullW
            local t = instant and 0 or 0.2
            Tween(sidebar, { Size = UDim2.new(0, w, 1, -24) }, t)
            Tween(header, { Position = UDim2.fromOffset(w + 1, 0), Size = UDim2.new(1, -(w + 1), 0, 60) }, t)
            Tween(content, { Position = UDim2.fromOffset(w + 1, 60), Size = UDim2.new(1, -(w + 1), 1, -84) }, t)
            if collapsed then
                logoText.Text = logoFull:match("^" .. utf8.charpattern) or "N"
                logoText.TextXAlignment = Enum.TextXAlignment.Center
                logoText.Position = UDim2.fromOffset(0, 0)
                logoText.Size = UDim2.fromScale(1, 1)
            else
                logoText.Text = logoFull
                logoText.TextXAlignment = Enum.TextXAlignment.Left
                logoText.Position = UDim2.fromOffset(18, 0)
                logoText.Size = UDim2.new(1, -18, 1, 0)
            end
            if versionLabel then
                versionLabel.Visible = not collapsed
            end
            if versionLabel and not collapsed then
                logoText.Size = UDim2.fromOffset(math.max(0, versionLabel.Position.X.Offset - 26), 64)
            end
            applyLogo()
            if profileInfo then
                profileInfo.Visible = not collapsed
            end
            for _, fn in ipairs(collapseHooks) do
                fn(collapsed)
            end
        end
        function win:SetSidebar(v)
            setCollapsed(v)
        end
        function win:ToggleSidebar()
            setCollapsed(not collapsed)
        end
        function win:IsSidebarCollapsed()
            return collapsed
        end

        local function isCollapsed()
            return collapsed
        end

        scope.tabW = tabW
        scope.collapseHooks = collapseHooks
        scope.setCollapsed = setCollapsed
        scope.isCollapsed = isCollapsed
        scope.sidebar = sidebar
        scope.logo = logo
        scope.side = side
    end
end
