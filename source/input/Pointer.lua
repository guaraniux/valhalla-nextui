-- Propósito: Interpreta puntero, toques y visibilidad interactiva.
return function(context)
    local function isPress(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    local function isMove(i)
        return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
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

    context.isPress = isPress
    context.isMove = isMove
    context.inside = inside
    context.hoverable = hoverable
end
