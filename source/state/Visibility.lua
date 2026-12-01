-- Propósito: Combina visibilidad manual y condición de una flag sin modificar sus valores.
return function(context)
    local nextUI = context.NextUI
    local connect = context.connect
    context.bindVisibility = function(frame, rule, searchEntry)
        local manualVisible = true
        local flag, expected
        if rule ~= nil then
            if type(rule) == "string" then
                flag, expected = rule, true
            else
                assert(type(rule) == "table", "VisibleWhen must be a flag or rule table")
                flag, expected = rule.Flag, rule.Equals
                if expected == nil then
                    expected = true
                end
            end
            assert(type(flag) == "string" and flag ~= "", "VisibleWhen requires a flag")
        end
        local function update()
            local visible = manualVisible and (flag == nil or nextUI.Flags[flag] == expected)
            frame.Visible = visible
            if searchEntry then
                searchEntry.visible = visible
            end
        end
        if flag then
            local disconnect = nextUI:On("FlagChanged", function(changed)
                if changed == flag then
                    update()
                end
            end)
            connect(frame.Destroying, disconnect)
            update()
        end
        return function(visible)
            manualVisible = visible and true or false
            update()
        end
    end
end
