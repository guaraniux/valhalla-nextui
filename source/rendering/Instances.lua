-- Propósito: Construye instancias y primitivas visuales enlazadas al tema.
return function(context)
    local TS = context.TS
    local NextUI = context.NextUI
    local T = context.T
    local GLASS_KEYS = context.GLASS_KEYS
    local glassAlpha = context.glassAlpha
    local resolveIcon = context.resolveIcon
    local function fs(n)
        return math.floor(n * (NextUI.TextScale or 1) + 0.5)
    end

    local function New(class, props, kids)
        local o = Instance.new(class)
        local raw = props and props.RawSize
        for k, v in pairs(props or {}) do
            if k == "RawSize" or k == "GlassKey" then
            elseif type(v) == "table" and v.__nextUIText then
                context.bindText(o, k, v)
            elseif k == "TextSize" and type(v) == "number" and not raw then
                o[k] = fs(v)
            elseif type(v) == "string" and v:sub(1, 1) == "$" and k:find("Color") then
                local key = v:sub(2)
                o[k] = T[key]
                table.insert(NextUI._binds, { o, k, key })
            else
                o[k] = v
            end
        end
        for _, c in ipairs(kids or {}) do
            c.Parent = o
        end
        local bg = props and props.BackgroundColor3
        if type(bg) == "string" and bg:sub(1, 1) == "$" and o:IsA("GuiObject") and o.BackgroundTransparency < 1 then
            local key = props.GlassKey or bg:sub(2)
            if GLASS_KEYS[key] or key == "Popup" or key == "Hide" then
                local base = o.BackgroundTransparency
                table.insert(NextUI._glass, { o, base, key })
                if T.Glass then
                    o.BackgroundTransparency = glassAlpha(key, base)
                end
            end
        end
        return o
    end

    local function Corner(r)
        return New("UICorner", { CornerRadius = UDim.new(0, r <= 2 and r or math.floor(r * 1.5 + 0.5)) })
    end
    local function Stroke(key, t)
        return New(
            "UIStroke",
            { Color = "$" .. (key or "Border"), Transparency = t or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
        )
    end

    local function GlassLayer(parent, key, patches)
        local group = New("CanvasGroup", {
            Name = "GlassLayer",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 0,
            Visible = T.Glass ~= nil,
            GroupTransparency = T.Glass and T.Glass[key] or 1,
            Parent = parent,
        })
        New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = "$" .. key,
            GlassKey = "Solid",
            BorderSizePixel = 0,
            Parent = group,
        }, { Corner(8) })
        for _, p in ipairs(patches) do
            p.BackgroundColor3, p.GlassKey, p.BorderSizePixel, p.Parent = "$" .. key, "Solid", 0, group
            New("Frame", p)
        end
        table.insert(NextUI._glassLayers, { group, key })
        return group
    end

    local function List(pad)
        return New("UIListLayout", { Padding = UDim.new(0, pad or 0), SortOrder = Enum.SortOrder.LayoutOrder })
    end
    local function Pad(l, t, r, b)
        return New("UIPadding", {
            PaddingLeft = UDim.new(0, l),
            PaddingTop = UDim.new(0, t),
            PaddingRight = UDim.new(0, r),
            PaddingBottom = UDim.new(0, b),
        })
    end

    local function Tween(o, props, t)
        local tw = TS:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
        tw:Play()
        return tw
    end

    local function Text(parent, text, props)
        local p = {
            BackgroundTransparency = 1,
            Text = text,
            Font = T.Font,
            TextSize = 13,
            TextColor3 = "$Text",
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = parent,
        }
        for k, v in pairs(props or {}) do
            p[k] = v
        end
        return New("TextLabel", p)
    end

    local function Icon(parent, name, size, colorKey, props)
        local img = resolveIcon(name)
        local p = {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(size, size),
            Image = img or "",
            ImageColor3 = "$" .. (colorKey or "Text"),
            Visible = img ~= nil,
            Parent = parent,
        }
        for k, v in pairs(props or {}) do
            p[k] = v
        end
        return New("ImageLabel", p)
    end

    context.fs = fs
    context.New = New
    context.Corner = Corner
    context.Stroke = Stroke
    context.GlassLayer = GlassLayer
    context.List = List
    context.Pad = Pad
    context.Tween = Tween
    context.Text = Text
    context.Icon = Icon
end
