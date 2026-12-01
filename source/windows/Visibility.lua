-- Propósito: Muestra u oculta la ventana y conecta su tecla de acceso.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local updateBlur = context.updateBlur
    local Tween = context.Tween
    local connect = context.connect
    return function(scope)
        local win = scope.win
        local main = scope.main
        local scale = scope.scale
        local snapMain = scope.snapMain
        local popup = scope.popup
        local closePicker = popup.close
        function win:Toggle(state)
            if self._intro then
                if state ~= nil then
                    self._queued = state
                end
                return
            end
            if state == nil then
                state = not self.Visible
            end
            self.Visible = state
            updateBlur()
            if state then
                main.Visible = true
                scale.Scale = 0.94
                Tween(scale, { Scale = 1 }, 0.18)
                task.delay(0.2, snapMain)
            else
                NextUI._toggleDrop(nil)
                closePicker()
                Tween(scale, { Scale = 0.94 }, 0.12)
                task.delay(0.12, function()
                    if not win.Visible then
                        main.Visible = false
                    end
                end)
            end
        end
        connect(UIS.InputBegan, function(i)
            if NextUI._listening or UIS:GetFocusedTextBox() then
                return
            end
            for _, k in ipairs(NextUI.ToggleKeys) do
                if i.KeyCode == k then
                    win:Toggle()
                    return
                end
            end
        end)
    end
end
