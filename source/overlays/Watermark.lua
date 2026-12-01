-- Propósito: Construye el indicador y sus elementos genéricos.
return function(context)
    local installExecutorItem = require("overlays.ExecutorItem")(context)
    local Players = context.Players
    local RunService = context.RunService
    local INTRO_ICON = context.INTRO_ICON
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local resolveIcon = context.resolveIcon
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Pad = context.Pad
    local Text = context.Text
    local loadIcon = context.loadIcon
    local connect = context.connect
    local panelParent = context.panelParent

    local function watermarkGui()
        local g = NextUI.WatermarkGui
        if g and g.Parent then
            return g
        end
        g = New("ScreenGui", {
            Name = "NextUIWatermark",
            ResetOnSpawn = false,
            DisplayOrder = 2147483640,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            IgnoreGuiInset = true,
        })
        pcall(function()
            g.OnTopOfCoreBlur = true
        end)
        if syn and syn.protect_gui then
            pcall(syn.protect_gui, g)
        end
        g.Parent = panelParent()
        NextUI.WatermarkGui = g
        return g
    end

    local function placeWatermark(frame, corner, margin)
        corner = tostring(corner or "TopRight")
        local right = corner:find("Right") ~= nil
        local bottom = corner:find("Bottom") ~= nil
        frame.AnchorPoint = Vector2.new(right and 1 or 0, bottom and 1 or 0)
        frame.Position =
            UDim2.new(right and 1 or 0, right and -margin or margin, bottom and 1 or 0, bottom and -margin or margin)
    end

    function NextUI:CreateWatermark(o)
        if type(o) ~= "table" then
            o = { Title = o }
        end
        if self.Watermark and not self.Watermark._dead then
            self.Watermark:Destroy()
        end

        local wm = { Visible = o.Visible ~= false }
        local margin = o.Margin or 16
        local interval = o.Interval or 0.5
        local items = {}
        local order = 10

        local root = New("Frame", {
            Name = "Watermark",
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 34),
            BackgroundColor3 = "$Window",
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            Visible = wm.Visible,
            Parent = watermarkGui(),
        }, {
            Corner(8),
            Stroke("Border", 0.1),
            Pad(10, 0, 12, 0),
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),
                SortOrder = Enum.SortOrder.LayoutOrder,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            }),
        })
        placeWatermark(root, o.Position, margin)
        wm.Gui = root

        local icon = New("ImageLabel", {
            Size = UDim2.fromOffset(20, 20),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            LayoutOrder = 0,
            Parent = root,
        })
        local function setIcon(src)
            task.spawn(function()
                if src == false then
                    icon.Visible = false
                    return
                end
                src = src or INTRO_ICON
                local ok
                if
                    type(src) == "number" or (type(src) == "string" and (src:match("^https?://") or src:match("^%d+$")))
                then
                    ok = loadIcon(icon, src)
                else
                    local img = resolveIcon(src)
                    icon.Image = img or ""
                    ok = img ~= nil
                end
                icon.Visible = ok and true or false
            end)
        end
        setIcon(o.Icon)

        local titleLabel = Text(root, TC(o.Title or "NextUI"), {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.new(0, 0, 1, 0),
            Font = T.FontBold,
            TextSize = 13,
            LayoutOrder = 1,
            Visible = o.Title ~= false,
        })

        function wm:Add(name, value)
            order = order + 1
            local it = {}
            local getter
            local holder = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0),
                BackgroundTransparency = 1,
                LayoutOrder = order,
                Parent = root,
            }, {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                }),
            })
            New("Frame", {
                Size = UDim2.fromOffset(1, 14),
                BackgroundColor3 = "$Sub",
                BackgroundTransparency = 0.65,
                BorderSizePixel = 0,
                LayoutOrder = 1,
                Parent = holder,
            })
            local nameLabel = Text(holder, TC(name), {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0),
                TextColor3 = "$Sub",
                TextSize = 12,
                LayoutOrder = 2,
                Visible = name ~= nil and name ~= "",
            })
            local valueLabel = Text(holder, "", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0),
                Font = T.FontBold,
                TextSize = 12,
                LayoutOrder = 3,
            })
            local function show(v)
                valueLabel.Text = tostring(v == nil and "" or v)
            end
            function it._refresh()
                if not getter then
                    return
                end
                local ok, v = pcall(getter)
                if ok then
                    show(v)
                end
            end
            function it:Set(v)
                if type(v) == "function" then
                    getter = v
                    it._refresh()
                else
                    getter = nil
                    show(v)
                end
            end
            function it:SetName(n)
                nameLabel.Text = tostring(n or "")
                nameLabel.Visible = n ~= nil and n ~= ""
            end
            function it:SetVisible(v)
                holder.Visible = v and true or false
            end
            function it:Remove()
                for i, x in ipairs(items) do
                    if x == it then
                        table.remove(items, i)
                        break
                    end
                end
                holder:Destroy()
            end
            it:Set(value)
            table.insert(items, it)
            return it
        end

        local fps, acc, frames = 60, 0, 0
        local fpsConn = connect(RunService.RenderStepped, function(dt)
            acc = acc + dt
            frames = frames + 1
            if acc >= 0.5 then
                fps = math.floor(frames / acc + 0.5)
                acc, frames = 0, 0
            end
        end)

        local function ping()
            local ok, v = pcall(function()
                return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            if ok and v then
                return math.floor(v + 0.5) .. " ms"
            end
            return "n/a"
        end

        function wm:AddFPS()
            return self:Add("FPS", function()
                return fps
            end)
        end
        function wm:AddPing()
            return self:Add("Ping", ping)
        end
        function wm:AddTime()
            return self:Add(nil, function()
                return os.date("%H:%M:%S")
            end)
        end
        function wm:AddPlayer()
            return self:Add(nil, function()
                return Players.LocalPlayer and Players.LocalPlayer.DisplayName or ""
            end)
        end
        function wm:AddFlag(name, flag)
            return self:Add(name, function()
                local v = NextUI.Flags[flag]
                if type(v) == "boolean" then
                    return v and "On" or "Off"
                end
                return v
            end)
        end

        function wm:SetTitle(t)
            titleLabel.Text = TC(t or "")
            titleLabel.Visible = t ~= nil and t ~= false and t ~= ""
        end
        function wm:SetIcon(src)
            setIcon(src)
        end
        function wm:SetPosition(corner)
            placeWatermark(root, corner, margin)
        end
        function wm:SetVisible(v)
            wm.Visible = v and true or false
            root.Visible = wm.Visible
        end
        function wm:Toggle()
            wm:SetVisible(not wm.Visible)
        end
        function wm:Destroy()
            if wm._dead then
                return
            end
            wm._dead = true
            for _, item in ipairs(table.clone(items)) do
                item:Remove()
            end
            pcall(function()
                fpsConn:Disconnect()
            end)
            root:Destroy()
            if NextUI.Watermark == wm then
                NextUI.Watermark = nil
            end
        end

        installExecutorItem(wm)
        local builtin =
            { FPS = wm.AddFPS, Ping = wm.AddPing, Executor = wm.AddExecutor, Time = wm.AddTime, Player = wm.AddPlayer }
        for _, e in ipairs(o.Items or { "FPS", "Ping" }) do
            if type(e) == "string" and builtin[e] then
                builtin[e](wm)
            elseif type(e) == "table" then
                wm:Add(e.Name or e.Title, e.Value)
            end
        end

        task.spawn(function()
            while not wm._dead do
                for _, it in ipairs(items) do
                    it._refresh()
                end
                task.wait(interval)
            end
        end)

        self.Watermark = wm
        return wm
    end

    context.watermarkGui = watermarkGui
    context.placeWatermark = placeWatermark
end
