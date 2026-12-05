-- Propósito: Provee controles básicos, bloqueo y desplazamiento.
local Geometry = require("rendering.ScrollGeometry")
return function(context)
    local UIS = context.UIS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local T = context.T
    local resolveIcon = context.resolveIcon
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local textWidth = context.textWidth
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local hoverable = context.hoverable

    local function uiScaleOf(o)
        local s = 1
        while o do
            local u = o:FindFirstChildOfClass("UIScale")
            if u then
                s = s * u.Scale
            end
            o = o.Parent
        end
        return s
    end

    local function ensureScrollHook()
        if NextUI._scrollHooked then
            return
        end
        NextUI._scrollHooked = true
        connect(UIS.InputChanged, function(i)
            if not isMove(i) then
                return
            end
            local d = NextUI._scrollDrag
            if d then
                d.dragTo(i.Position.Y)
                return
            end
            if i.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            local pos = Vector2.new(i.Position.X, i.Position.Y)
            for idx = #NextUI._scrollers, 1, -1 do
                local s = NextUI._scrollers[idx]
                if not s.holder.Parent then
                    table.remove(NextUI._scrollers, idx)
                else
                    local over = s.thumb.Visible and hoverable(s.sf, pos, s.ignoreCovered) or false
                    if over ~= s.hover then
                        s.hover = over
                        s.refresh()
                    end
                end
            end
        end)
        connect(UIS.InputEnded, function(i)
            local d = NextUI._scrollDrag
            if d and isPress(i) then
                NextUI._scrollDrag = nil
                d.drag = false
                d.refresh()
            end
        end)
    end

    local function Scroller(sf, ignoreCovered)
        sf.ScrollBarThickness = 0
        local z = sf.ZIndex + 5
        local holder = New("Frame", {
            Name = "Scroller",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AnchorPoint = sf.AnchorPoint,
            Position = sf.Position,
            Size = sf.Size,
            Visible = sf.Visible,
            ZIndex = z,
            Parent = sf.Parent,
        })
        local thumb = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -Geometry.thumbInset, 0, 0),
            Size = UDim2.new(0, Geometry.thumbWidth, 0.2, 0),
            BackgroundColor3 = "$Accent",
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = z,
            Parent = holder,
        }, { Corner(2) })
        local s = {
            sf = sf,
            holder = holder,
            thumb = thumb,
            hover = false,
            thumbHover = false,
            drag = false,
            last = 0,
            token = 0,
            cur = 1,
            ignoreCovered = ignoreCovered,
        }

        local function metrics()
            local k = uiScaleOf(sf)
            return sf.AbsoluteWindowSize.Y / k, sf.AbsoluteCanvasSize.Y / k
        end

        function s.refresh()
            local win, canvas = metrics()
            local can = win > 0 and canvas > win + 1
            thumb.Visible = can
            if not can then
                return
            end
            local ratio = math.clamp(win / canvas, 0.08, 1)
            local frac = math.clamp(sf.CanvasPosition.Y / (canvas - win), 0, 1)
            thumb.Size = UDim2.new(0, Geometry.thumbWidth, ratio, 0)
            thumb.Position = UDim2.new(1, -Geometry.thumbInset, frac * (1 - ratio), 0)
            local shown = s.hover or s.drag or s.thumbHover or (os.clock() - s.last) < 0.9
            local target = 1
            if shown then
                target = (s.drag or s.thumbHover) and 0.1 or 0.45
            end
            if s.cur ~= target then
                s.cur = target
                Tween(thumb, { BackgroundTransparency = target }, 0.15)
            end
        end

        function s.dragTo(y)
            local win, canvas = metrics()
            local ratio = math.clamp(win / canvas, 0.08, 1)
            local free = holder.AbsoluteSize.Y * (1 - ratio)
            if free <= 0 or canvas <= win then
                return
            end
            local v = s.startPos + (y - s.startY) / free * (canvas - win)
            sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, math.clamp(v, 0, canvas - win))
        end

        thumb.InputBegan:Connect(function(i)
            if isPress(i) then
                s.drag, s.startY, s.startPos = true, i.Position.Y, sf.CanvasPosition.Y
                NextUI._scrollDrag = s
                s.refresh()
            end
        end)
        thumb.MouseEnter:Connect(function()
            s.thumbHover = true
            s.refresh()
        end)
        thumb.MouseLeave:Connect(function()
            s.thumbHover = false
            s.refresh()
        end)

        sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            s.last = os.clock()
            s.token = s.token + 1
            local mine = s.token
            s.refresh()
            task.delay(1, function()
                if s.token == mine then
                    s.refresh()
                end
            end)
        end)
        sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(s.refresh)
        sf:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(s.refresh)
        for _, prop in ipairs({ "Position", "Size", "AnchorPoint", "Visible" }) do
            sf:GetPropertyChangedSignal(prop):Connect(function()
                holder[prop] = sf[prop]
            end)
        end

        table.insert(NextUI._scrollers, s)
        ensureScrollHook()
        task.defer(s.refresh)
        return s
    end

    local function Spinner(parent, size, props)
        local ring = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            Visible = false,
            Parent = parent,
        }, { Corner(math.ceil(size / 2)) })
        for k, v in pairs(props or {}) do
            ring[k] = v
        end
        local st = New(
            "UIStroke",
            { Color = "$Accent", Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ring }
        )
        local grad = New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.5, 0.4),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = st,
        })
        local conn
        local function spin(on)
            ring.Visible = on and true or false
            if on and not conn then
                conn = RunService.RenderStepped:Connect(function(dt)
                    grad.Rotation = (grad.Rotation + 420 * dt) % 360
                end)
                table.insert(NextUI._conns, conn)
            elseif not on and conn then
                conn:Disconnect()
                conn = nil
            end
        end
        return ring, spin
    end

    local function Keycap(parent, props)
        local st = Stroke("Border", 0.2)
        local frame = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Size = UDim2.fromOffset(28, 22),
            BackgroundColor3 = "$Element",
            Parent = parent,
        }, { Corner(5), st })
        for k, v in pairs(props or {}) do
            frame[k] = v
        end
        local label = Text(frame, "", {
            Size = UDim2.fromScale(1, 1),
            Font = T.FontBold,
            TextSize = 11,
            TextColor3 = "$Sub",
            TextXAlignment = Enum.TextXAlignment.Center,
        })
        local pulse = 0
        local api = { Frame = frame }
        function api.set(text, listening)
            pulse = pulse + 1
            local mine = pulse
            label.Text = text
            local w = math.max(28, math.ceil(textWidth(text, fs(11), T.FontBold)) + 18)
            Tween(frame, { Size = UDim2.fromOffset(w, 22) }, 0.12)
            Tween(st, { Color = listening and T.Accent or T.Border, Transparency = listening and 0 or 0.2 })
            Tween(label, { TextColor3 = listening and T.Accent or T.Sub, TextTransparency = 0 }, 0.1)
            if listening then
                task.spawn(function()
                    local dim = true
                    while pulse == mine and frame.Parent do
                        Tween(label, { TextTransparency = dim and 0.6 or 0 }, 0.5)
                        dim = not dim
                        task.wait(0.5)
                    end
                end)
            end
        end
        return api
    end

    local function lockable(host, o, obj, dropKey, onChange)
        local locked = false
        local shield = New("TextButton", {
            Name = "Locked",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = "$Card",
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            Active = true,
            Visible = false,
            ZIndex = 9,
            Parent = host,
        }, { Corner(5) })

        local reason = { label = shield, text = tostring(o.LockedReason or ""), cut = true, needVisible = true }
        table.insert(NextUI._tips, reason)
        function obj:SetLockedReason(text)
            reason.text = text ~= nil and tostring(text) or ""
        end

        function obj:SetLocked(v, why)
            if why ~= nil then
                reason.text = tostring(why)
            end
            locked = v and true or false
            if locked then
                local d = NextUI._drops[dropKey or host]
                if d then
                    pcall(d, false)
                end
                shield.Visible = true
                Tween(shield, { BackgroundTransparency = 0.45 }, 0.15)
            else
                shield.Visible = false
                shield.BackgroundTransparency = 1
            end
            if onChange then
                onChange(locked)
            end
        end
        function obj:IsLocked()
            return locked
        end
        if o.Locked == true then
            obj:SetLocked(true)
        end
    end

    function NextUI._toggleDrop(frame)
        for f, fn in pairs(NextUI._drops) do
            if f == frame then
                fn()
            else
                fn(false)
            end
        end
    end

    local function makeDrop(f, h, bodyH)
        local open = false
        local function set(force)
            if force == nil then
                open = not open
            else
                open = force
            end
            Tween(f, { Size = UDim2.new(1, 0, 0, open and (h + bodyH()) or h) }, 0.18)
            return open
        end
        NextUI._drops[f] = set
        return set
    end

    local function Switch(props)
        local st = Stroke("Border", 0.4)
        local sw = New("Frame", props, { Corner(10), st })
        local knob = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Parent = sw,
        }, { Corner(7) })
        return function(on)
            Tween(sw, { BackgroundColor3 = on and T.Accent or T.Off })
            Tween(knob, { BackgroundColor3 = on and T.OnAccent or Color3.new(1, 1, 1) })
            Tween(st, { Color = on and T.Accent or T.Border })
            Tween(knob, { Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) })
        end,
            sw
    end

    local function Checkbox(props)
        local st = Stroke("Sub", 0.5)
        local box = New("Frame", props, { Corner(4), st })
        local mark = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            Image = resolveIcon("check") or "",
            ImageColor3 = "$OnAccent",
            ImageTransparency = 1,
            Parent = box,
        })
        return function(on)
            Tween(box, { BackgroundColor3 = on and T.Accent or T.Card })
            Tween(st, { Transparency = on and 1 or 0.5 })
            Tween(mark, { ImageTransparency = on and 0 or 1 })
        end,
            box
    end

    context.uiScaleOf = uiScaleOf
    context.ensureScrollHook = ensureScrollHook
    context.Scroller = Scroller
    context.Spinner = Spinner
    context.Keycap = Keycap
    context.lockable = lockable
    context.makeDrop = makeDrop
    context.Switch = Switch
    context.Checkbox = Checkbox
end
