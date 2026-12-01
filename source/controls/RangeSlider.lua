-- Propósito: Construye el control RangeSlider.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddRangeSlider(o)
        local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
        local base = hgt(o)
        local f = row(base + 22)
        head(f, o, 124, base)
        local suffix = o.Suffix or ""
        local val = Text(
            f,
            "",
            right(f, 112, 20, {
                TextSize = 11,
                TextColor3 = "$Sub",
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
        )
        local bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(8, base + 8),
            Size = UDim2.new(1, -16, 0, 6),
            BackgroundColor3 = "$Off",
            Parent = f,
        }, { Corner(3), Stroke("Border", 0.3) })
        local fill = New("Frame", { BackgroundColor3 = "$Accent", BorderSizePixel = 0, Parent = bar }, { Corner(3) })
        local function knob()
            return New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 3,
                Parent = bar,
            }, {
                Corner(7),
                New("UIStroke", { Color = "$Accent", Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
            })
        end
        local kLo, kHi = knob(), knob()
        local obj, lo, hi, dragging = {}, min, max, nil

        local function snap(v)
            v = math.clamp(math.floor(v / inc + 0.5) * inc, min, max)
            return math.floor(v * 10000 + 0.5) / 10000
        end
        local function paint()
            local span = (max == min) and 1 or (max - min)
            local a, b = (lo - min) / span, (hi - min) / span
            Tween(fill, { Position = UDim2.fromScale(a, 0), Size = UDim2.fromScale(b - a, 1) }, 0.06)
            Tween(kLo, { Position = UDim2.new(a, 0, 0.5, 0) }, 0.06)
            Tween(kHi, { Position = UDim2.new(b, 0, 0.5, 0) }, 0.06)
            val.Text = tostring(lo) .. suffix .. " to " .. tostring(hi) .. suffix
        end
        local function apply(a, b, silent)
            a, b = snap(tonumber(a) or min), snap(tonumber(b) or max)
            if a > b then
                a, b = b, a
            end
            lo, hi = a, b
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, { lo, hi })
            end
            if not silent then
                safe(o.Callback, lo, hi)
            end
        end
        function obj:Set(v, silent)
            if type(v) == "table" then
                apply(v[1] or v.Min, v[2] or v.Max, silent)
            end
        end
        function obj:SetRange(a, b, silent)
            apply(a, b, silent)
        end
        function obj:SetMin(v, silent)
            apply(math.min(tonumber(v) or min, hi), hi, silent)
        end
        function obj:SetMax(v, silent)
            apply(lo, math.max(tonumber(v) or max, lo), silent)
        end
        function obj:Get()
            return lo, hi
        end

        local function valueAt(x)
            local w = math.max(bar.AbsoluteSize.X, 1)
            return min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
        end
        local function drag(x)
            local v = snap(valueAt(x))
            if dragging == "lo" then
                apply(math.min(v, hi), hi)
            else
                apply(lo, math.max(v, lo))
            end
        end
        local function grow(k, big)
            Tween(k, { Size = UDim2.fromOffset(big and 17 or 14, big and 17 or 14) }, 0.08)
        end

        local hit = New("TextButton", {
            Position = UDim2.fromOffset(0, base - 4),
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            Text = "",
            Parent = f,
        })
        hit.InputBegan:Connect(function(i)
            if not isPress(i) then
                return
            end
            local v = valueAt(i.Position.X)
            if lo == hi then
                dragging = (v < lo or (v <= lo and lo >= max)) and "lo" or "hi"
            else
                dragging = math.abs(v - lo) <= math.abs(v - hi) and "lo" or "hi"
            end
            grow(dragging == "lo" and kLo or kHi, true)
            drag(i.Position.X)
        end)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                drag(i.Position.X)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = nil
                grow(kLo, false)
                grow(kHi, false)
            end
        end)

        local d = o.Default
        local defLo = (type(d) == "table" and (d[1] or d.Min)) or o.DefaultMin or min
        local defHi = (type(d) == "table" and (d[2] or d.Max)) or o.DefaultMax or max
        hit.MouseButton2Click:Connect(function()
            apply(defLo, defHi)
        end)
        register(o.Flag, obj, { defLo, defHi })
        apply(defLo, defHi, true)
        lockable(f, o, obj)
        return obj
    end
end
