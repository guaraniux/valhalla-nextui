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
        local function releaseInput()
            local focused = UIS:GetFocusedTextBox()
            if focused and focused:IsDescendantOf(win.Gui) then
                focused:ReleaseFocus()
            end
            if NextUI._cancelKeyCapture then
                NextUI._cancelKeyCapture()
            end
        end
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
            if state == self.Visible then
                return
            end
            self.Visible = state
            updateBlur()
            if state then
                main.Visible = true
                scale.Scale = 0.94
                Tween(scale, { Scale = 1 }, 0.18)
                task.delay(0.2, snapMain)
            else
                releaseInput()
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
        local function visible(object)
            if not object.Parent then
                return false
            end
            while object do
                if object:IsA("GuiObject") and not object.Visible then
                    return false
                end
                if object:IsA("ScreenGui") and not object.Enabled then
                    return false
                end
                object = object.Parent
            end
            return true
        end
        connect(UIS.InputBegan, function(i)
            if NextUI._destroying or NextUI._destroyed then
                return
            end
            for _, k in ipairs(NextUI.ToggleKeys) do
                if i.KeyCode == k then
                    local focused = UIS:GetFocusedTextBox()
                    if focused then
                        if not focused.Parent or (focused:IsDescendantOf(win.Gui) and not visible(focused)) then
                            focused:ReleaseFocus()
                        else
                            return
                        end
                    end
                    if NextUI._listening then
                        local owner = NextUI._keyCaptureOwner
                        if owner and not visible(owner) and NextUI._cancelKeyCapture then
                            NextUI._cancelKeyCapture()
                        else
                            return
                        end
                    end
                    win:Toggle()
                    return
                end
            end
        end)
        if UIS.WindowFocusReleased then
            connect(UIS.WindowFocusReleased, function()
                if NextUI._cancelKeyCapture then
                    NextUI._cancelKeyCapture()
                end
            end)
        end
    end
end
