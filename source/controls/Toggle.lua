-- Propósito: Construye el control Toggle.
local layoutCard = require("rendering.ToggleCard")
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Tween = context.Tween
    local connect = context.connect
    local safe = context.safe
    local keyName = context.keyName
    local bindMatch = context.bindMatch
    local Keycap = context.Keycap
    local lockable = context.lockable
    local Switch = context.Switch
    local Checkbox = context.Checkbox
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    local inlineExtras = context.inlineExtras
    function self:AddToggle(o)
        local h = o.WrapTitle and math.max(58, hgt(o)) or hgt(o)
        local f = row(h)
        local headerOptions = o
        if o.Card then
            headerOptions = table.clone(o)
            headerOptions.Icon = nil
        end
        local hasBind = o.Keybind ~= nil or o.Bind == true
        local boxW = o.Style == "Switch" and 34 or 20
        local extraW = (o.Options ~= nil and 28 or 0) + (o.Color ~= nil and 28 or 0)
        local label, setTitle, _, setVisible, badge =
            head(f, headerOptions, boxW + 14 + extraW + (hasBind and 100 or 0), h, true)
        local paintBox, switch
        local center = o.WrapTitle and not (o.Description and o.Description ~= "") and h / 2 or 20
        local box = right(f, boxW, o.Style == "Switch" and 18 or 20, {
            BackgroundColor3 = o.Style == "Switch" and "$Off" or "$Card",
        })
        box.Position = UDim2.new(box.Position.X.Scale, box.Position.X.Offset, 0, center)
        if o.Style == "Switch" then
            paintBox, switch = Switch(box)
        else
            paintBox, switch = Checkbox(box)
        end
        if o.Card then
            layoutCard(context, f, label, switch, o.Icon, badge, o)
        end
        local obj, state = { Gui = f }, false
        function obj:SetTitle(title)
            setTitle(title)
        end
        function obj:SetVisible(visible)
            setVisible(visible)
        end
        local function paint()
            paintBox(state)
            Tween(label, { TextColor3 = (o.Card or state) and T.Text or T.Sub })
        end
        function obj:Set(v, silent)
            state = v and true or false
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, state)
            end
            if not silent then
                safe(o.Callback, state)
            end
        end
        function obj:Get()
            return state
        end
        New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
            function()
                obj:Set(not state)
            end
        )

        if hasBind then
            local key, listening = o.Keybind, false
            local mode = o.KeyMode or "Toggle"
            local cap = Keycap(f, { Position = UDim2.new(1, -(4 + boxW + 10 + extraW), 0, 20) })
            local btn = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -(4 + boxW + 10 + extraW), 0, 20),
                Size = UDim2.fromOffset(92, 26),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 2,
                Parent = f,
            })
            local function paintKey()
                cap.set(listening and NextUI:Localize("keybindCapture", "Press a key...") or keyName(key), listening)
            end
            NextUI:BindLocalization(f, paintKey)
            local function setKey(k)
                key, listening = k, false
                NextUI._listening = false
                paintKey()
                if o.Flag then
                    NextUI:SetFlag(o.Flag .. "_key", k)
                end
            end
            function obj:SetKey(k)
                setKey(k)
            end
            function obj:GetKey()
                return key
            end
            btn.MouseButton1Click:Connect(function()
                listening = not listening
                NextUI._listening = listening
                paintKey()
            end)
            connect(UIS.InputBegan, function(i, gp)
                if listening then
                    local t = i.UserInputType
                    if t == Enum.UserInputType.Keyboard then
                        setKey(i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode or nil)
                    elseif t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3 then
                        setKey(t)
                    end
                    return
                end
                if gp or obj:IsLocked() or not bindMatch(i, key) then
                    return
                end
                if mode == "Hold" then
                    obj:Set(true)
                else
                    obj:Set(not state)
                end
            end)
            connect(UIS.InputEnded, function(i)
                if mode == "Hold" and state and bindMatch(i, key) then
                    obj:Set(false)
                end
            end)
            NextUI._keybinds = NextUI._keybinds or {}
            table.insert(NextUI._keybinds, {
                name = TC(o.Title or o.Name or ""),
                frame = f,
                key = function()
                    return key
                end,
                mode = function()
                    return mode
                end,
                state = function()
                    return state
                end,
            })
            NextUI:_AddPaint(paintKey, f)
            if o.Flag then
                register(o.Flag .. "_key", {
                    Set = function(_, k)
                        setKey(k)
                    end,
                    Get = function()
                        return key
                    end,
                }, key)
            end
            paintKey()
        end

        NextUI:_AddPaint(paint, f)
        register(o.Flag, obj, false)
        obj:Set(o.Default or false, true)
        if o.Color ~= nil or o.Options ~= nil then
            inlineExtras(f, o, obj, boxW)
        end
        lockable(f, o, obj)
        return obj
    end
end
