-- Propósito: Simula jerarquía, geometría y eventos GUI para regresiones de composición.
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

return function(width, height, touch)
    local function signal()
        local entries = {}
        return {
            Connect = function(_, callback)
                local connection = { Connected = true, callback = callback }
                function connection:Disconnect()
                    self.Connected = false
                end
                table.insert(entries, connection)
                return connection
            end,
            Fire = function(_, ...)
                for _, entry in ipairs(table.clone(entries)) do
                    if entry.Connected then
                        entry.callback(...)
                    end
                end
            end,
            DisconnectAll = function()
                for _, entry in ipairs(entries) do
                    entry:Disconnect()
                end
            end,
        }
    end
    local events = {
        InputBegan = true,
        InputChanged = true,
        InputEnded = true,
        MouseEnter = true,
        MouseLeave = true,
        MouseButton1Click = true,
        MouseButton2Click = true,
        Focused = true,
        FocusLost = true,
        Changed = true,
        Destroying = true,
    }
    local methods = {}
    local metatable = {}
    local function combinedScale(node)
        if not node then
            return 1
        end
        local factor = combinedScale(node.Parent)
        for _, child in ipairs(node._children) do
            if child.ClassName == "UIScale" then
                factor = factor * (child.Scale or 1)
            end
        end
        return factor
    end
    function methods:IsA(name)
        return name == self.ClassName
            or (name == "GuiBase2d" and (self:IsA("GuiObject") or self.ClassName == "ScreenGui"))
            or (name == "GuiObject" and self.ClassName:match("Frame$"))
            or (
                name == "GuiObject"
                and (
                    self.ClassName:match("Button$")
                    or self.ClassName:match("Label$")
                    or self.ClassName == "TextBox"
                    or self.ClassName == "CanvasGroup"
                )
            )
    end
    function methods:GetChildren()
        return table.clone(self._children)
    end
    function methods:FindFirstChild(name)
        for _, child in ipairs(self._children) do
            if child.Name == name then
                return child
            end
        end
        return nil
    end
    function methods:FindFirstChildOfClass(name)
        for _, child in ipairs(self._children) do
            if child.ClassName == name then
                return child
            end
        end
        return nil
    end
    function methods:IsDescendantOf(parent)
        local node = self.Parent
        while node do
            if node == parent then
                return true
            end
            node = node.Parent
        end
        return false
    end
    function methods:GetPropertyChangedSignal(name)
        self._signals[name] = self._signals[name] or signal()
        return self._signals[name]
    end
    function methods:SetAttribute(name, value)
        self._attributes[name] = value
    end
    function methods:GetAttribute(name)
        return self._attributes[name]
    end
    function methods:CaptureFocus()
        self._focused = true
        self.Focused:Fire()
    end
    function methods:ReleaseFocus()
        self._focused = false
        self.FocusLost:Fire(false)
    end
    function methods:IsFocused()
        return self._focused == true
    end
    function methods:Destroy()
        if self._destroyed then
            return
        end
        self.Destroying:Fire()
        for _, child in ipairs(self:GetChildren()) do
            child:Destroy()
        end
        self.Parent = nil
        for _, event in pairs(self._signals) do
            event:DisconnectAll()
        end
        self._destroyed = true
    end
    metatable.__index = function(self, key)
        if methods[key] then
            return methods[key]
        end
        if events[key] then
            return methods.GetPropertyChangedSignal(self, key)
        end
        local properties = self._properties
        if key == "AbsoluteSize" then
            if self.ClassName == "ScreenGui" or self.ClassName == "CoreGui" then
                return roblox.Vector2.new(width, height)
            end
            local parentSize = self.Parent and self.Parent.AbsoluteSize or roblox.Vector2.new(width, height)
            local size = properties.Size or roblox.UDim2.new()
            local ownScale = self:FindFirstChildOfClass("UIScale")
            local parentScale = combinedScale(self.Parent)
            return roblox.Vector2.new(
                parentSize.X * size.X.Scale + size.X.Offset * parentScale,
                parentSize.Y * size.Y.Scale + size.Y.Offset * parentScale
            ) * (ownScale and ownScale.Scale or 1)
        end
        if key == "AbsolutePosition" then
            local parentSize = self.Parent and self.Parent.AbsoluteSize or roblox.Vector2.new(width, height)
            local origin = self.Parent and self.Parent.AbsolutePosition or roblox.Vector2.zero
            local position, anchor =
                properties.Position or roblox.UDim2.new(), properties.AnchorPoint or roblox.Vector2.zero
            local factor = combinedScale(self.Parent)
            return origin
                + roblox.Vector2.new(
                    parentSize.X * position.X.Scale + position.X.Offset * factor,
                    parentSize.Y * position.Y.Scale + position.Y.Offset * factor
                )
                - roblox.Vector2.new(self.AbsoluteSize.X * anchor.X, self.AbsoluteSize.Y * anchor.Y)
        end
        if key == "AbsoluteCanvasSize" then
            return self.AbsoluteSize
        end
        if key == "AbsoluteWindowSize" then
            return self.AbsoluteSize
        end
        if properties[key] ~= nil then
            return properties[key]
        end
        local defaults = {
            Visible = true,
            Enabled = true,
            BackgroundTransparency = 0,
            Scale = 1,
            ZIndex = 1,
            Text = "",
            Image = "",
            IsLoaded = true,
            TextSize = 12,
            ClipsDescendants = false,
            Name = properties.ClassName,
            CanvasPosition = roblox.Vector2.zero,
            AnchorPoint = roblox.Vector2.zero,
            Position = roblox.UDim2.new(),
            Size = roblox.UDim2.new(),
            TextTruncate = roblox.Enum.TextTruncate.None,
            Font = roblox.Enum.Font.BuilderSansMedium,
        }
        return defaults[key]
    end
    metatable.__newindex = function(self, key, value)
        if key:sub(1, 1) == "_" then
            rawset(self, key, value)
            return
        end
        if key == "Parent" then
            local previous = self._properties.Parent
            if previous then
                local index = table.find(previous._children, self)
                if index then
                    table.remove(previous._children, index)
                end
            end
            if value then
                table.insert(value._children, self)
            end
        end
        self._properties[key] = value
    end
    local function instance(class, parent)
        local node = setmetatable(
            { _properties = { ClassName = class }, _children = {}, _signals = {}, _attributes = {} },
            metatable
        )
        if parent then
            node.Parent = parent
        end
        return node
    end
    local game = instance("DataModel")
    local services = { CoreGui = instance("CoreGui", game) }
    local player = { UserId = 1, DisplayName = "Player", Name = "player" }
    services.Players = { LocalPlayer = player }
    services.UserInputService = {
        KeyboardEnabled = not touch,
        TouchEnabled = touch,
        InputBegan = signal(),
        InputChanged = signal(),
        InputEnded = signal(),
        WindowFocusReleased = signal(),
        GetFocusedTextBox = function()
            return nil
        end,
        GetMouseLocation = function()
            return roblox.Vector2.zero
        end,
    }
    services.RunService = { RenderStepped = signal(), Heartbeat = signal() }
    services.HttpService = {
        JSONEncode = function(_, value)
            return serde.encode("json", value)
        end,
        JSONDecode = function(_, value)
            return serde.decode("json", value)
        end,
        GenerateGUID = function()
            return "example-guid"
        end,
    }
    services.GuiService = {
        GetGuiInset = function()
            return roblox.Vector2.new(0, 36), roblox.Vector2.zero
        end,
    }
    services.TextService = {
        GetTextSize = function(_, text, size)
            return roblox.Vector2.new(#text * size * 0.5, size)
        end,
    }
    services.TweenService = {
        Create = function(_, node, _, values)
            return {
                Play = function()
                    for key, value in pairs(values) do
                        node[key] = value
                    end
                end,
                Cancel = function() end,
                Completed = signal(),
            }
        end,
    }
    function game:GetService(name)
        services[name] = services[name] or {}
        return services[name]
    end
    local global = {}
    local files, folders = {}, {}
    services.IconFiles = files
    global.isfile = function(path)
        return files[path] ~= nil
    end
    global.readfile = function(path)
        return assert(files[path], "Missing file")
    end
    global.writefile = function(path, content)
        files[path] = content
    end
    global.isfolder = function(path)
        return folders[path] == true
    end
    global.makefolder = function(path)
        folders[path] = true
    end
    global.getcustomasset = function(path)
        return "rbxasset://" .. path
    end
    local environment = {
        game = game,
        workspace = { CurrentCamera = { ViewportSize = roblox.Vector2.new(width, height) } },
        getgenv = function()
            return global
        end,
        gethui = function()
            return services.CoreGui
        end,
        _G = global,
        Instance = { new = instance },
        TweenInfo = {
            new = function(...)
                return { ... }
            end,
        },
        task = {
            spawn = function() end,
            defer = function() end,
            delay = function() end,
            wait = function()
                return 0
            end,
        },
        warn = print,
    }
    for key, value in pairs(roblox) do
        if key ~= "Instance" then
            environment[key] = value
        end
    end
    for key, value in pairs(global) do
        environment[key] = value
    end
    function services.resizeViewport(viewportWidth, viewportHeight)
        width, height = viewportWidth, viewportHeight
        environment.workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(width, height)
    end
    return environment, services
end
