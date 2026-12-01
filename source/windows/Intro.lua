-- Propósito: Presenta la introducción y abre la ventana al completarla.
return function(context)
    local TS = context.TS
    local NextUI = context.NextUI
    local T = context.T
    local IconAssets = context.IconAssets
    local INTRO_ICON = context.INTRO_ICON
    local INTRO_TITLE = context.INTRO_TITLE
    local INTRO_SUBTITLE = context.INTRO_SUBTITLE
    local New = context.New
    local Text = context.Text
    local textWidth = context.textWidth
    local loadIcon = context.loadIcon
    return function(scope)
        local gui = scope.gui
        local options = type(scope.o.Intro) == "table" and scope.o.Intro or {}
        local win = scope.win
        local IntroFallbackIcons = { "lucide-sparkles", "lucide-zap", "lucide-star", "sparkles", "zap", "star" }

        local function playIntro(gui)
            pcall(function()
                local edge, stageH = 12, 76
                local iconSize = 76
                local titleText = NextUI:ResolveText(options.Title or INTRO_TITLE)
                local subText = NextUI:ResolveText(options.SubTitle or INTRO_SUBTITLE)
                local iconSource = options.Icon
                if iconSource == nil then
                    iconSource = INTRO_ICON
                end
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
                    ImageColor3 = options.Tint or Color3.new(1, 1, 1),
                    ZIndex = 3,
                    Parent = dim,
                })

                local hasIcon = iconSource ~= false and loadIcon(icon, iconSource)
                if not hasIcon then
                    if iconSource ~= false then
                        warn("[NextUI] Intro icon could not be loaded: " .. tostring(iconSource))
                    end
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

                local fullW = math.ceil(math.max(textWidth(titleText, 30, T.FontBlack), textWidth(subText, 14, T.Font)))
                    + 6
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
        task.spawn(function()
            if options.Enabled ~= false then
                playIntro(gui)
            end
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
    end
end
