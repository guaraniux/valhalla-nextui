-- Propósito: Construye y actualiza ayudas de texto.
return function(context)
    local UIS = context.UIS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Pad = context.Pad
    local Text = context.Text
    local connect = context.connect
    local hoverable = context.hoverable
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
        local text = NextUI:ResolveText(full)
        label.Text = text
        if label.TextTruncate == Enum.TextTruncate.None then
            label.TextTruncate = Enum.TextTruncate.AtEnd
        end

        local entry = { label = label, text = text, cut = false }
        table.insert(NextUI._tips, entry)
        if type(full) == "table" and full.__nextUIText then
            NextUI:BindLocalization(label, function()
                entry.text = NextUI:ResolveText(full)
                label.Text = entry.text
            end)
        end
        return entry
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

    context.cutText = cutText
    context.attachTip = attachTip
    context.setupTooltip = setupTooltip
end
