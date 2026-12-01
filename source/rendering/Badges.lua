-- Propósito: Construye y posiciona insignias reutilizables.
return function(context)
    local TC = context.TC
    local T = context.T
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Text = context.Text
    local textWidth = context.textWidth
    local BadgeColors = {
        BETA = Color3.fromRGB(255, 184, 76),
        HOT = Color3.fromRGB(255, 92, 92),
        FIXED = Color3.fromRGB(96, 214, 140),
    }

    local function Badge(parent, spec, solid)
        if not spec or spec == "" then
            return nil
        end
        local text, col = spec, nil
        if type(spec) == "table" then
            text, col = spec.Text or spec.Title or "", spec.Color
        end
        text = TC(string.lower(tostring(text)))
        if text == "" then
            return nil
        end
        col = col or BadgeColors[text:upper()]
        local w = math.ceil(textWidth(text, fs(9), T.FontBold)) + 12
        w = w + w % 2
        local frame = New("Frame", {
            AnchorPoint = Vector2.new(0, 8 / 15),
            Size = UDim2.fromOffset(w, 15),
            BackgroundColor3 = solid and Color3.new(0, 0, 0) or (col or "$Accent"),
            BackgroundTransparency = solid and 0.35 or 0.86,
            Parent = parent,
        }, {
            Corner(4),
            New(
                "UIStroke",
                { Color = col or "$Accent", Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
            ),
        })
        Text(frame, text, {
            Position = UDim2.fromOffset(0, -1),
            Size = UDim2.fromScale(1, 1),
            Font = T.FontBold,
            TextSize = 9,
            TextColor3 = col or "$Accent",
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
        })
        return frame, w
    end

    local function attachBadge(label, badge, x0, cy)
        if not badge then
            return
        end
        local function place()
            local tw = textWidth(label.Text, label.TextSize, label.Font)
            badge.Position = UDim2.fromOffset(x0 + math.min(tw, label.AbsoluteSize.X) + 6, cy)
        end
        label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
        place()
    end

    context.Badge = Badge
    context.attachBadge = attachBadge
end
