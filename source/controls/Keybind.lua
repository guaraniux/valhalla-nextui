-- Propósito: Construye el control Keybind.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local TC = context.TC
    local New = context.New
    local connect = context.connect
    local safe = context.safe
    local keyName = context.keyName
    local bindMatch = context.bindMatch
    local Keycap = context.Keycap
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddKeybind(o)
        local h = hgt(o)
        local f = row(h)
        local _, setTitle = head(f, o, 108, h)
        local mode = o.Mode or "Press"
        local key, listening, state = o.Default, false, false
        local cap = Keycap(f, { Position = UDim2.new(1, -4, 0, 20) })
        local btn = New(
            "TextButton",
            right(f, 100, 26, {
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 2,
            })
        )
        local function paint()
            cap.set(
                listening and (o.ListeningText or NextUI:Localize("keybindCapture", "Press a key...")) or keyName(key),
                listening
            )
        end
        local obj = {}
        local function cancelCapture()
            listening = false
            if NextUI._cancelKeyCapture == cancelCapture then
                NextUI._listening = false
                NextUI._cancelKeyCapture = nil
                NextUI._keyCaptureOwner = nil
            end
            if f.Parent then
                paint()
            end
        end
        function obj:SetTitle(title)
            setTitle(title)
        end
        function obj:SetListeningText(text)
            o.ListeningText = tostring(text or NextUI:Localize("keybindCapture", "Press a key..."))
            paint()
        end

        context.bindOption(f, o, "ListeningText", function(text)
            obj:SetListeningText(text)
        end)
        NextUI:BindLocalization(f, paint)
        function obj:Set(k, silent)
            if k == nil and o.Required then
                k = o.Default
            end
            if k ~= nil then
                if typeof(k) ~= "EnumItem" then
                    return false
                end
                local keyboard = k.EnumType == Enum.KeyCode and k ~= Enum.KeyCode.Unknown
                local mouse = not o.KeyboardOnly
                    and not o.MenuKey
                    and (k == Enum.UserInputType.MouseButton2 or k == Enum.UserInputType.MouseButton3)
                if not keyboard and not mouse then
                    return false
                end
            end
            key = k
            cancelCapture()
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, k)
            end
            if o.MenuKey then
                NextUI:SetMenuKey(k, o.KeepInsert)
            end
            if not silent then
                safe(o.ChangedCallback, key)
            end
            return true
        end
        function obj:Get()
            return key
        end
        function obj:GetState()
            return state
        end
        btn.MouseButton1Click:Connect(function()
            if listening then
                cancelCapture()
            else
                if NextUI._cancelKeyCapture then
                    NextUI._cancelKeyCapture()
                end
                listening = true
                NextUI._listening = true
                NextUI._cancelKeyCapture = cancelCapture
                NextUI._keyCaptureOwner = f
                paint()
            end
        end)
        f.Destroying:Connect(function()
            if listening then
                cancelCapture()
            end
        end)
        connect(UIS.InputBegan, function(i, gp)
            if listening then
                local t = i.UserInputType
                if t == Enum.UserInputType.Keyboard then
                    obj:Set(i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode or nil)
                elseif o.MenuKey then
                elseif
                    not o.KeyboardOnly
                    and (t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3)
                then
                    obj:Set(t)
                end
                return
            end
            if gp or o.MenuKey or obj:IsLocked() or not bindMatch(i, key) then
                return
            end
            if mode == "Hold" then
                state = true
                safe(o.Callback, true)
            elseif mode == "Toggle" then
                state = not state
                safe(o.Callback, state)
            else
                safe(o.Callback, key)
            end
        end, f)
        connect(UIS.InputEnded, function(i)
            if mode == "Hold" and state and bindMatch(i, key) then
                state = false
                safe(o.Callback, false)
            end
        end, f)
        NextUI:_AddPaint(paint, f)
        if not o.MenuKey and o.ShowInList ~= false then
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
        end
        register(o.Flag, obj, key)
        paint()
        safe(o.ChangedCallback, key)
        if o.MenuKey then
            NextUI:SetMenuKey(key, o.KeepInsert)
        end
        lockable(f, o, obj)
        return obj
    end
end
