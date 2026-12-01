-- Propósito: Construye el control Textbox.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local safe = context.safe
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddTextbox(o)
        local h = hgt(o)
        local f = row(h)
        head(f, o, 126, h)

        local st = Stroke("Border", 0.3)
        local frame = New("Frame", right(f, 112, 26, { BackgroundColor3 = "$Element" }), { Corner(4), st })
        local box = New("TextBox", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 1, 0),
            BackgroundTransparency = 1,
            Text = o.Default or "",
            PlaceholderText = context.optionText(o, "Placeholder", NextUI:Message("ui.typeHere", "Type here")),
            PlaceholderColor3 = "$Sub",
            TextColor3 = "$Text",
            Font = T.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ClipsDescendants = true,
            TextWrapped = false,
            Parent = frame,
        })
        box.Focused:Connect(function()
            Tween(st, { Color = T.Accent, Transparency = 0 })
        end)
        box.FocusLost:Connect(function(enter)
            Tween(st, { Color = T.Border, Transparency = 0.3 })
            if o.Numeric then
                box.Text = tostring(tonumber(box.Text) or "")
            end
            if o.Flag then
                NextUI:SetFlag(o.Flag, box.Text)
            end
            if o.Finished == false or enter then
                safe(o.Callback, box.Text, enter)
            end
        end)
        local obj = {}
        function obj:Set(s)
            box.Text = s
            if o.Flag then
                NextUI:SetFlag(o.Flag, s)
            end
        end
        function obj:Get()
            return box.Text
        end
        register(o.Flag, obj, box.Text)
        lockable(f, o, obj, nil, function(l)
            box.TextEditable = not l
        end)
        return obj
    end
    self.AddInput = self.AddTextbox
end
