-- Propósito: Construye el control Image.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local Badge = context.Badge
    local loadIcon = context.loadIcon
    local safe = context.safe
    local self = context.self
    local getParent = context.getParent
    local index = context.index
    function self:AddImage(o)
        local h = o.Height or 130
        local title = TC(o.Title or o.Name or "")
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, h),
            BackgroundColor3 = "$Element",
            ClipsDescendants = true,
            Parent = getParent(),
        }, { Corner(6), Stroke("Border", 0.3) })
        local scaleType = Enum.ScaleType.Crop
        if o.Fit == "Fit" then
            scaleType = Enum.ScaleType.Fit
        elseif o.Fit == "Stretch" then
            scaleType = Enum.ScaleType.Stretch
        end
        local img = New("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = "",
            ImageTransparency = 1,
            ScaleType = scaleType,
            ZIndex = 1,
            Parent = f,
        }, { Corner(6) })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 66),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = f,
        }, {
            Corner(6),
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(1, 0.2),
                }),
            }),
        })
        local titleL = Text(f, title, {
            Size = UDim2.new(1, -24, 0, 18),
            Font = T.FontBold,
            TextSize = 14,
            TextColor3 = Color3.new(1, 1, 1),
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 3,
        })
        local descL = Text(f, o.Description or "", {
            Size = UDim2.new(1, -24, 0, 14),
            TextSize = 11,
            TextColor3 = Color3.new(1, 1, 1),
            TextTransparency = 0.25,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 3,
        })
        local function layout()
            local hasDesc = descL.Text ~= ""
            titleL.Position = UDim2.new(0, 12, 1, hasDesc and -40 or -28)
            descL.Position = UDim2.new(0, 12, 1, -22)
            titleL.Visible = titleL.Text ~= ""
        end
        layout()
        index(title, o.Description, f)
        local badge = Badge(f, o.Badge, true)
        if badge then
            badge.Position = UDim2.fromOffset(10, 18)
            badge.ZIndex = 4
        end
        if o.Callback then
            local b = New(
                "TextButton",
                { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = f }
            )
            b.MouseEnter:Connect(function()
                Tween(img, { ImageTransparency = 0.15 })
            end)
            b.MouseLeave:Connect(function()
                Tween(img, { ImageTransparency = 0 })
            end)
            b.MouseButton1Click:Connect(function()
                safe(o.Callback)
            end)
        end
        local obj = {}
        local function setImage(v)
            if v == nil or v == "" then
                return
            end
            task.spawn(function()
                img.ImageTransparency = 1
                if loadIcon(img, v) then
                    Tween(img, { ImageTransparency = 0 }, 0.25)
                else
                    warn("[NextUI] Image could not be loaded: " .. tostring(v))
                end
            end)
        end
        setImage(o.Image)
        function obj:SetImage(v)
            setImage(v)
        end
        function obj:Set(t, d)
            if t ~= nil then
                titleL.Text = tostring(t)
            end
            if d ~= nil then
                descL.Text = tostring(d)
            end
            layout()
        end
        return obj
    end
end
