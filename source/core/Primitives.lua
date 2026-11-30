-- Propósito: Provee primitivas visuales, entrada y herramientas de controles.
return function(context)
    local UIS = context.UIS
    local TS = context.TS
    local RunService = context.RunService
    local TextService = context.TextService
    local ContentProvider = context.ContentProvider
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local GLASS_KEYS = context.GLASS_KEYS
    local glassAlpha = context.glassAlpha
    local Cache = context.Cache
    local urlAsset = context.urlAsset
    local resolveIcon = context.resolveIcon
    local preloaded = context.preloaded

    local function fs(n)
        return math.floor(n * (NextUI.TextScale or 1) + 0.5)
    end

    local function New(class, props, kids)
        local o = Instance.new(class)
        local raw = props and props.RawSize
        for k, v in pairs(props or {}) do
            if k == "RawSize" or k == "GlassKey" then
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

    local BadgeColors = {
        BETA = Color3.fromRGB(255, 184, 76),
        HOT = Color3.fromRGB(255, 92, 92),
        FIXED = Color3.fromRGB(96, 214, 140),
    }

    local function textWidth(s, size, font)
        local ok, v = pcall(function()
            return TextService:GetTextSize(tostring(s), size, font, Vector2.new(1000, 100)).X
        end)
        return ok and v or (#tostring(s) * size * 0.56)
    end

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

    local function imageSrc(v)
        if type(v) == "number" then
            return "rbxassetid://" .. v
        end
        if type(v) ~= "string" or v == "" then
            return ""
        end
        if v:match("^%d+$") then
            return "rbxassetid://" .. v
        end
        return v
    end

    local function loadIcon(icon, id)
        if type(id) == "string" and id:match("^https?://") then
            local a, why = urlAsset(id)
            if not a then
                warn("[NextUI] Image link failed (" .. id .. "): " .. tostring(why))
                icon.Image = ""
                return false
            end
            icon.Image = a
            local done = false
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({ icon })
                end)
                done = true
            end)
            local waited = 0
            while not done and waited < 5 do
                task.wait(0.05)
                waited = waited + 0.05
            end
            Cache.release()
            return true
        end
        local num = (type(id) == "number" or tostring(id):match("^%d+$")) and tostring(id):match("%d+") or nil
        local candidates = { imageSrc(id) }
        if num then
            table.insert(candidates, "rbxthumb://type=Asset&id=" .. num .. "&w=420&h=420")
        end

        local function try(img)
            if img == "" then
                return false
            end
            icon.Image = img
            if preloaded[img] then
                return true
            end
            local status, done = nil, false
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({ icon }, function(_, st)
                        status = st
                    end)
                end)
                done = true
            end)
            local waited = 0
            while not done and waited < 4 do
                task.wait(0.05)
                waited = waited + 0.05
            end
            if status == Enum.AssetFetchStatus.Success or (status == nil and icon.IsLoaded) then
                preloaded[img] = true
                return true
            end
            return false
        end

        for _, c in ipairs(candidates) do
            if try(c) then
                return true
            end
        end

        if num then
            local fetched, objs = pcall(function()
                return game:GetObjects("rbxassetid://" .. num)
            end)
            if fetched and type(objs) == "table" then
                for _, ob in ipairs(objs) do
                    local tex
                    if ob:IsA("Decal") or ob:IsA("Texture") then
                        tex = ob.Texture
                    end
                    if ob:IsA("ImageLabel") or ob:IsA("ImageButton") then
                        tex = ob.Image
                    end
                    if tex and tex ~= "" and try(tex) then
                        return true
                    end
                end
            end
        end

        icon.Image = ""
        return false
    end

    local function connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(NextUI._conns, c)
        return c
    end

    local function isPress(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    local function isMove(i)
        return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
    end

    local function cutText(s, max)
        s = tostring(s or "")
        max = max or NextUI.TipLength or 16
        local len = utf8.len(s)
        if not len or len <= max then
            return s, false
        end
        return s:sub(1, utf8.offset(s, max + 1) - 1) .. "...", true
    end

    local function attachTip(label, full, noCut, max)
        local text = tostring(full or "")
        label.Text = text
        if label.TextTruncate == Enum.TextTruncate.None then
            label.TextTruncate = Enum.TextTruncate.AtEnd
        end

        local entry = { label = label, text = text, cut = false }
        table.insert(NextUI._tips, entry)
        return entry
    end

    local function inside(o, p)
        local a, s = o.AbsolutePosition, o.AbsoluteSize
        return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
    end

    local function hoverable(label, p, ignoreCovered)
        if not inside(label, p) then
            return false
        end
        local o = label.Parent
        while o do
            if o:IsA("GuiObject") then
                if not o.Visible or (not ignoreCovered and o:GetAttribute("Covered")) then
                    return false
                end
                if (o.ClipsDescendants or o:IsA("ScrollingFrame")) and not inside(o, p) then
                    return false
                end
            elseif o:IsA("ScreenGui") and not o.Enabled then
                return false
            end
            o = o.Parent
        end
        return true
    end

    local function setupTooltip(gui)
        local tip = New("Frame", {
            Name = "Tooltip",
            Visible = false,
            ZIndex = 1000,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = "$Element",
            GlassKey = "Popup",
            BorderSizePixel = 0,
            Parent = gui,
        }, { Corner(5), Stroke("Border", 0.1), Pad(8, 4, 8, 4) })
        local txt = Text(tip, "", {
            ZIndex = 1001,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            TextSize = 12,
            TextWrapped = false,
        })

        local function place(pos)
            local vp = gui.AbsoluteSize
            local s = tip.AbsoluteSize
            local x = math.floor(math.min(pos.X + 14, vp.X - s.X - 4) + 0.5)
            local y = math.floor(pos.Y + 18 + 0.5)
            if y + s.Y > vp.Y - 4 then
                y = math.floor(pos.Y - s.Y - 8 + 0.5)
            end
            tip.Position = UDim2.fromOffset(math.max(x, 4), math.max(y, 4))
        end

        local lastPos = Vector2.zero
        local function update(pos)
            lastPos = pos
            local found
            for i = #NextUI._tips, 1, -1 do
                local t = NextUI._tips[i]
                if not t.label.Parent then
                    table.remove(NextUI._tips, i)
                elseif
                    not found
                    and t.text ~= ""
                    and (not t.needVisible or t.label.Visible)
                    and hoverable(t.label, pos)
                    and (t.cut or not t.label.TextFits)
                then
                    found = t
                end
            end
            if found then
                if txt.Text ~= found.text then
                    txt.Text = found.text
                end
                tip.Visible = true
                place(pos)
            else
                tip.Visible = false
            end
        end

        connect(UIS.InputChanged, function(i)
            if i.UserInputType == Enum.UserInputType.MouseMovement then
                lastPos = Vector2.new(i.Position.X, i.Position.Y)
                local now = os.clock()
                if now - (NextUI._tipMove or 0) >= 0.03 then
                    NextUI._tipMove = now
                    update(lastPos)
                end
            end
        end)

        connect(RunService.RenderStepped, function()
            if tip.Visible then
                local now = os.clock()
                if now - (NextUI._tipLast or 0) >= 0.08 then
                    NextUI._tipLast = now
                    update(lastPos)
                end
            end
        end)
    end

    local function safe(fn, ...)
        if fn then
            local ok, err = pcall(fn, ...)
            if not ok then
                if NextUI._configErrors then
                    table.insert(NextUI._configErrors, tostring(NextUI._configKey) .. ": " .. tostring(err))
                end
                warn("[NextUI] " .. tostring(err))
            end
        end
    end

    local ERROR_RED = Color3.fromRGB(255, 92, 92)
    local function flashError(frame, rest)
        if not frame or not frame.Parent then
            return
        end
        frame.BackgroundColor3 = ERROR_RED
        Tween(frame, { BackgroundColor3 = rest() }, 0.5)
    end

    local function keyName(k)
        if not k then
            return NextUI:Localize("keyNone", "None")
        end
        if k.EnumType == Enum.UserInputType then
            local n = k.Name:match("MouseButton(%d)")
            return n and NextUI:Localize("mouseButton" .. n, "Mouse " .. n) or k.Name
        end
        return k.Name
    end

    local function bindMatch(i, key)
        if not key then
            return false
        end
        if key.EnumType == Enum.KeyCode then
            return i.KeyCode == key
        end
        return i.UserInputType == key
    end

    function NextUI:SetMenuKey(k, keepInsert)
        local keys = keepInsert ~= false and { Enum.KeyCode.Insert } or {}
        if
            typeof(k) == "EnumItem"
            and k.EnumType == Enum.KeyCode
            and (k ~= Enum.KeyCode.Insert or keepInsert == false)
        then
            table.insert(keys, k)
        end
        self.ToggleKeys = keys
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
    context.textWidth = textWidth
    context.Badge = Badge
    context.attachBadge = attachBadge
    context.imageSrc = imageSrc
    context.loadIcon = loadIcon
    context.connect = connect
    context.isPress = isPress
    context.isMove = isMove
    context.cutText = cutText
    context.attachTip = attachTip
    context.inside = inside
    context.hoverable = hoverable
    context.setupTooltip = setupTooltip
    context.safe = safe
    context.flashError = flashError
    context.keyName = keyName
    context.bindMatch = bindMatch
end
