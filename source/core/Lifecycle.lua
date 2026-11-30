-- Propósito: Notifica y libera los recursos visuales de la instancia.
return function(context)
local genv = context.genv
local NextUI = context.NextUI
local updateBlur = context.updateBlur
local Notify = context.Notify

function NextUI:Destroy()
	if self._destroyed or self._destroying then return true end
	self._destroying = true
	self:_Emit("Destroying")
	self._themeGen = (self._themeGen or 0) + 1
	for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
	self._glass, self._glassLayers, self.Windows = {}, {}, {}
	updateBlur()
	self._conns, self._binds, self._paints, self._drops, self._configLists, self._tips, self._index = {}, {}, {}, {}, {}, {}, {}
	self._scrollers, self._scrollHooked, self._scrollDrag = {}, nil, nil
	if self._CancelWipes then self:_CancelWipes() end
	if self.Gui then self.Gui:Destroy() end
	if self.PanelGui then self.PanelGui:Destroy() end
	if self.Watermark then self.Watermark._dead = true end
	if self.WatermarkGui then self.WatermarkGui:Destroy() end
	self.WatermarkGui, self.Watermark = nil, nil
	if self.KeybindList then
		self.KeybindList._dead = true
		self.KeybindList = nil
	end
	self._keybinds = {}
	self.PanelGui, self._panels, self._panelZ = nil, {}, 0
	if Notify then pcall(function() Notify:Destroy() end) end
	if genv.NextUI == self then genv.NextUI = nil end
	self._destroyed = true
	self._destroying = false
	context.clearListeners()
	return true
end


end
