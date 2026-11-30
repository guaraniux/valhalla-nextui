-- Propósito: Construye la ventana principal, pestañas y diálogos.
return function(context)
    local installDialog = require("windows.Dialog")(context)
    local UIS = context.UIS
    local GuiService = context.GuiService
    local IconAssets = context.IconAssets
    local uiScaleOf = context.uiScaleOf
    local TS = context.TS
    local Players = context.Players
    local CoreGui = context.CoreGui
    local RunService = context.RunService
    local INTRO_ICON = context.INTRO_ICON
    local INTRO_TITLE = context.INTRO_TITLE
    local INTRO_SUBTITLE = context.INTRO_SUBTITLE
    local Themes = context.Themes
    local ThemeOrder = context.ThemeOrder
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local glassAlpha = context.glassAlpha
    local updateBlur = context.updateBlur
    local resolveIcon = context.resolveIcon
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local GlassLayer = context.GlassLayer
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local textWidth = context.textWidth
    local Badge = context.Badge
    local attachBadge = context.attachBadge
    local loadIcon = context.loadIcon
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local attachTip = context.attachTip
    local inside = context.inside
    local setupTooltip = context.setupTooltip
    local safe = context.safe
    local Scroller = context.Scroller
    local Switch = context.Switch
    local Elements = context.Elements

    local IntroFallbackIcons = { "lucide-sparkles", "lucide-zap", "lucide-star", "sparkles", "zap", "star" }

    local function playIntro(gui)
        pcall(function()
            local edge, stageH = 12, 76
            local iconSize = 76
            local titleText = INTRO_TITLE
            local subText = INTRO_SUBTITLE
            local function fx(obj, props, t, style, dir)
                TS
                    :Create(
                        obj,
                        TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
                        props
                    )
                    :Play()
            end

            local dim = New("Frame", {
                Name = "Intro",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(8, 8, 10),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 600,
                Parent = gui,
            })
            local icon = New("ImageLabel", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(iconSize, iconSize),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                ImageTransparency = 1,
                ZIndex = 3,
                Parent = dim,
            })

            local hasIcon = loadIcon(icon, INTRO_ICON)
            if not hasIcon then
                warn("[NextUI] Intro icon could not be loaded: " .. tostring(INTRO_ICON))
                for _, key in ipairs(IntroFallbackIcons) do
                    local id = IconAssets[key]
                    if type(id) == "string" then
                        icon.Image = id
                        icon.ImageColor3 = T.Accent
                        hasIcon = true
                        break
                    end
                end
            end
            if not hasIcon then
                icon:Destroy()
                iconSize, edge = 0, 0
            end

            local fullW = math.ceil(textWidth(titleText, 30, T.FontBlack)) + 6
            local totalW = iconSize + edge + fullW
            local startX = (totalW - iconSize) / 2
            local tx = iconSize + edge

            local stage = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(totalW, stageH),
                BackgroundTransparency = 1,
                Parent = dim,
            })
            local scale = New("UIScale", { Scale = 0.6 })
            if hasIcon then
                scale.Parent = icon
                icon.Position = UDim2.fromOffset(totalW / 2, stageH / 2)
                icon.Parent = stage
            end
            local titleClip = New("Frame", {
                Position = UDim2.fromOffset(startX + tx, 11),
                Size = UDim2.fromOffset(0, 34),
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                ZIndex = 2,
                Parent = stage,
            })
            local titleLabel = Text(titleClip, titleText, {
                Position = UDim2.fromOffset(-fullW, 0),
                Size = UDim2.fromOffset(fullW, 34),
                Font = T.FontBlack,
                TextSize = 30,
                RawSize = true,
                TextColor3 = T.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            local subClip = New("Frame", {
                Position = UDim2.fromOffset(tx, 47),
                Size = UDim2.fromOffset(fullW, 18),
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                ZIndex = 2,
                Parent = stage,
            })
            local subLabel = Text(subClip, subText, {
                Position = UDim2.fromOffset(0, -18),
                Size = UDim2.fromOffset(fullW, 18),
                TextSize = 14,
                RawSize = true,
                TextColor3 = T.Accent,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTransparency = 1,
            })

            task.wait(0.15)

            fx(dim, { BackgroundTransparency = 0.18 }, 0.6, Enum.EasingStyle.Quad)
            if hasIcon then
                fx(icon, { ImageTransparency = 0 }, 0.6, Enum.EasingStyle.Quad)
                fx(scale, { Scale = 1 }, 0.9, Enum.EasingStyle.Back)
            end
            task.wait(hasIcon and 1.7 or 0.4)
            if hasIcon then
                fx(icon, { Position = UDim2.fromOffset(iconSize / 2, stageH / 2) }, 1.2)
            end
            fx(titleClip, { Position = UDim2.fromOffset(tx, 11), Size = UDim2.fromOffset(fullW, 34) }, 1.2)
            fx(titleLabel, { Position = UDim2.fromOffset(0, 0) }, 1.2)
            task.wait(0.9)
            fx(subLabel, { Position = UDim2.fromOffset(0, 0), TextTransparency = 0 }, 0.9)
            task.wait(2.4)
            fx(dim, { BackgroundTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
            if hasIcon then
                fx(icon, { ImageTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
            end
            fx(titleLabel, { TextTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
            fx(subLabel, { TextTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
            task.wait(0.7)
        end)
        local left = gui.Parent and gui:FindFirstChild("Intro")
        if left then
            left:Destroy()
        end
    end

    function NextUI:_Prune()
        local function keep(list, get)
            local w = 0
            for i = 1, #list do
                local e = list[i]
                local inst = get(e)
                if inst and inst:IsDescendantOf(game) then
                    w = w + 1
                    list[w] = e
                end
            end
            for i = #list, w + 1, -1 do
                list[i] = nil
            end
        end
        keep(self._binds, function(e)
            return e[1]
        end)
        keep(self._glass, function(e)
            return e[1]
        end)
        keep(self._glassLayers, function(e)
            return e[1]
        end)
        keep(self._tips, function(e)
            return e.label
        end)
        keep(self._index, function(e)
            return e.frame
        end)
        keep(self._scrollers, function(e)
            return e.holder
        end)
        local ps, pw = self._paints, 0
        for i = 1, #ps do
            local p = ps[i]
            if not p[2] or p[2]:IsDescendantOf(game) then
                pw = pw + 1
                ps[pw] = p
            end
        end
        for i = #ps, pw + 1, -1 do
            ps[i] = nil
        end
    end

    function NextUI:CreateWindow(o)
        o = o or {}
        if o.ToggleKey then
            self.ToggleKeys = { o.ToggleKey }
        end
        if o.ToggleKeys then
            self.ToggleKeys = o.ToggleKeys
        end
        if type(o.Themes) == "table" then
            self:AddThemes(o.Themes)
        end
        if o.Theme then
            self._wantTheme = o.Theme
            self:SetTheme(o.Theme)
        end
        if o.Glass ~= nil then
            self:SetGlass(o.Glass)
        end

        local parent = (gethui and gethui())
            or (pcall(function()
                return CoreGui.Name
            end) and CoreGui)
            or Players.LocalPlayer:WaitForChild("PlayerGui")
        local gui = New("ScreenGui", {
            Name = "NextUI",
            ResetOnSpawn = false,
            DisplayOrder = 2147483647,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            IgnoreGuiInset = true,
        })
        pcall(function()
            gui.OnTopOfCoreBlur = true
        end)
        if syn and syn.protect_gui then
            pcall(syn.protect_gui, gui)
        end
        gui.Parent = parent
        self.Gui = gui
        task.spawn(function()
            while gui.Parent do
                task.wait(6)
                pcall(NextUI._Prune, NextUI)
            end
        end)
        setupTooltip(gui)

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
        local tabW = o.TabWidth or 200
        local fullW, miniW = tabW, o.CollapsedWidth or 60
        local collapsed = false
        local collapseHooks = {}
        local setCollapsed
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
            main.Size = UDim2.fromOffset(math.min(current.X.Offset, fit.X), math.min(current.Y.Offset, fit.Y))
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
        local logoImg = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(36, 36),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Visible = false,
            Parent = logoClip,
        })
        local logoImgOk = false
        local function applyLogo()
            local showImg = collapsed and logoImgOk
            logoImg.Visible = showImg
            logoText.Visible = not showImg
        end
        task.spawn(function()
            logoImgOk = loadIcon(logoImg, INTRO_ICON)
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
        local headerTitle = Text(header, "", {
            Position = UDim2.fromOffset(52, 0),
            Size = UDim2.new(1, -(148 + searchW), 1, 0),
            TextColor3 = "$Sub",
            TextSize = 15,
            RichText = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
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
                setCollapsed(not collapsed)
            end)
            table.insert(NextUI._tips, { label = cbtn, text = "Collapse Sidebar", cut = true })
        end

        local content = New("Frame", {
            Position = UDim2.fromOffset(tabW + 1, 60),
            Size = UDim2.new(1, -(tabW + 1), 1, -84),
            BackgroundColor3 = "$Panel",
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = main,
        })

        local starsOn = o.Stars ~= false
        local starLayer = New("Frame", {
            Name = "Stars",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Active = false,
            Visible = starsOn,
            Parent = content,
        })
        local stars = {}
        for i = 1, math.max(1, math.floor(o.StarCount or 3)) do
            local f = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(80, 2),
                BackgroundColor3 = o.StarColor or "$Accent",
                BorderSizePixel = 0,
                BackgroundTransparency = 1,
                Visible = false,
                Parent = starLayer,
            }, {
                Corner(1),
                New("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(1, 0),
                    }),
                }),
            })
            stars[i] = { frame = f, wait = 2 + math.random() * 4 + i, active = false }
        end

        local function spawnStar(st)
            local sc = uiScaleOf(main)
            local w, h = content.AbsoluteSize.X / sc, content.AbsoluteSize.Y / sc
            if w < 10 or h < 10 then
                st.wait = 0.5
                return
            end
            local ang = math.rad(math.random(22, 52))
            local len = math.random(70, 130)
            local x, y
            if math.random() < 0.7 then
                x, y = math.random() * w * 1.1 - w * 0.1, -len * 0.5
            else
                x, y = -len * 0.5, math.random() * h * 0.6
            end
            st.dx, st.dy = math.cos(ang), math.sin(ang)
            st.x, st.y, st.dist, st.speed = x, y, 0, math.random(420, 700)
            st.total = math.min((w + len - x) / st.dx, (h + len - y) / st.dy)
            st.frame.Size = UDim2.fromOffset(len, 2)
            st.frame.Rotation = math.deg(ang)
            st.frame.BackgroundTransparency = 1
            st.frame.Position = UDim2.fromOffset(x, y)
            st.frame.Visible = true
            st.active = true
        end

        connect(RunService.RenderStepped, function(dt)
            if not starsOn or not main.Visible then
                return
            end
            dt = math.min(dt, 0.05)
            for _, st in ipairs(stars) do
                if st.active then
                    st.dist = st.dist + st.speed * dt
                    local p = st.dist / st.total
                    if p >= 1 then
                        st.active = false
                        st.frame.Visible = false
                        st.wait = 4 + math.random() * 7
                    else
                        st.frame.Position = UDim2.fromOffset(st.x + st.dx * st.dist, st.y + st.dy * st.dist)
                        st.frame.BackgroundTransparency = 1 - math.min(1, p * 8, (1 - p) * 5) * 0.9
                    end
                else
                    st.wait = st.wait - dt
                    if st.wait <= 0 then
                        spawnStar(st)
                    end
                end
            end
        end)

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
        local footerSubtitleLabel = Text(footer, o.SubTitle or "", {
            Size = UDim2.fromScale(1, 1),
            TextXAlignment = Enum.TextXAlignment.Center,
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

        setCollapsed = function(v, instant)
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
            applyLogo()
            if profileInfo then
                profileInfo.Visible = not collapsed
            end
            for _, fn in ipairs(collapseHooks) do
                fn(collapsed)
            end
        end
        setCollapsed(o.Collapsed == true or (o.Responsive ~= false and startFit.X < 640), true)

        if o.Resizable ~= false then
            local baseMin = o.MinSize
                or Vector2.new(math.max(520, math.floor(size.X * 0.72)), math.max(340, math.floor(size.Y * 0.72)))
            local grip = New("TextButton", {
                AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, -3, 1, -3),
                Size = UDim2.fromOffset(18, 18),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 25,
                Parent = main,
            })
            local dots = {}
            for _, p in ipairs({ { 12, 4 }, { 8, 8 }, { 12, 8 }, { 4, 12 }, { 8, 12 }, { 12, 12 } }) do
                table.insert(
                    dots,
                    New("Frame", {
                        Position = UDim2.fromOffset(p[1], p[2]),
                        Size = UDim2.fromOffset(2, 2),
                        BackgroundColor3 = "$Sub",
                        BorderSizePixel = 0,
                        ZIndex = 26,
                        Parent = grip,
                    }, { Corner(1) })
                )
            end
            local resizing, startMouse, startSize = false, Vector2.zero, size
            local function dotsColor(c)
                for _, d in ipairs(dots) do
                    Tween(d, { BackgroundColor3 = c })
                end
            end
            grip.MouseEnter:Connect(function()
                dotsColor(T.Accent)
            end)
            grip.MouseLeave:Connect(function()
                if not resizing then
                    dotsColor(T.Sub)
                end
            end)
            grip.InputBegan:Connect(function(i)
                if isPress(i) then
                    resizing = true
                    startMouse = Vector2.new(i.Position.X, i.Position.Y)
                    startSize = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
                end
            end)
            connect(UIS.InputChanged, function(i)
                if resizing and isMove(i) then
                    local d = (Vector2.new(i.Position.X, i.Position.Y) - startMouse) / uiScaleOf(main)
                    local maxSize = maxFit()
                    local minSize = Vector2.new(math.min(baseMin.X, maxSize.X), math.min(baseMin.Y, maxSize.Y))
                    main.Size = UDim2.fromOffset(
                        math.clamp(startSize.X + d.X, minSize.X, maxSize.X),
                        math.clamp(startSize.Y + d.Y, minSize.Y, maxSize.Y)
                    )
                end
            end)
            connect(UIS.InputEnded, function(i)
                if resizing and isPress(i) then
                    resizing = false
                    dotsColor(T.Sub)
                end
            end)
        end

        local dragging, dragStart, startPos
        local function dragZone(frame)
            frame.InputBegan:Connect(function(i)
                if isPress(i) then
                    dragging, dragStart, startPos = true, i.Position, main.Position
                end
            end)
        end
        dragZone(header)
        dragZone(logo)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = (i.Position - dragStart) / uiScaleOf(main)
                main.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                clampMain()
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = false
                snapMain()
            end
        end)

        local win = { Tabs = {}, Visible = true, Gui = gui }
        win._main, win._scale = main, scale
        table.insert(self.Windows, win)
        -- Nota: Actualiza el pie sin recrear la ventana al cambiar el idioma.
        function win:SetSubTitle(title)
            footerSubtitleLabel.Text = TC(title or "")
        end

        main.Visible = false
        win.Visible = false
        win._intro = true

        local function control(iconName, x, cb)
            local b = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, x, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local ic = Icon(
                b,
                iconName,
                16,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
            )
            b.MouseEnter:Connect(function()
                Tween(b, { BackgroundTransparency = 0 })
                Tween(ic, { ImageColor3 = T.Text })
            end)
            b.MouseLeave:Connect(function()
                Tween(b, { BackgroundTransparency = 1 })
                Tween(ic, { ImageColor3 = T.Sub })
            end)
            b.MouseButton1Click:Connect(cb)
        end
        local pickerOverlay
        local function closePicker()
            local ov = pickerOverlay
            if not ov then
                return
            end
            pickerOverlay = nil
            NextUI._glassPaint = nil
            local pop = ov:FindFirstChild("Popup")
            local sc = pop and pop:FindFirstChildOfClass("UIScale")
            if sc then
                Tween(sc, { Scale = 0.9 }, 0.1)
            end
            task.delay(0.1, function()
                ov:Destroy()
            end)
        end

        local function openPicker()
            if pickerOverlay then
                closePicker()
                return
            end
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 30,
                Parent = main,
            })
            pickerOverlay = ov
            ov.MouseButton1Click:Connect(closePicker)
            local pop = New("Frame", {
                Name = "Popup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -14, 0, 58),
                Size = UDim2.fromOffset(350, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = pop })
            Tween(sc, { Scale = 1 }, 0.14)
            local title = Text(
                pop,
                NextUI:Localize("themeTitle", "Theme"),
                { Size = UDim2.new(1, 0, 0, 24), Font = T.FontBold, TextSize = 12, TextColor3 = "$Sub", ZIndex = 32 }
            )
            Pad(8, 0, 0, 0).Parent = title
            local grid = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = pop,
            }, {
                New("UIGridLayout", {
                    CellSize = UDim2.new(0.5, -2, 0, 34),
                    CellPadding = UDim2.fromOffset(4, 4),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })
            local slot = 0
            for _, name in ipairs(ThemeOrder) do
                local th = Themes[name]
                if th then
                    local active = NextUI.ThemeName == name
                    slot = slot + 1
                    local item = New("TextButton", {
                        BackgroundColor3 = "$Hover",
                        BackgroundTransparency = active and 0.35 or 1,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 32,
                        LayoutOrder = slot,
                        Parent = grid,
                    }, { Corner(6) })
                    local chips = New("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new(0, 10, 0.5, 0),
                        Size = UDim2.fromOffset(36, 16),
                        BackgroundTransparency = 1,
                        ZIndex = 33,
                        Parent = item,
                    }, {
                        New("UIListLayout", {
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 2),
                            SortOrder = Enum.SortOrder.LayoutOrder,
                        }),
                    })
                    for _, c in ipairs({ th.Window, th.Hover, th.Accent }) do
                        New("Frame", {
                            Size = UDim2.fromOffset(10, 16),
                            BackgroundColor3 = c,
                            BorderSizePixel = 0,
                            ZIndex = 33,
                            Parent = chips,
                        }, { Corner(3), New("UIStroke", { Color = th.Border, Thickness = 1 }) })
                    end
                    Text(
                        item,
                        NextUI:Localize("themeNames." .. name, name),
                        { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -86, 1, 0), ZIndex = 33 }
                    )
                    if active then
                        Icon(
                            item,
                            "check",
                            14,
                            "Accent",
                            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 33 }
                        )
                    end
                    item.MouseEnter:Connect(function()
                        if not active then
                            Tween(item, { BackgroundTransparency = 0.6 })
                        end
                    end)
                    item.MouseLeave:Connect(function()
                        if not active then
                            Tween(item, { BackgroundTransparency = 1 })
                        end
                    end)
                    item.MouseButton1Click:Connect(function()
                        NextUI:SetTheme(name)
                        closePicker()
                    end)
                end
            end

            NextUI:_CustomPanel(ov, closePicker, {})

            local glassRow = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 0.6,
                AutoButtonColor = false,
                Text = "",
                ZIndex = 32,
                LayoutOrder = 2,
                Parent = pop,
            }, { Corner(6) })
            Icon(
                glassRow,
                "layers",
                14,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
            )
            Text(
                glassRow,
                NextUI:Localize("glass", "Glass"),
                { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 33 }
            )
            local gTrack = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(34, 18),
                BackgroundColor3 = NextUI._glassEnabled and T.Accent or T.Off,
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = glassRow,
            }, { Corner(9) })
            local gKnob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = NextUI._glassEnabled and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = gTrack,
            }, { Corner(7) })
            NextUI._glassPaint = function()
                if not gTrack.Parent then
                    return
                end
                Tween(gTrack, { BackgroundColor3 = NextUI._glassEnabled and T.Accent or T.Off })
                Tween(
                    gKnob,
                    { Position = NextUI._glassEnabled and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }
                )
            end
            glassRow.MouseButton1Click:Connect(function()
                NextUI:SetGlass(not NextUI._glassEnabled)
            end)
        end

        local function openPanel(width, build)
            if pickerOverlay then
                closePicker()
                return
            end
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 30,
                Parent = main,
            })
            pickerOverlay = ov
            ov.MouseButton1Click:Connect(closePicker)
            local pop = New("Frame", {
                Name = "Popup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -14, 0, 58),
                Size = UDim2.fromOffset(width, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = pop })
            Tween(sc, { Scale = 1 }, 0.14)
            build(pop)
        end

        local function switchRow(parent, iconName, label, order, get, click)
            local btn = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 0.6,
                AutoButtonColor = false,
                Text = "",
                ZIndex = 32,
                LayoutOrder = order,
                Parent = parent,
            }, { Corner(6) })
            Icon(
                btn,
                iconName,
                14,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
            )
            Text(btn, label, { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 33 })
            local on0 = get()
            local track = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(34, 18),
                BackgroundColor3 = on0 and T.Accent or T.Off,
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = btn,
            }, { Corner(9) })
            local knob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = on0 and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = track,
            }, { Corner(7) })
            btn.MouseButton1Click:Connect(click)
            return function()
                if not track.Parent then
                    return
                end
                local on = get()
                Tween(track, { BackgroundColor3 = on and T.Accent or T.Off })
                Tween(knob, { Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
            end
        end

        local function openSettings()
            openPanel(350, function(pop)
                local title = Text(pop, NextUI:Localize("settingsTitle", "Settings"), {
                    Size = UDim2.new(1, 0, 0, 24),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    ZIndex = 32,
                })
                Pad(8, 0, 0, 0).Parent = title
                local grid = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    ZIndex = 32,
                    Parent = pop,
                }, {
                    New("UIGridLayout", {
                        CellSize = UDim2.new(0.5, -2, 0, 34),
                        CellPadding = UDim2.fromOffset(4, 4),
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }),
                })
                local items, slot = {}, 0
                for _, name in ipairs(ThemeOrder) do
                    local th = Themes[name]
                    if th then
                        slot = slot + 1
                        local item = New("TextButton", {
                            BackgroundColor3 = "$Hover",
                            BackgroundTransparency = NextUI.ThemeName == name and 0.35 or 1,
                            AutoButtonColor = false,
                            Text = "",
                            ZIndex = 32,
                            LayoutOrder = slot,
                            Parent = grid,
                        }, { Corner(6) })
                        local chips = New("Frame", {
                            AnchorPoint = Vector2.new(0, 0.5),
                            Position = UDim2.new(0, 10, 0.5, 0),
                            Size = UDim2.fromOffset(36, 16),
                            BackgroundTransparency = 1,
                            ZIndex = 33,
                            Parent = item,
                        }, {
                            New("UIListLayout", {
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 2),
                                SortOrder = Enum.SortOrder.LayoutOrder,
                            }),
                        })
                        for _, c in ipairs({ th.Window, th.Hover, th.Accent }) do
                            New("Frame", {
                                Size = UDim2.fromOffset(10, 16),
                                BackgroundColor3 = c,
                                BorderSizePixel = 0,
                                ZIndex = 33,
                                Parent = chips,
                            }, {
                                Corner(3),
                                New("UIStroke", { Color = th.Border, Thickness = 1 }),
                            })
                        end
                        Text(
                            item,
                            NextUI:Localize("themeNames." .. name, name),
                            { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -86, 1, 0), ZIndex = 33 }
                        )
                        local check = Icon(item, "check", 14, "Accent", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -10, 0.5, 0),
                            ZIndex = 33,
                            ImageTransparency = NextUI.ThemeName == name and 0 or 1,
                        })
                        items[name] = { btn = item, check = check }
                        item.MouseEnter:Connect(function()
                            if NextUI.ThemeName ~= name then
                                Tween(item, { BackgroundTransparency = 0.6 })
                            end
                        end)
                        item.MouseLeave:Connect(function()
                            if NextUI.ThemeName ~= name then
                                Tween(item, { BackgroundTransparency = 1 })
                            end
                        end)
                        item.MouseButton1Click:Connect(function()
                            NextUI:SetTheme(name)
                        end)
                    end
                end

                NextUI:_CustomPanel(pop.Parent, nil, items)

                local function paintThemes()
                    for name, it in pairs(items) do
                        local on = NextUI.ThemeName == name
                        Tween(it.btn, { BackgroundTransparency = on and 0.35 or 1 })
                        Tween(it.check, { ImageTransparency = on and 0 or 1 })
                    end
                end

                local paintAll
                local pGlass = switchRow(pop, "layers", NextUI:Localize("glass", "Glass"), 2, function()
                    return NextUI._glassEnabled
                end, function()
                    NextUI:SetGlass(not NextUI._glassEnabled)
                end)
                local pBlur = switchRow(pop, "droplet", NextUI:Localize("glassBlur", "Glass Blur"), 3, function()
                    return NextUI.GlassBlur ~= false
                end, function()
                    NextUI:SetGlassBlur(not (NextUI.GlassBlur ~= false))
                    paintAll()
                end)
                local pKeys = switchRow(pop, "keyboard", NextUI:Localize("keybindList", "Keybind List"), 4, function()
                    local k = NextUI.KeybindList
                    return k ~= nil and not k._dead and k.Visible
                end, function()
                    local k = NextUI.KeybindList
                    if k and not k._dead then
                        k:Toggle()
                    else
                        NextUI:CreateKeybindList()
                    end
                    paintAll()
                end)
                paintAll = function()
                    paintThemes()
                    pGlass()
                    pBlur()
                    pKeys()
                end
                NextUI._glassPaint = paintAll

                local dc = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 34),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.82,
                    AutoButtonColor = false,
                    Text = "",
                    ZIndex = 32,
                    LayoutOrder = 5,
                    Parent = pop,
                }, {
                    Corner(6),
                    New(
                        "UIStroke",
                        { Color = "$Accent", Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
                    ),
                })
                Icon(
                    dc,
                    "message-square",
                    14,
                    "Accent",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
                )
                Text(dc, NextUI:Localize("copyDiscordInvite", "Copy Discord Invite"), {
                    Position = UDim2.fromOffset(36, 0),
                    Size = UDim2.new(1, -48, 1, 0),
                    TextColor3 = "$Accent",
                    ZIndex = 33,
                })
                dc.MouseButton1Click:Connect(function()
                    local copy = setclipboard or toclipboard
                    if copy then
                        pcall(copy, "https://discord.gg/vzQ67zmmm")
                        NextUI:Success(
                            NextUI:Localize("copied", "Copied"),
                            NextUI:Localize("discordInviteCopied", "Discord invite copied to the clipboard.")
                        )
                    else
                        NextUI:Warning(
                            NextUI:Localize("notSupported", "Not supported"),
                            NextUI:Localize("noSetclipboard", "Your executor does not provide setclipboard.")
                        )
                    end
                end)
            end)
        end

        local function favKey(e)
            return tostring(e.ctx.tabName) .. "|" .. tostring(e.ctx.section or "") .. "|" .. tostring(e.title)
        end

        local function openFavorites()
            openPanel(380, function(pop)
                local title = Text(pop, "Favorites", {
                    Size = UDim2.new(1, 0, 0, 24),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    ZIndex = 32,
                })
                Pad(8, 0, 0, 0).Parent = title
                local sbox = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 30),
                    BackgroundColor3 = "$Element",
                    LayoutOrder = 1,
                    ZIndex = 32,
                    Parent = pop,
                }, { Corner(6), Stroke("Border", 0.3) })
                Icon(
                    sbox,
                    "search",
                    14,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), ZIndex = 33 }
                )
                local input = New("TextBox", {
                    Position = UDim2.fromOffset(30, 0),
                    Size = UDim2.new(1, -38, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    PlaceholderText = NextUI:Localize("favoritesSearchPlaceholder", "Search to add favorites..."),
                    PlaceholderColor3 = "$Sub",
                    Font = T.Font,
                    TextSize = 12,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    ZIndex = 33,
                    Parent = sbox,
                })
                local wrap = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 250),
                    BackgroundTransparency = 1,
                    LayoutOrder = 2,
                    ZIndex = 32,
                    Parent = pop,
                })
                local list = New("ScrollingFrame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 32,
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.new(),
                    Parent = wrap,
                }, { List(4), Pad(0, 0, 8, 0) })
                Scroller(list)

                local function jumpTo(e)
                    closePicker()
                    e.ctx.tab:Select()
                    local changed = e.ctx.reveal and e.ctx.reveal()
                    task.delay(changed and 0.28 or 0.08, function()
                        local page = e.ctx.tab._page
                        if not page or not e.frame.Parent then
                            return
                        end
                        local y = (e.frame.AbsolutePosition.Y - page.AbsolutePosition.Y) / uiScaleOf(main)
                            + page.CanvasPosition.Y
                            - 24
                        page.CanvasPosition = Vector2.new(0, math.max(0, y))
                        local fl = New("Frame", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = "$Accent",
                            BackgroundTransparency = 0.7,
                            BorderSizePixel = 0,
                            ZIndex = 3,
                            Parent = e.frame,
                        }, { Corner(5) })
                        Tween(fl, { BackgroundTransparency = 1 }, 0.9)
                        task.delay(0.95, function()
                            fl:Destroy()
                        end)
                    end)
                end

                local function rebuild()
                    for _, c in ipairs(list:GetChildren()) do
                        if c:IsA("GuiObject") then
                            c:Destroy()
                        end
                    end
                    local q = input.Text:lower():match("^%s*(.-)%s*$")
                    local n = 0
                    for _, e in ipairs(NextUI._index) do
                        if e.ctx.win == win and e.frame.Parent and e.visible ~= false then
                            local key = favKey(e)
                            local fav = NextUI.Favorites[key] == true
                            local hay = (e.title .. " " .. tostring(e.desc or "")):lower()
                            local match = (q == "" and fav) or (q ~= "" and hay:find(q, 1, true) ~= nil)
                            if match and n < 60 then
                                n = n + 1
                                local b = New("TextButton", {
                                    Size = UDim2.new(1, 0, 0, 40),
                                    BackgroundColor3 = "$Element",
                                    AutoButtonColor = false,
                                    Text = "",
                                    ZIndex = 33,
                                    LayoutOrder = n,
                                    Parent = list,
                                }, { Corner(5), Stroke("Border", 0.3) })
                                Text(b, e.title, {
                                    Position = UDim2.fromOffset(12, 4),
                                    Size = UDim2.new(1, -50, 0, 18),
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    ZIndex = 34,
                                })
                                Text(b, TC(e.ctx.tabName) .. (e.ctx.section and (" > " .. TC(e.ctx.section)) or ""), {
                                    Position = UDim2.fromOffset(12, 22),
                                    Size = UDim2.new(1, -50, 0, 14),
                                    TextSize = 11,
                                    TextColor3 = "$Sub",
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    ZIndex = 34,
                                })
                                local star = New("TextButton", {
                                    AnchorPoint = Vector2.new(1, 0.5),
                                    Position = UDim2.new(1, -6, 0.5, 0),
                                    Size = UDim2.fromOffset(28, 28),
                                    BackgroundTransparency = 1,
                                    Text = "",
                                    ZIndex = 35,
                                    Parent = b,
                                })
                                Icon(star, "star", 16, fav and "Accent" or "Sub", {
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    ZIndex = 36,
                                    ImageTransparency = fav and 0 or 0.4,
                                })
                                star.MouseButton1Click:Connect(function()
                                    NextUI:ToggleFavorite(key)
                                    rebuild()
                                end)
                                b.MouseButton1Click:Connect(function()
                                    jumpTo(e)
                                end)
                            end
                        end
                    end
                    if n == 0 then
                        Text(
                            list,
                            q == "" and "No favorites yet. Search above and click the star to add one." or "No results",
                            {
                                Size = UDim2.new(1, 0, 0, 40),
                                TextWrapped = true,
                                TextColor3 = "$Sub",
                                TextSize = 12,
                                ZIndex = 33,
                            }
                        )
                    end
                end
                input:GetPropertyChangedSignal("Text"):Connect(rebuild)
                rebuild()
            end)
        end

        function win:OpenStyleSettings()
            openSettings()
        end
        function win:OpenFavorites()
            openFavorites()
        end
        if o.ThemePicker ~= false then
            control("palette", -78, openPicker)
        end
        control("minus", -46, function()
            win:Toggle(false)
        end)
        control("x", -14, function()
            if NextUI:GetQuitSkip() then
                NextUI:Destroy()
                return
            end
            win:Dialog({
                Title = NextUI:Localize("quitTitle", "Quit?"),
                Content = NextUI:Localize("quitContent", "Do you want to close the UI?"),
                Check = { Title = NextUI:Localize("dontAskAgain", "Don't ask again") },
                Buttons = {
                    {
                        Title = NextUI:Localize("quitButton", "Quit"),
                        Primary = true,
                        Callback = function(skip)
                            if skip then
                                NextUI:SetQuitSkip(true)
                            end
                            NextUI:Destroy()
                        end,
                    },
                    { Title = NextUI:Localize("cancelButton", "Cancel") },
                },
            })
        end)

        function win:Toggle(state)
            if self._intro then
                if state ~= nil then
                    self._queued = state
                end
                return
            end
            if state == nil then
                state = not self.Visible
            end
            self.Visible = state
            updateBlur()
            if state then
                main.Visible = true
                scale.Scale = 0.94
                Tween(scale, { Scale = 1 }, 0.18)
                task.delay(0.2, snapMain)
            else
                NextUI._toggleDrop(nil)
                closePicker()
                Tween(scale, { Scale = 0.94 }, 0.12)
                task.delay(0.12, function()
                    if not win.Visible then
                        main.Visible = false
                    end
                end)
            end
        end

        function win:SetStars(v)
            starsOn = v and true or false
            starLayer.Visible = starsOn
            if not starsOn then
                for _, st in ipairs(stars) do
                    st.active = false
                    st.frame.Visible = false
                    st.wait = 0.5 + math.random() * 2
                end
            end
        end

        function win:GetStars()
            return starsOn
        end

        function win:SelectTab(i)
            if self.Tabs[i] then
                self.Tabs[i]:Select()
            end
        end

        installDialog(win, main)

        local searchBox
        NextUI:On("LocalizationChanged", function()
            if searchBox and searchBox.Parent then
                searchBox.PlaceholderText = NextUI:Localize("searchPlaceholder", "Search...")
            end
        end)
        if o.Search ~= false then
            local boxStroke = Stroke("Border", 0.3)
            local collapsedW = 30
            local expanded, hovering = false, false
            local box = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, o.ThemePicker ~= false and -114 or -82, 0.5, 0),
                Size = UDim2.fromOffset(collapsedW, 30),
                BackgroundColor3 = "$Element",
                ClipsDescendants = true,
                Parent = header,
            }, { Corner(6), boxStroke })
            Icon(box, "search", 14, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
            searchBox = New("TextBox", {
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -58, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                PlaceholderText = NextUI:Localize("searchPlaceholder", "Search..."),
                PlaceholderColor3 = "$Sub",
                Font = T.Font,
                TextSize = 12,
                TextColor3 = "$Text",
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                ClipsDescendants = true,
                Parent = box,
            })
            local clear = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -6, 0.5, 0),
                Size = UDim2.fromOffset(20, 20),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Visible = false,
                ZIndex = 2,
                Parent = box,
            }, { Corner(5) })
            local clearIc = Icon(
                clear,
                "x",
                12,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }
            )
            if not clearIc.Visible then
                Text(clear, "x", {
                    Size = UDim2.fromScale(1, 1),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextColor3 = "$Sub",
                    ZIndex = 3,
                })
            end
            clear.MouseEnter:Connect(function()
                Tween(clear, { BackgroundTransparency = 0 })
            end)
            clear.MouseLeave:Connect(function()
                Tween(clear, { BackgroundTransparency = 1 })
            end)
            local hint = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = "$Card",
                ZIndex = 2,
                Parent = box,
            }, { Corner(4), Stroke("Border", 0.2) })
            Text(hint, "/", {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextSize = 11,
                TextColor3 = "$Sub",
                Font = T.FontBold,
                ZIndex = 3,
            })
            local function updateAux()
                local want = hovering or searchBox:IsFocused() or searchBox.Text ~= ""
                if want ~= expanded then
                    expanded = want
                    Tween(box, { Size = UDim2.fromOffset(expanded and searchW or collapsedW, 30) }, 0.22)
                end
                searchBox.PlaceholderText = expanded and "Search..." or ""
                clear.Visible = expanded and searchBox.Text ~= ""
                hint.Visible = expanded and searchBox.Text == "" and not searchBox:IsFocused()
            end
            updateAux()

            connect(UIS.InputChanged, function(i)
                if i.UserInputType ~= Enum.UserInputType.MouseMovement then
                    return
                end
                local over = win.Visible and inside(box, Vector2.new(i.Position.X, i.Position.Y)) or false
                if over ~= hovering then
                    hovering = over
                    updateAux()
                end
            end)

            local results = New("ScrollingFrame", {
                Name = "SearchResults",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Panel",
                GlassKey = "Popup",
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 10,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = content,
            }, { List(6), Pad(20, 18, 20, 20) })
            Scroller(results, true)

            local function flash(frame)
                local fl = New("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.7,
                    BorderSizePixel = 0,
                    ZIndex = 3,
                    Parent = frame,
                }, { Corner(5) })
                Tween(fl, { BackgroundTransparency = 1 }, 0.9)
                task.delay(0.95, function()
                    fl:Destroy()
                end)
            end

            local function jump(e)
                local page = e.ctx.tab._page
                if not page or not e.frame.Parent then
                    return
                end
                local y = (e.frame.AbsolutePosition.Y - page.AbsolutePosition.Y) / uiScaleOf(main)
                    + page.CanvasPosition.Y
                    - 24
                page.CanvasPosition = Vector2.new(0, math.max(0, y))
                flash(e.frame)
            end

            local function esc(s)
                return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
            end
            local function hl(text, q)
                text = tostring(text)
                local low, out, pos = text:lower(), {}, 1
                local col = "#" .. T.Accent:ToHex()
                while true do
                    local a, b = low:find(q, pos, true)
                    if not a then
                        break
                    end
                    table.insert(out, esc(text:sub(pos, a - 1)))
                    table.insert(out, '<font color="' .. col .. '"><b>' .. esc(text:sub(a, b)) .. "</b></font>")
                    pos = b + 1
                end
                table.insert(out, esc(text:sub(pos)))
                return table.concat(out)
            end

            local rows, selIdx = {}, 0
            local function setSel(i, scrollTo)
                selIdx = i
                for n, r in ipairs(rows) do
                    local on = n == i
                    Tween(r.btn, { BackgroundColor3 = on and T.Hover or T.Element }, 0.08)
                    Tween(r.bar, { BackgroundTransparency = on and 0 or 0.6 }, 0.08)
                end
                if scrollTo and rows[i] then
                    local k = uiScaleOf(main)
                    local top = (rows[i].btn.AbsolutePosition.Y - results.AbsolutePosition.Y) / k
                    local vh = results.AbsoluteWindowSize.Y / k
                    if top < 8 then
                        results.CanvasPosition = Vector2.new(0, math.max(0, results.CanvasPosition.Y + top - 8))
                    elseif top + 46 > vh - 8 then
                        results.CanvasPosition = Vector2.new(0, results.CanvasPosition.Y + top + 46 - vh + 8)
                    end
                end
            end

            local function go(e)
                searchBox:ReleaseFocus()
                searchBox.Text = ""
                e.ctx.tab:Select()
                local changed = e.ctx.reveal and e.ctx.reveal()
                task.delay(changed and 0.28 or 0.08, function()
                    jump(e)
                end)
            end

            local function refresh()
                for _, c in ipairs(results:GetChildren()) do
                    if c:IsA("GuiObject") then
                        c:Destroy()
                    end
                end
                rows, selIdx = {}, 0
                local raw = searchBox.Text or ""
                local q = raw:lower():match("^%s*(.-)%s*$")
                results.Visible = q ~= ""
                content:SetAttribute("Covered", results.Visible)
                if q == "" then
                    return
                end
                NextUI._toggleDrop(nil)
                local n = 0
                for _, e in ipairs(NextUI._index) do
                    if e.ctx.win == win and e.frame.Parent and e.visible ~= false then
                        local hay = (e.title .. " " .. tostring(e.desc or "")):lower()
                        if hay:find(q, 1, true) then
                            n = n + 1
                            local idx = n
                            local b = New("TextButton", {
                                Size = UDim2.new(1, 0, 0, 46),
                                BackgroundColor3 = "$Element",
                                AutoButtonColor = false,
                                Text = "",
                                LayoutOrder = n,
                                Parent = results,
                            }, { Corner(5), Stroke("Border", 0.3) })
                            local bar = New("Frame", {
                                AnchorPoint = Vector2.new(0, 0.5),
                                Position = UDim2.new(0, 0, 0.5, 0),
                                Size = UDim2.fromOffset(3, 24),
                                BackgroundColor3 = "$Accent",
                                BackgroundTransparency = 0.6,
                                BorderSizePixel = 0,
                                Parent = b,
                            }, { Corner(2) })
                            Text(b, hl(e.title, q), {
                                Position = UDim2.fromOffset(14, 5),
                                Size = UDim2.new(1, -28, 0, 18),
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                RichText = true,
                            })
                            local path = TC(e.ctx.tabName) .. (e.ctx.section and (" > " .. TC(e.ctx.section)) or "")
                            local descHit = e.desc and tostring(e.desc):lower():find(q, 1, true)
                            Text(b, esc(path) .. (descHit and ("  -  " .. hl(e.desc, q)) or ""), {
                                Position = UDim2.fromOffset(14, 25),
                                Size = UDim2.new(1, -28, 0, 14),
                                TextSize = 11,
                                TextColor3 = "$Sub",
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                RichText = true,
                            })
                            rows[n] = { btn = b, bar = bar, entry = e }
                            b.MouseEnter:Connect(function()
                                setSel(idx)
                            end)
                            b.MouseButton1Click:Connect(function()
                                go(e)
                            end)
                            if n >= 50 then
                                break
                            end
                        end
                    end
                end
                if n == 0 then
                    Text(results, 'No results for "' .. raw .. '"', {
                        Size = UDim2.new(1, 0, 0, 30),
                        TextColor3 = "$Sub",
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                else
                    setSel(1)
                end
            end

            local swallowUntil = 0
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if os.clock() < swallowUntil and searchBox.Text == "/" then
                    swallowUntil = 0
                    searchBox.Text = ""
                    return
                end
                updateAux()
                refresh()
            end)
            searchBox.Focused:Connect(function()
                Tween(boxStroke, { Color = T.Accent, Transparency = 0 })
                updateAux()
            end)
            searchBox.FocusLost:Connect(function(enter, input)
                Tween(boxStroke, { Color = T.Border, Transparency = 0.3 })
                updateAux()
                if enter then
                    if results.Visible and rows[selIdx] then
                        go(rows[selIdx].entry)
                    end
                elseif input and input.KeyCode == Enum.KeyCode.Escape then
                    searchBox.Text = ""
                end
            end)
            clear.MouseButton1Click:Connect(function()
                searchBox.Text = ""
                searchBox:CaptureFocus()
            end)

            connect(UIS.InputBegan, function(i, gp)
                if not win.Visible or win._intro then
                    return
                end
                if searchBox:IsFocused() then
                    if #rows > 0 then
                        if i.KeyCode == Enum.KeyCode.Down then
                            setSel(math.min(#rows, selIdx + 1), true)
                        elseif i.KeyCode == Enum.KeyCode.Up then
                            setSel(math.max(1, selIdx - 1), true)
                        end
                    end
                    return
                end
                if
                    i.KeyCode == Enum.KeyCode.Slash
                    and not gp
                    and not UIS:GetFocusedTextBox()
                    and not NextUI._listening
                then
                    swallowUntil = os.clock() + 0.25
                    searchBox:CaptureFocus()
                end
            end)
            win._clearSearch = function()
                if searchBox.Text ~= "" then
                    searchBox.Text = ""
                end
            end
            win.FocusSearch = function()
                searchBox:CaptureFocus()
            end
        end

        local order = 0
        local function nextOrder()
            order = order + 1
            return order
        end

        local function richEsc(x)
            return (tostring(x):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
        end
        local crumbTab, crumbSec = "", nil
        local function renderCrumb()
            if crumbSec then
                local sub, txt = "#" .. T.Sub:ToHex(), "#" .. T.Text:ToHex()
                headerTitle.Text = string.format(
                    '<font color="%s">%s  &gt;</font>  <font color="%s">%s</font>',
                    sub,
                    richEsc(TC(crumbTab)),
                    txt,
                    richEsc(TC(crumbSec))
                )
            else
                headerTitle.Text = richEsc(TC(crumbTab))
            end
        end
        NextUI:_AddPaint(renderCrumb, headerTitle)
        local function setCrumb(tabName, secName)
            crumbTab, crumbSec = tabName, secName
            renderCrumb()
        end
        local function updateCrumb(tab)
            if win._current ~= tab or not tab._sections then
                return
            end
            local top = tab._page.AbsolutePosition.Y + 6 * scale.Scale
            local best, bestY
            for _, sct in ipairs(tab._sections) do
                local fr = sct.frame
                if fr.Parent then
                    local y = fr.AbsolutePosition.Y
                    if y <= top and y + fr.AbsoluteSize.Y > top and (not bestY or y > bestY) then
                        best, bestY = sct, y
                    end
                end
            end
            local name = best and best.title or nil
            if name ~= crumbSec then
                setCrumb(crumbTab, name)
            end
        end

        function win:SetSidebar(v)
            setCollapsed(v)
        end
        function win:ToggleSidebar()
            setCollapsed(not collapsed)
        end

        function win:AddWindow(a)
            return NextUI:AddWindow(a)
        end
        function win:IsSidebarCollapsed()
            return collapsed
        end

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
            apply(collapsed)
        end

        function win:AddTab(a, icon, parent)
            local name = type(a) == "table" and (a.Title or a.Name) or a
            if type(a) == "table" then
                icon = a.Icon
            end
            local tab = {}
            tab._name, tab._icon, tab._parent = name, icon, parent
            tab._badge = type(a) == "table" and a.Badge or nil
            tab._ctx = {
                win = win,
                tab = tab,
                tabName = parent and (tostring(parent._name) .. " > " .. tostring(name)) or name,
            }
            local btn = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 40),
                BackgroundColor3 = "$Element",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = nextOrder(),
                Visible = parent == nil,
                Parent = side,
            }, { Corner(5) })
            local pill = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(3, 0),
                BackgroundColor3 = "$Accent",
                BorderSizePixel = 0,
                Parent = btn,
            }, { Corner(2) })
            local label = Text(btn, TC(name), {
                Position = UDim2.fromOffset(icon and 44 or 16, 0),
                Size = UDim2.new(1, icon and -52 or -24, 1, 0),
                TextColor3 = T.Sub,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            attachTip(label, TC(name))
            local img
            if icon then
                img = Icon(
                    btn,
                    icon,
                    18,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0) }
                )
            end
            local tabBadge, tabBw = Badge(btn, type(a) == "table" and a.Badge or nil)
            if tabBadge then
                tabBadge.AnchorPoint = Vector2.new(1, 8 / 15)
                tabBadge.Position = UDim2.new(1, -10, 0.5, 0)
                label.Size = UDim2.new(1, (icon and -52 or -24) - (tabBw + 6), 1, 0)
            end

            local expandedPos, expandedSize = label.Position, label.Size
            local tipEntry = { label = btn, text = TC(name), cut = false }
            table.insert(NextUI._tips, tipEntry)
            local plainText = label.Text
            local firstChar = (TC(name):match("^" .. utf8.charpattern) or "?"):upper()
            local function applyCollapse(c)
                tipEntry.cut = c
                if tabBadge then
                    tabBadge.Visible = not c
                end
                if icon then
                    label.Visible = not c
                    Tween(img, { Position = UDim2.new(0, c and 9 or 16, 0.5, 0) }, 0.2)
                else
                    label.Text = c and firstChar or plainText
                    label.TextXAlignment = c and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
                    label.Position = c and UDim2.fromOffset(0, 0) or expandedPos
                    label.Size = c and UDim2.fromScale(1, 1) or expandedSize
                end
            end
            table.insert(collapseHooks, applyCollapse)
            applyCollapse(collapsed)

            local page = New("ScrollingFrame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Visible = false,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = "$Accent",
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = content,
            }, { List(14), Pad(20, 18, 20, 20) })
            tab._page = page
            tab._setPage = function(v)
                page.Visible = v
            end
            local SUBH = 42
            if parent then
                page.Position = UDim2.fromOffset(0, SUBH)
                page.Size = UDim2.new(1, 0, 1, -SUBH)
            end
            tab._sections = {}
            Scroller(page)
            page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                updateCrumb(tab)
            end)
            page:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
                updateCrumb(tab)
            end)
            local full = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = false,
                LayoutOrder = 1,
                Parent = page,
            }, { List(14) })
            local cols = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                Parent = page,
            }, {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 14),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Top,
                }),
            })
            local function column(idx)
                return New("Frame", {
                    Size = UDim2.new(0.5, -7, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = idx,
                    Parent = cols,
                }, { List(14) })
            end
            local colL, colR = column(1), column(2)
            local columnCards = {}
            local function layoutColumns()
                local compact = o.Responsive ~= false and page.AbsoluteSize.X / math.max(uiScaleOf(main), 0.01) < 600
                local layout = cols:FindFirstChildOfClass("UIListLayout")
                layout.FillDirection = compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
                colL.Size = compact and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -7, 0, 0)
                colR.Size = colL.Size
                for _, entry in ipairs(columnCards) do
                    entry.card.Parent = compact and colL or entry.column
                end
            end
            connect(page:GetPropertyChangedSignal("AbsoluteSize"), layoutColumns)
            layoutColumns()

            local selected = false
            local function paint()
                Tween(btn, { BackgroundTransparency = selected and glassAlpha("Element", 0) or 1 })
                Tween(pill, { Size = UDim2.fromOffset(3, selected and 22 or 0) })
                Tween(label, { TextColor3 = selected and T.Text or T.Sub })
                if img then
                    Tween(img, { ImageColor3 = selected and T.Accent or T.Sub })
                end
            end
            local subs, bar, strip, barItems = {}, nil, nil, {}
            local noMain = type(a) == "table" and a.MainTab == false
            tab._subs = subs
            -- Nota: Permite actualizar el nombre de pestaña al cambiar de idioma.
            function tab:SetTitle(title)
                name = tostring(title or "")
                tab._name = name
                tab._ctx.tabName = parent and (tostring(parent._name) .. " > " .. name) or name
                plainText = TC(name)
                firstChar = (plainText:match("^" .. utf8.charpattern) or "?"):upper()
                label.Text = tipEntry.cut and firstChar or plainText
                tipEntry.text = plainText
                for _, sub in ipairs(subs) do
                    sub._ctx.tabName = tostring(name) .. " > " .. tostring(sub._name)
                end
                for _, section in ipairs(tab._sections) do
                    if section.ctx then
                        section.ctx.tabName = tab._ctx.tabName
                    end
                end
                local current = win._current
                if current == tab or (current and current._parent == tab) then
                    setCrumb(current == tab and name or (name .. " > " .. tostring(current._name)), nil)
                end
            end

            local function paintBar()
                for _, it in ipairs(barItems) do
                    local on = it.view == tab._view
                    Tween(it.label, { TextColor3 = on and T.Text or T.Sub })
                    if it.icon then
                        Tween(it.icon, { ImageColor3 = on and T.Accent or T.Sub })
                    end
                    Tween(it.line, { BackgroundTransparency = on and 0 or 1 })
                end
            end

            local function showView(view)
                if view ~= tab and not (view and view._parent == tab) then
                    view = nil
                end
                view = view or tab._view or tab
                if view == tab and noMain and subs[1] then
                    view = subs[1]
                end
                tab._view = view
                page.Visible = view == tab
                for _, s in ipairs(subs) do
                    s._setPage(s == view)
                end
                win._current = view
                setCrumb(view == tab and name or (tostring(name) .. " > " .. tostring(view._name)), nil)
                task.defer(function()
                    updateCrumb(view)
                end)
                paintBar()
            end

            if not parent then
                local function addBarItem(view, text, iconName, badge)
                    local tw = math.ceil(textWidth(TC(text), fs(13), T.FontBold))
                    local b = New("TextButton", {
                        Size = UDim2.fromOffset(tw + 30, SUBH - 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = #barItems + 1,
                        Parent = strip,
                    })
                    local ic
                    if iconName then
                        ic = Icon(
                            b,
                            iconName,
                            16,
                            "Sub",
                            { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
                        )
                        if not ic.Visible then
                            ic:Destroy()
                            ic = nil
                        end
                    end
                    local x0 = ic and 38 or 14
                    local bd, bw = Badge(b, badge)
                    if bd then
                        bd.Position = UDim2.fromOffset(x0 + tw + 6, (SUBH - 1) / 2)
                    end
                    b.Size = UDim2.fromOffset(x0 + tw + 16 + (bw and (bw + 6) or 0), SUBH - 1)
                    local lbl = Text(b, TC(text), {
                        Position = UDim2.fromOffset(x0, 0),
                        Size = UDim2.new(0, tw + 8, 1, 0),
                        Font = T.FontBold,
                        TextSize = 13,
                        TextColor3 = T.Sub,
                    })
                    local line = New("Frame", {
                        AnchorPoint = Vector2.new(0, 1),
                        Position = UDim2.new(0, 8, 1, 0),
                        Size = UDim2.new(1, -16, 0, 2),
                        BackgroundColor3 = "$Accent",
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Parent = b,
                    }, { Corner(1) })
                    b.MouseEnter:Connect(function()
                        if tab._view ~= view then
                            Tween(lbl, { TextColor3 = T.Text }, 0.1)
                        end
                    end)
                    b.MouseLeave:Connect(function()
                        if tab._view ~= view then
                            Tween(lbl, { TextColor3 = T.Sub }, 0.1)
                        end
                    end)
                    b.MouseButton1Click:Connect(function()
                        NextUI._toggleDrop(nil)
                        tab:Select(view)
                    end)
                    table.insert(barItems, { view = view, btn = b, label = lbl, icon = ic, line = line })
                end

                function tab:AddSubTab(sa, sicon)
                    if not bar then
                        bar = New("Frame", {
                            Name = "SubTabs",
                            Size = UDim2.new(1, 0, 0, SUBH),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            Visible = selected,
                            ZIndex = 2,
                            Parent = content,
                        })
                        New("Frame", {
                            AnchorPoint = Vector2.new(0, 1),
                            Position = UDim2.fromScale(0, 1),
                            Size = UDim2.new(1, 0, 0, 1),
                            BackgroundColor3 = "$Border",
                            BackgroundTransparency = 0.3,
                            BorderSizePixel = 0,
                            Parent = bar,
                        })
                        strip = New("ScrollingFrame", {
                            Size = UDim2.new(1, 0, 1, -1),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            ScrollBarThickness = 0,
                            ScrollingDirection = Enum.ScrollingDirection.X,
                            AutomaticCanvasSize = Enum.AutomaticSize.X,
                            CanvasSize = UDim2.new(),
                            Parent = bar,
                        }, {
                            New("UIListLayout", {
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 2),
                                SortOrder = Enum.SortOrder.LayoutOrder,
                            }),
                            Pad(12, 0, 12, 0),
                        })
                        page.Position = UDim2.fromOffset(0, SUBH)
                        page.Size = UDim2.new(1, 0, 1, -SUBH)
                        NextUI:_AddPaint(paintBar, bar)
                        if not noMain then
                            addBarItem(
                                tab,
                                (type(a) == "table" and a.MainName) or "Main",
                                type(a) == "table" and a.MainIcon or nil
                            )
                        end
                    end
                    local sub = win:AddTab(sa, sicon, tab)
                    table.insert(subs, sub)
                    addBarItem(sub, sub._name, sub._icon, sub._badge)
                    if selected then
                        showView(tab._view)
                    else
                        paintBar()
                    end
                    return sub
                end

                function tab:Select(view)
                    if win._clearSearch then
                        win._clearSearch()
                    end
                    for _, t in ipairs(win.Tabs) do
                        if t ~= tab then
                            t._set(false)
                        end
                    end
                    selected = true
                    if bar then
                        bar.Visible = true
                    end
                    showView(view)
                    paint()
                end
                function tab:SelectMain()
                    tab:Select(tab)
                end
                tab._set = function(v)
                    selected = v and true or false
                    if bar then
                        bar.Visible = selected
                    end
                    if not selected then
                        page.Visible = false
                        for _, s in ipairs(subs) do
                            s._setPage(false)
                        end
                    end
                    paint()
                end
            else
                function tab:Select()
                    parent:Select(tab)
                end
                tab._set = function() end
            end

            btn.MouseButton1Click:Connect(function()
                NextUI._toggleDrop(nil)
                tab:Select()
            end)
            NextUI:_AddPaint(paint, btn)

            local counter = 0
            local function createCard(co)
                local target
                if co.Side == "Full" then
                    target = full
                    full.Visible = true
                elseif co.Side == "Left" then
                    target = colL
                elseif co.Side == "Right" then
                    target = colR
                else
                    counter = counter + 1
                    target = counter % 2 == 1 and colL or colR
                end
                local card = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = "$Card",
                    Parent = target,
                }, { Corner(6), Stroke("Border", 0), List(0) })
                if target ~= full then
                    card.LayoutOrder = #columnCards + 1
                    table.insert(columnCards, { card = card, column = target })
                    layoutColumns()
                end
                local sec = {}
                sec._ctx = { win = win, tab = tab, tabName = tab._ctx.tabName, section = co.Title }
                local sectionEntry
                if co.Title then
                    sectionEntry = { frame = card, title = co.Title, ctx = sec._ctx }
                    table.insert(tab._sections, sectionEntry)
                end
                local header2, divider
                local secLabel
                local collapsible = (co.Title and co.Collapsible) and true or false
                local collapseKey = collapsible
                        and (co.CollapseFlag or ("section:" .. tostring(tab._ctx.tabName) .. ":" .. tostring(co.Title)))
                    or nil
                local arrow, setCollapsed
                if co.Title then
                    header2 = New(
                        "Frame",
                        { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card }
                    )
                    local hasIcon = resolveIcon(co.Icon) ~= nil
                    if hasIcon then
                        Icon(
                            header2,
                            co.Icon,
                            16,
                            "Accent",
                            { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
                        )
                    end
                    local secBadge, secBw = Badge(header2, co.Badge)
                    secLabel = Text(header2, TC(co.Title), {
                        Position = UDim2.fromOffset(hasIcon and 40 or 14, 0),
                        Size = UDim2.new(
                            1,
                            -((hasIcon and 100 or 76) + (collapsible and 26 or 0) + (secBw and (secBw + 6) or 0)),
                            1,
                            0
                        ),
                        Font = T.FontBold,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                    attachBadge(secLabel, secBadge, hasIcon and 40 or 14, 23)
                    divider = New("Frame", {
                        Size = UDim2.new(1, 0, 0, 1),
                        BackgroundColor3 = "$Border",
                        BackgroundTransparency = 0.2,
                        BorderSizePixel = 0,
                        LayoutOrder = 2,
                        Parent = card,
                    })
                    if collapsible then
                        arrow = Icon(header2, "chevron-down", 14, "Sub", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, co.Toggle and -66 or -14, 0.5, 0),
                            ZIndex = 2,
                        })
                        local hit = New("TextButton", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            Parent = header2,
                        })
                        hit.MouseEnter:Connect(function()
                            Tween(arrow, { ImageColor3 = T.Text })
                        end)
                        hit.MouseLeave:Connect(function()
                            Tween(arrow, { ImageColor3 = T.Sub })
                        end)
                        hit.MouseButton1Click:Connect(function()
                            setCollapsed(not NextUI.Flags[collapseKey])
                        end)
                    end
                end
                local collapsed = false
                local wrap = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundTransparency = 1,
                    ClipsDescendants = collapsible,
                    LayoutOrder = 3,
                    Parent = card,
                })
                local body = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Parent = wrap,
                }, { List(6), Pad(16, 12, 16, 14) })
                local function sync()
                    wrap.Size = UDim2.new(1, 0, 0, collapsed and 0 or body.AbsoluteSize.Y)
                end
                body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
                sync()
                local overlay = New("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = "$Card",
                    BackgroundTransparency = 0.4,
                    BorderSizePixel = 0,
                    Active = true,
                    Visible = false,
                    ZIndex = 5,
                    Parent = wrap,
                })
                sec.Body = body
                if collapsible then
                    function setCollapsed(v, instant)
                        v = v and true or false
                        local changed = v ~= collapsed
                        collapsed = v
                        NextUI.Flags[collapseKey] = v
                        local h = v and 0 or body.AbsoluteSize.Y
                        local rot = v and -90 or 0
                        if instant then
                            wrap.Size = UDim2.new(1, 0, 0, h)
                            arrow.Rotation = rot
                            divider.Visible = not v
                        else
                            if not v then
                                divider.Visible = true
                            end
                            Tween(wrap, { Size = UDim2.new(1, 0, 0, h) }, 0.2)
                            Tween(arrow, { Rotation = rot }, 0.2)
                            if v then
                                task.delay(0.2, function()
                                    if collapsed then
                                        divider.Visible = false
                                    end
                                end)
                            end
                            if changed then
                                safe(co.OnCollapse, v)
                            end
                        end
                        return changed
                    end
                    function sec:SetCollapsed(v)
                        setCollapsed(v)
                    end
                    function sec:Collapse()
                        setCollapsed(true)
                    end
                    function sec:Expand()
                        setCollapsed(false)
                    end
                    function sec:ToggleCollapsed()
                        setCollapsed(not collapsed)
                    end
                    function sec:IsCollapsed()
                        return collapsed
                    end
                    NextUI.Options[collapseKey] = {
                        Set = function(_, v)
                            setCollapsed(v)
                        end,
                        Get = function()
                            return collapsed
                        end,
                    }
                    sec._ctx.reveal = function()
                        if collapsed then
                            setCollapsed(false)
                            return true
                        end
                        return false
                    end
                    setCollapsed(co.Collapsed == true, true)
                end
                if co.Title and co.Toggle then
                    local paintSw = Switch({
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -14, 0.5, 0),
                        Size = UDim2.fromOffset(38, 20),
                        BackgroundColor3 = "$Off",
                        Parent = header2,
                    })
                    local state = false
                    local function paint2()
                        paintSw(state)
                        overlay.Visible = co.Dim == true and not state
                    end
                    function sec:Set(v, silent)
                        state = v and true or false
                        paint2()
                        if co.Flag then
                            NextUI.Flags[co.Flag] = state
                        end
                        if not silent then
                            safe(co.Callback, state)
                        end
                    end
                    function sec:Get()
                        return state
                    end
                    New("TextButton", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, 0, 0.5, 0),
                        Size = UDim2.fromOffset(collapsible and 58 or 70, 46),
                        BackgroundTransparency = 1,
                        Text = "",
                        ZIndex = 3,
                        Parent = header2,
                    }).MouseButton1Click:Connect(function()
                        sec:Set(not state)
                    end)
                    NextUI:_AddPaint(paint2, header2)
                    if co.Flag then
                        NextUI.Flags[co.Flag] = false
                        NextUI.Options[co.Flag] = sec
                    end
                    sec:Set(co.Default or false, true)
                end
                function sec:SetTitle(title)
                    local translatedTitle = tostring(title or "")
                    if secLabel then
                        secLabel.Text = TC(translatedTitle)
                    end
                    if sectionEntry then
                        sectionEntry.title = translatedTitle
                    end
                    sec._ctx.section = translatedTitle
                end
                Elements(sec, function()
                    return body
                end)
                return sec
            end

            local default
            Elements(tab, function()
                if not default then
                    default = createCard({ Side = "Full" })
                end
                return default.Body
            end)

            function tab:AddSection(a2, ic)
                local co = type(a2) == "table" and a2 or { Title = a2, Icon = ic }
                return createCard(co)
            end

            if parent then
                return tab
            end
            table.insert(win.Tabs, tab)
            if #win.Tabs == 1 then
                tab:Select()
            end
            return tab
        end

        connect(UIS.InputBegan, function(i)
            if NextUI._listening or UIS:GetFocusedTextBox() then
                return
            end
            for _, k in ipairs(NextUI.ToggleKeys) do
                if i.KeyCode == k then
                    win:Toggle()
                    return
                end
            end
        end)

        do
            local mb = o.MobileButton
            local want = mb == true or type(mb) == "table"
            if mb == "Auto" then
                want = UIS.TouchEnabled and not UIS.KeyboardEnabled
            end
            if want then
                local cfg = type(mb) == "table" and mb or {}
                local bsize = cfg.Size or 48
                local half = bsize / 2
                local draggable = cfg.Draggable ~= false
                local mbtn = New("TextButton", {
                    Name = "MobileButton",
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = UDim2.fromOffset(bsize, bsize),
                    Position = cfg.Position or UDim2.new(1, -(half + 14), 0.35, 0),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.05,
                    Text = "",
                    AutoButtonColor = false,
                    Active = true,
                    Visible = false,
                    ZIndex = 100,
                    Parent = gui,
                }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), Stroke("Border", 0.3) })
                local mic = Icon(mbtn, cfg.Icon or "menu", math.floor(bsize * 0.5), "OnAccent", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    ZIndex = 101,
                })
                if not mic.Visible then
                    mic:Destroy()
                    mbtn.Text, mbtn.Font, mbtn.TextSize, mbtn.TextColor3 = "UI", T.FontBold, fs(14), T.OnAccent
                end
                win.MobileButton = mbtn

                local pressing, dragged, pressPos, startPos = false, false, nil, nil
                mbtn.InputBegan:Connect(function(i)
                    if not isPress(i) then
                        return
                    end
                    pressing, dragged = true, false
                    pressPos = i.Position
                    startPos = Vector2.new(mbtn.AbsolutePosition.X + half, mbtn.AbsolutePosition.Y + half)
                    Tween(mbtn, { BackgroundTransparency = 0.3 }, 0.08)
                end)
                connect(UIS.InputChanged, function(i)
                    if not (pressing and draggable and isMove(i)) then
                        return
                    end
                    local d = i.Position - pressPos
                    if dragged or d.Magnitude > 8 then
                        dragged = true
                        local s = gui.AbsoluteSize
                        mbtn.Position = UDim2.fromOffset(
                            math.clamp(startPos.X + d.X, half, math.max(half, s.X - half)),
                            math.clamp(startPos.Y + d.Y, half, math.max(half, s.Y - half))
                        )
                    end
                end)
                connect(UIS.InputEnded, function(i)
                    if not (pressing and isPress(i)) then
                        return
                    end
                    pressing = false
                    Tween(mbtn, { BackgroundTransparency = 0.05 }, 0.12)
                    if not dragged then
                        win:Toggle()
                    end
                end)
            end
        end

        task.spawn(function()
            playIntro(gui)
            local waited = 0
            while not NextUI._iconsReady and waited < 10 do
                task.wait(0.1)
                waited = waited + 0.1
            end
            win._intro = nil
            if gui.Parent then
                if win.MobileButton then
                    win.MobileButton.Visible = true
                end
                local q = win._queued
                win._queued = nil
                win:Toggle(q == nil and true or q)
            end
        end)

        return win
    end
end
