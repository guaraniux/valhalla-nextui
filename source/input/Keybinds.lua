-- Propósito: Interpreta teclas y administra el atajo de menú.
return function(context)
    local NextUI = context.NextUI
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

    context.keyName = keyName
    context.bindMatch = bindMatch
end
