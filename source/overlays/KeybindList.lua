-- Propósito: Administra la lista visible de atajos.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local keyName = context.keyName
    local bindMatch = context.bindMatch
    local watermarkGui = context.watermarkGui
    local placeWatermark = context.placeWatermark

    local KEYBIND_LIST_VISIBLE_FLAG = "nextui.keybindList.visible"

    function NextUI:CreateKeybindList(o)
        if type(o) ~= "table" then
            o = {}
        end
        if self.KeybindList and not self.KeybindList._dead then
            self.KeybindList:Destroy()
        end
        self._keybinds = self._keybinds or {}
        local kl = { Visible = o.Visible ~= false }
        local margin = o.Margin or 16
        local onlyActive = o.OnlyActive == true
        local key = o.Key or Enum.KeyCode.K

        local root = New("Frame", {
            Name = "KeybindList",
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromOffset(250, 0),
            BackgroundColor3 = "$Window",
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            Visible = kl.Visible,
            Parent = watermarkGui(),
        }, { Corner(8), Stroke("Border", 0.1), Pad(10, 8, 10, 10), List(4) })
        if o.Position then
            placeWatermark(root, o.Position, margin)
        else
            root.Position = UDim2.new(0, margin, 0.4, 0)
        end
        kl.Gui = root

        local title = Text(
            root,
            NextUI:Localize("keybindListTitle", "Keybinds"),
            { Size = UDim2.new(1, 0, 0, 18), Font = T.FontBold, TextSize = 13, LayoutOrder = 0 }
        )
        local disconnectLocalization = NextUI:On("LocalizationChanged", function()
            title.Text = NextUI:Localize("keybindListTitle", "Keybinds")
        end)
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            Parent = root,
        })

        local rows, counter = {}, 0
        local function rowFor(e)
            local r = rows[e]
            if r then
                return r
            end
            counter = counter + 1
            local fr = New(
                "Frame",
                { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = 10 + counter, Parent = root }
            )
            local dot = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(6, 6),
                BackgroundColor3 = T.Off,
                BorderSizePixel = 0,
                Parent = fr,
            }, { Corner(3) })
            local name = Text(fr, e.name, {
                Position = UDim2.fromOffset(14, 0),
                Size = UDim2.new(1, -120, 1, 0),
                TextSize = 12,
                TextColor3 = T.Sub,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local keyL = Text(fr, "", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, 110, 1, 0),
                TextSize = 11,
                TextColor3 = T.Sub,
                TextXAlignment = Enum.TextXAlignment.Right,
            })
            r = { frame = fr, dot = dot, name = name, key = keyL }
            rows[e] = r
            return r
        end

        local function update()
            local list = NextUI._keybinds
            for i = #list, 1, -1 do
                local e = list[i]
                if not e.frame:IsDescendantOf(game) then
                    local r = rows[e]
                    if r then
                        r.frame:Destroy()
                        rows[e] = nil
                    end
                    table.remove(list, i)
                end
            end
            local shown = 0
            for _, e in ipairs(list) do
                local r = rowFor(e)
                local k = e.key()
                local on = e.state() and true or false
                local show = k ~= nil and (not onlyActive or on)
                r.frame.Visible = show
                if show then
                    shown = shown + 1
                    local mode = tostring(e.mode())
                    local txt = "[" .. keyName(k) .. "] " .. NextUI:Localize("keyModes." .. mode, mode)
                    if r.key.Text ~= txt then
                        r.key.Text = txt
                    end
                    local dc = on and T.Accent or T.Off
                    if r.dc ~= dc then
                        r.dc = dc
                        Tween(r.dot, { BackgroundColor3 = dc }, 0.12)
                    end
                    local nc = on and T.Text or T.Sub
                    if r.nc ~= nc then
                        r.nc = nc
                        Tween(r.name, { TextColor3 = nc }, 0.12)
                    end
                end
            end
            root.Visible = kl.Visible and (shown > 0 or not onlyActive)
        end

        local dragging, dragStart, startPos
        root.InputBegan:Connect(function(i)
            if isPress(i) then
                dragging, dragStart, startPos = true, i.Position, root.Position
            end
        end)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = i.Position - dragStart
                root.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = false
            end
        end)

        function kl:SetKey(k)
            key = k
        end
        function kl:GetKey()
            return key
        end
        function kl:SetVisible(v)
            kl.Visible = v and true or false
            NextUI:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, kl.Visible)
            update()
        end
        function kl:Toggle()
            kl:SetVisible(not kl.Visible)
        end
        function kl:Destroy()
            if kl._dead then
                return
            end
            kl._dead = true
            disconnectLocalization()
            root:Destroy()
            if NextUI.KeybindList == kl then
                NextUI.KeybindList = nil
            end
        end

        connect(UIS.InputBegan, function(i, gp)
            if gp or kl._dead or NextUI._listening or UIS:GetFocusedTextBox() then
                return
            end
            if bindMatch(i, key) then
                kl:Toggle()
            end
        end)

        task.spawn(function()
            while not kl._dead do
                update()
                task.wait(0.2)
            end
        end)

        self.KeybindList = kl
        self:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, kl.Visible)
        update()
        return kl
    end

    function NextUI:SetKeybindListVisible(visible)
        visible = visible and true or false
        local list = self.KeybindList
        if not list or list._dead then
            if not visible then
                self:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, false)
                return true
            end

            list = self:CreateKeybindList({ Visible = true })
        else
            list:SetVisible(visible)
        end

        self:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, visible)
        return true
    end

    NextUI:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, false)
    NextUI.Options[KEYBIND_LIST_VISIBLE_FLAG] = {
        Set = function(_, visible)
            return NextUI:SetKeybindListVisible(visible)
        end,
        Get = function()
            local list = NextUI.KeybindList
            return list ~= nil and not list._dead and list.Visible or false
        end,
    }
end
