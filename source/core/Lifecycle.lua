-- Propósito: Libera recursos independientes y permite reintentar un cierre que falló.
return function(context)
    local nextUI = context.NextUI
    function nextUI:Destroy()
        if self._destroyed or self._destroying then
            return true
        end
        self._destroying = true
        if self._cancelKeyCapture then
            self._cancelKeyCapture()
        end
        self._listening = false
        if not self._destroyNotified then
            self._destroyNotified = true
            self:_Emit("Destroying")
        end
        local failures = {}
        local function cleanup(label, callback)
            local ok, message = pcall(callback)
            if not ok then
                table.insert(failures, label .. ": " .. tostring(message))
            end
        end
        self._themeGen = (self._themeGen or 0) + 1
        for _, connection in ipairs(self._conns) do
            cleanup("connection", function()
                connection:Disconnect()
            end)
        end
        for _, panel in ipairs(table.clone(self._panels or {})) do
            cleanup("panel", function()
                panel:Destroy()
            end)
        end
        if self.Watermark then
            self.Watermark._dead = true
        end
        if self.KeybindList then
            self.KeybindList._dead = true
        end
        self._glass, self._glassLayers, self.Windows = {}, {}, {}
        cleanup("blur", context.updateBlur)
        if self._CancelWipes then
            cleanup("theme", function()
                self:_CancelWipes()
            end)
        end
        for _, name in ipairs({ "Gui", "PanelGui", "WatermarkGui" }) do
            if self[name] then
                cleanup(name, function()
                    self[name]:Destroy()
                    self[name] = nil
                end)
            end
        end
        if context.Notify then
            cleanup("notifications", function()
                context.Notify:Destroy()
            end)
        end
        if #failures == 0 then
            self._conns, self._binds, self._paints, self._drops = {}, {}, {}, {}
            self._configLists, self._tips, self._index = {}, {}, {}
            self._scrollers, self._scrollHooked, self._scrollDrag = {}, nil, nil
            self.Watermark, self.KeybindList, self._keybinds = nil, nil, {}
            self._panels, self._panelZ = {}, 0
            if context.genv.NextUI == self then
                context.genv.NextUI = nil
            end
            context.clearListeners()
            self._destroyed = true
        end
        self._destroying = false
        return #failures == 0, failures
    end
end
