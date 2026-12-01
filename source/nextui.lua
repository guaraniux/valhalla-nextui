--[[
	NextUI v1.3.5 ~ by Len

	MIT License

	Copyright (c) 2026 Len

	Permission is hereby granted, free of charge, to any person obtaining a copy
	of this software and associated documentation files (the "Software"), to deal
	in the Software without restriction, including without limitation the rights
	to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
	copies of the Software, and to permit persons to whom the Software is
	furnished to do so, subject to the following conditions:

	The above copyright notice and this permission notice shall be included in all
	copies or substantial portions of the Software.

	THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
	IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
	FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
	AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
	LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
	OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
	SOFTWARE.
]]

-- Propósito: Compone la biblioteca mediante sus instaladores especializados.
local context = require("core.Services")()
require("core.Metadata")(context)
require("appearance.Palette")(context)
require("core.Instance")(context)
require("core.Events")(context)
require("state.Flags")(context)
require("runtime.ExecutorInfo")(context)
require("localization.Localizer")(context)
require("localization.Bindings")(context)
require("text.TitleFormatter")(context)
require("appearance.Blur")(context)
require("core.Assets")(context)
require("core.Primitives")(context)
require("state.Visibility")(context)
require("appearance.Theme")(context)
require("appearance.Preferences")(context)
require("notifications.Notifications")(context)
require("controls.Primitives")(context)
require("controls.Factory")(context)
require("core.Registry")(context)
require("windows.MainWindow")(context)
require("windows.ExtraWindow")(context)
require("overlays.Watermark")(context)
require("overlays.KeybindList")(context)
require("persistence.Config")(context)
require("persistence.Data")(context)
require("core.Lifecycle")(context)
context.genv.NextUI = context.NextUI
return context.NextUI
