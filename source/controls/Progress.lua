-- Propósito: Construye el control Progress.
return function(context)
    local NextUI = context.NextUI
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local safe = context.safe
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddProgress(o)
        local min, max = o.Min or 0, o.Max or 100
        local base = hgt(o)
        local f = row(base + 20)
        head(f, o, 74, base)
        local val = Text(
            f,
            "",
            right(f, 66, 20, {
                TextSize = 11,
                TextColor3 = "$Sub",
                TextXAlignment = Enum.TextXAlignment.Right,
            })
        )
        local bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(4, base + 6),
            Size = UDim2.new(1, -8, 0, 8),
            BackgroundColor3 = "$Off",
            ClipsDescendants = true,
            Parent = f,
        }, { Corner(4), Stroke("Border", 0.3) })
        local fill = New("Frame", {
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = o.Color or "$Accent",
            BorderSizePixel = 0,
            Parent = bar,
        }, { Corner(4) })
        local obj, value = {}, min
        function obj:Set(v, silent)
            value = math.clamp(tonumber(v) or min, min, max)
            local a = (max == min) and 0 or (value - min) / (max - min)
            Tween(fill, { Size = UDim2.fromScale(a, 1) }, o.Smooth == false and 0 or 0.3)
            if o.Suffix then
                val.Text = tostring(math.floor(value * 100 + 0.5) / 100) .. o.Suffix
            else
                val.Text = tostring(math.floor(a * 100 + 0.5)) .. "%"
            end
            if o.Flag then
                NextUI:SetFlag(o.Flag, value)
            end
            if not silent then
                safe(o.Callback, value)
            end
        end
        function obj:Get()
            return value
        end
        register(o.Flag, obj, min)
        obj:Set(o.Default or o.Value or min, true)
        return obj
    end
end
