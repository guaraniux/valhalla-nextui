-- Propósito: Publica cambios de flags para dependencias nativas de controles.
return function(context)
    local nextUI = context.NextUI
    function nextUI:SetFlag(flag, value)
        assert(type(flag) == "string" and flag ~= "", "Flag must be a nonempty string")
        local previous = self.Flags[flag]
        self.Flags[flag] = value
        if previous ~= value then
            self:_Emit("FlagChanged", flag, value, previous)
        end
    end
end
