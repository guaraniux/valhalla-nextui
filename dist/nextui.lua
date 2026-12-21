-- Generado por tools/build.py. No editar este archivo.

local __modules = {}

__modules["appearance.Blur"] = function(require)
-- Propósito: Controla el efecto vidrio y el desenfoque.
return function(context)
    local TS = context.TS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local T = context.T

    local GLASS_KEYS = { Window = true, Side = true, Panel = true, Card = true, Element = true }
    local Lighting = game:GetService("Lighting")
    local GuiService = game:GetService("GuiService")

    local GLASS = { Window = 0.32, Side = 0.5, Panel = 0.55, Card = 0.58, Element = 0.62, Popup = 0.1 }
    NextUI._glassEnabled = false

    local function glassAlpha(key, base)
        base = base or 0
        local g = T.Glass
        if key == "Hide" then
            return g and 1 or base
        end
        if not g or not g[key] then
            return base
        end
        return base + (1 - base) * g[key]
    end
    NextUI.GlassAlpha = glassAlpha

    local BLUR_DIST = 0.001
    local CORNER_STEPS = 8
    local BASE_RADIUS = 12

    local blurDOF, blurConn
    local blurSlots = {}

    local function newSlot()
        local part = Instance.new("Part")
        part.Name = "NextUI_Glass"
        part.Color = Color3.new(0, 0, 0)
        part.Material = Enum.Material.Glass
        part.Size = Vector3.new(1, 1, 0)
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Locked = true
        part.CastShadow = false
        part.Transparency = 0.98
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Brick
        mesh.Offset = Vector3.new(0, 0, -0.000001)
        mesh.Parent = part
        return { part = part, mesh = mesh }
    end

    local function getSlot(i)
        local s = blurSlots[i]
        if not s then
            s = newSlot()
            blurSlots[i] = s
        end
        return s
    end

    local function placeSlot(cam, i, x0, y0, x1, y1)
        local s = getSlot(i)
        if x1 - x0 < 1 or y1 - y0 < 1 then
            if s.part.Parent then
                s.part.Parent = nil
            end
            return
        end
        local function at(x, y)
            local r = cam:ViewportPointToRay(x, y)
            return r.Origin + r.Direction * BLUR_DIST
        end
        local tl, tr, br = at(x0, y0), at(x1, y0), at(x1, y1)
        s.part.CFrame = CFrame.fromMatrix((tl + br) / 2, cam.CFrame.RightVector, cam.CFrame.UpVector)
        s.mesh.Scale = Vector3.new((tr - tl).Magnitude, (tr - br).Magnitude, 0)
        if s.part.Parent ~= cam then
            s.part.Parent = cam
        end
    end

    local function hideFrom(i)
        for n = i, #blurSlots do
            local s = blurSlots[n]
            if s and s.part.Parent then
                s.part.Parent = nil
            end
        end
    end

    local function stopBlur()
        if blurConn then
            blurConn:Disconnect()
            blurConn = nil
        end
        local fx = blurDOF
        blurDOF = nil
        for _, s in ipairs(blurSlots) do
            pcall(function()
                s.part:Destroy()
            end)
        end
        blurSlots = {}
        if fx then
            local prop = fx:IsA("BlurEffect") and "Size" or "NearIntensity"
            pcall(function()
                TS:Create(fx, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { [prop] = 0 }):Play()
            end)
            task.delay(0.25, function()
                pcall(function()
                    fx:Destroy()
                end)
            end)
        end
    end

    local blurSig = { 0, 0, 0, 0, 0, 0, 0, 0 }
    local blurLastCF
    local blurParts, blurOffs, blurCFs, blurN = {}, {}, {}, 0

    local function blurStep()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end

        local main, mscale
        for _, w in ipairs(NextUI.Windows) do
            if w.Visible and w._main and w._main.Parent and w._main.Visible then
                main, mscale = w._main, w._scale
                break
            end
        end
        if not main then
            if blurSig[1] ~= -1 then
                blurSig[1] = -1
                blurN = 0
                hideFrom(1)
            end
            return
        end

        local gs = NextUI.Gui and NextUI.Gui.AbsoluteSize
        local pos, size = main.AbsolutePosition, main.AbsoluteSize
        if gs and gs.X > 0 and gs.Y > 0 then
            local mp, ms = main.Position, main.Size
            local sc = mscale and mscale.Scale or 1
            pos = Vector2.new(mp.X.Scale * gs.X + mp.X.Offset, mp.Y.Scale * gs.Y + mp.Y.Offset)
            size = Vector2.new((ms.X.Scale * gs.X + ms.X.Offset) * sc, (ms.Y.Scale * gs.Y + ms.Y.Offset) * sc)
            local vs = cam.ViewportSize
            pos = Vector2.new(pos.X * vs.X / gs.X, pos.Y * vs.Y / gs.Y)
            size = Vector2.new(size.X * vs.X / gs.X, size.Y * vs.Y / gs.Y)
        end
        pos = pos + (NextUI.GlassBlurOffset or Vector2.zero)

        local ins = NextUI.GlassBlurInset or 6
        local x0, y0 = pos.X + ins, pos.Y + ins
        local x1, y1 = pos.X + size.X - ins, pos.Y + size.Y - ins
        local bw, bh = x1 - x0, y1 - y0
        if bw <= 1 or bh <= 1 then
            if blurSig[1] ~= -1 then
                blurSig[1] = -1
                blurN = 0
                hideFrom(1)
            end
            return
        end

        local kk = size.X / math.max(main.Size.X.Offset, 1)
        local radius = ((NextUI.GlassBlurRadius or BASE_RADIUS) * kk) + ins * 0.5
        radius = math.clamp(radius, 0, math.min(bw, bh) / 2)

        local vp, fov, camCF = cam.ViewportSize, cam.FieldOfView, cam.CFrame
        local first = blurSlots[1]
        local sg = blurSig
        local changed = not (first and first.built)
            or sg[1] ~= x0
            or sg[2] ~= y0
            or sg[3] ~= x1
            or sg[4] ~= y1
            or sg[5] ~= radius
            or sg[6] ~= vp.X
            or sg[7] ~= vp.Y
            or sg[8] ~= fov

        if changed then
            sg[1], sg[2], sg[3], sg[4], sg[5], sg[6], sg[7], sg[8] = x0, y0, x1, y1, radius, vp.X, vp.Y, fov
            local rects, n = {}, 0
            local function add(a, b, c, d)
                n = n + 1
                rects[n] = { a, b, c, d }
            end
            if radius < 2 then
                add(x0, y0, x1, y1)
            else
                add(x0, y0 + radius, x1, y1 - radius)
                local band = radius / CORNER_STEPS
                for st = 1, CORNER_STEPS do
                    local top = (st - 1) * band
                    local mid = top + band / 2
                    local dy = radius - mid
                    local cut = radius - math.sqrt(math.max(radius * radius - dy * dy, 0))
                    add(x0 + cut, y0 + top, x1 - cut, y0 + top + band + 1)
                    add(x0 + cut, y1 - top - band - 1, x1 - cut, y1 - top)
                end
            end
            local function at(x, y)
                local ray = cam:ViewportPointToRay(x, y)
                return camCF:PointToObjectSpace(ray.Origin + ray.Direction * BLUR_DIST)
            end
            blurN = 0
            for i = 1, n do
                local r = rects[i]
                local s = getSlot(i)
                s.built = true
                if r[3] - r[1] < 1 or r[4] - r[2] < 1 then
                    s.active = false
                    if s.part.Parent then
                        s.part.Parent = nil
                    end
                else
                    local tl, tr, br = at(r[1], r[2]), at(r[3], r[2]), at(r[3], r[4])
                    s.off = CFrame.fromMatrix((tl + br) / 2, Vector3.xAxis, Vector3.yAxis)
                    s.mesh.Scale = Vector3.new((tr - tl).Magnitude, (tr - br).Magnitude, 0)
                    s.active = true
                    if s.part.Parent ~= cam then
                        s.part.Parent = cam
                    end
                    blurN = blurN + 1
                    blurParts[blurN] = s.part
                    blurOffs[blurN] = s.off
                end
            end
            for i = #blurParts, blurN + 1, -1 do
                blurParts[i] = nil
                blurOffs[i] = nil
                blurCFs[i] = nil
            end
            hideFrom(n + 1)
        elseif camCF == blurLastCF then
            return
        end

        blurLastCF = camCF
        for i = 1, blurN do
            blurCFs[i] = camCF * blurOffs[i]
        end
        local ok = pcall(workspace.BulkMoveTo, workspace, blurParts, blurCFs, Enum.BulkMoveMode.FireCFrameChanged)
        if not ok then
            for i = 1, blurN do
                blurParts[i].CFrame = blurCFs[i]
            end
        end
    end

    local function startBlur()
        if blurDOF or blurConn then
            return
        end
        if NextUI.BlurMode == "Screen" then
            local fx = Instance.new("BlurEffect")
            fx.Name = "NextUI_Blur"
            fx.Size = 0
            pcall(function()
                fx.Parent = Lighting
            end)
            blurDOF = fx
            TS:Create(fx, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = NextUI.BlurSize or 16 }):Play()
            return
        end
        local dof = Instance.new("DepthOfFieldEffect")
        dof.Name = "NextUI_Blur"
        dof.FarIntensity = 0
        dof.InFocusRadius = 0.1
        dof.FocusDistance = 0.05
        dof.NearIntensity = 0
        pcall(function()
            dof.Parent = Lighting
        end)
        blurDOF = dof
        TS:Create(dof, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { NearIntensity = 1 }):Play()
        blurConn = RunService.RenderStepped:Connect(blurStep)
    end

    local function updateBlur()
        local want = false
        if NextUI._glassEnabled and NextUI.GlassBlur ~= false then
            for _, w in ipairs(NextUI.Windows) do
                if w.Visible and w._main and w._main.Parent then
                    want = true
                    break
                end
            end
        end
        if want then
            startBlur()
        else
            stopBlur()
        end
    end
    NextUI.UpdateBlur = updateBlur

    function NextUI:SetBlurSize(v)
        self.BlurSize = math.clamp(tonumber(v) or 16, 0, 56)
        if blurDOF and blurDOF:IsA("BlurEffect") then
            blurDOF.Size = self.BlurSize
        end
    end

    function NextUI:SetGlassBlur(v)
        self.GlassBlur = v and true or false
        updateBlur()
        self:_Emit("AppearanceChanged", self:GetAppearance())
    end

    context.GLASS_KEYS = GLASS_KEYS
    context.GLASS = GLASS
    context.glassAlpha = glassAlpha
    context.updateBlur = updateBlur
    context.GuiService = GuiService
end
end

__modules["appearance.Palette"] = function(require)
-- Propósito: Define las paletas, orden y tipografía inicial de los temas.
return function(context)
    local function C(r, g, b)
        return Color3.fromRGB(r, g, b)
    end

    local Themes = {
        Crimson = {
            Window = C(19, 19, 19),
            Side = C(14, 14, 14),
            Panel = C(17, 17, 17),
            Card = C(13, 13, 13),
            Element = C(27, 27, 27),
            Hover = C(38, 38, 38),
            Border = C(7, 7, 7),
            Accent = C(255, 24, 24),
            Text = C(240, 240, 240),
            Sub = C(112, 112, 112),
            Off = C(34, 34, 34),
        },
        Dark = {
            Window = C(24, 24, 26),
            Side = C(19, 19, 21),
            Panel = C(28, 28, 31),
            Card = C(33, 33, 37),
            Element = C(42, 42, 47),
            Hover = C(54, 54, 60),
            Border = C(10, 10, 12),
            Accent = C(96, 205, 255),
            Text = C(240, 240, 244),
            Sub = C(140, 142, 152),
            Off = C(70, 70, 80),
        },
        Darker = {
            Window = C(12, 12, 14),
            Side = C(8, 8, 10),
            Panel = C(15, 15, 18),
            Card = C(20, 20, 24),
            Element = C(28, 28, 33),
            Hover = C(38, 38, 44),
            Border = C(3, 3, 5),
            Accent = C(96, 205, 255),
            Text = C(240, 240, 244),
            Sub = C(130, 132, 144),
            Off = C(48, 48, 58),
        },
        Light = {
            Window = C(243, 243, 246),
            Side = C(234, 234, 239),
            Panel = C(247, 247, 250),
            Card = C(255, 255, 255),
            Element = C(240, 240, 244),
            Hover = C(228, 228, 234),
            Border = C(214, 214, 222),
            Accent = C(0, 120, 212),
            Text = C(24, 24, 28),
            Sub = C(100, 102, 112),
            Off = C(205, 205, 214),
        },
        Aqua = {
            Window = C(14, 24, 26),
            Side = C(11, 19, 21),
            Panel = C(16, 28, 31),
            Card = C(20, 35, 39),
            Element = C(26, 46, 50),
            Hover = C(34, 60, 65),
            Border = C(5, 11, 13),
            Accent = C(60, 220, 200),
            Text = C(232, 250, 248),
            Sub = C(120, 160, 158),
            Off = C(44, 74, 78),
        },
        Amethyst = {
            Window = C(22, 18, 30),
            Side = C(17, 14, 24),
            Panel = C(25, 20, 36),
            Card = C(30, 25, 43),
            Element = C(40, 33, 57),
            Hover = C(52, 44, 73),
            Border = C(8, 6, 14),
            Accent = C(176, 120, 255),
            Text = C(242, 238, 252),
            Sub = C(150, 140, 176),
            Off = C(62, 52, 88),
        },
        Rose = {
            Window = C(28, 18, 22),
            Side = C(22, 14, 18),
            Panel = C(32, 21, 26),
            Card = C(38, 25, 31),
            Element = C(50, 33, 41),
            Hover = C(64, 44, 54),
            Border = C(11, 6, 9),
            Accent = C(255, 120, 170),
            Text = C(252, 238, 244),
            Sub = C(176, 140, 154),
            Off = C(82, 58, 70),
        },
        Onyx = {
            Window = C(10, 10, 10),
            Side = C(5, 5, 5),
            Panel = C(8, 8, 8),
            Card = C(14, 14, 14),
            Element = C(22, 22, 22),
            Hover = C(34, 34, 34),
            Border = C(0, 0, 0),
            Accent = C(255, 255, 255),
            Text = C(245, 245, 245),
            Sub = C(140, 140, 140),
            Off = C(42, 42, 42),
            OnAccent = C(10, 10, 10),
        },
        Emerald = {
            Window = C(14, 24, 19),
            Side = C(10, 18, 14),
            Panel = C(17, 29, 23),
            Card = C(21, 36, 28),
            Element = C(28, 47, 37),
            Hover = C(37, 62, 49),
            Border = C(5, 11, 8),
            Accent = C(52, 211, 153),
            Text = C(232, 250, 242),
            Sub = C(122, 163, 145),
            Off = C(40, 66, 54),
        },
        Toxic = {
            Window = C(12, 18, 10),
            Side = C(8, 13, 7),
            Panel = C(14, 21, 12),
            Card = C(18, 27, 15),
            Element = C(25, 38, 21),
            Hover = C(34, 52, 29),
            Border = C(3, 6, 2),
            Accent = C(166, 255, 0),
            Text = C(236, 250, 225),
            Sub = C(130, 160, 110),
            Off = C(38, 58, 32),
            OnAccent = C(10, 18, 0),
        },
        Noir = {
            Window = C(10, 8, 9),
            Side = C(5, 4, 5),
            Panel = C(8, 6, 7),
            Card = C(14, 10, 12),
            Element = C(23, 17, 20),
            Hover = C(36, 26, 31),
            Border = C(0, 0, 0),
            Accent = C(255, 92, 150),
            Text = C(250, 240, 245),
            Sub = C(150, 125, 136),
            Off = C(44, 32, 38),
        },
        Lagoon = {
            Window = C(8, 20, 30),
            Side = C(5, 15, 23),
            Panel = C(10, 25, 37),
            Card = C(13, 31, 45),
            Element = C(19, 43, 61),
            Hover = C(27, 58, 80),
            Border = C(2, 8, 13),
            Accent = C(34, 230, 222),
            Text = C(225, 248, 252),
            Sub = C(110, 160, 175),
            Off = C(30, 60, 78),
            OnAccent = C(4, 24, 30),
        },
    }

    for _, th in pairs(Themes) do
        local card, text = th.Card, th.Text
        local lum = 0.299 * card.R + 0.587 * card.G + 0.114 * card.B
        th.Border = card:Lerp(text, lum > 0.5 and 0.3 or 0.38)
    end

    local ThemeOrder = {
        "Rose",
        "Crimson",
        "Onyx",
        "Dark",
        "Darker",
        "Light",
        "Aqua",
        "Lagoon",
        "Amethyst",
        "Emerald",
        "Toxic",
        "Noir",
    }

    local T = {
        Font = Enum.Font.BuilderSansMedium,
        FontBold = Enum.Font.BuilderSansBold,
        FontBlack = Enum.Font.BuilderSansExtraBold,
    }
    for k, v in pairs(Themes.Rose) do
        T[k] = v
    end
    T.OnAccent = Color3.new(1, 1, 1)

    context.Themes = Themes
    context.C = C
    context.ThemeOrder = ThemeOrder
    context.T = T
end
end

__modules["appearance.Preferences"] = function(require)
-- Propósito: Expone los valores de apariencia para perfiles y observadores.
return function(context)
    local nextUI = context.NextUI

    function nextUI:GetAppearance()
        return { theme = self.ThemeName, glass = self:GetGlass(), glassBlur = self.GlassBlur ~= false }
    end

    function nextUI:BindAppearanceFlags(flags)
        flags = flags or {}
        local themeFlag = flags.theme or "nextui.theme"
        local glassFlag = flags.glass or "nextui.glass"
        local blurFlag = flags.glassBlur or "nextui.glassBlur"
        self:RegisterValue(themeFlag, function()
            return self.ThemeName
        end, function(value)
            return self:SetTheme(value, true)
        end)
        self:RegisterValue(glassFlag, function()
            return self:GetGlass()
        end, function(value)
            assert(type(value) == "boolean", "Glass must be boolean")
            self:SetGlass(value)
        end)
        self:RegisterValue(blurFlag, function()
            return self.GlassBlur ~= false
        end, function(value)
            assert(type(value) == "boolean", "Glass blur must be boolean")
            self:SetGlassBlur(value)
        end)
        if self._appearanceDisconnect then
            self._appearanceDisconnect()
        end
        self._appearanceDisconnect = self:On("AppearanceChanged", function(appearance)
            self:SetFlag(themeFlag, appearance.theme)
            self:SetFlag(glassFlag, appearance.glass)
            self:SetFlag(blurFlag, appearance.glassBlur)
        end)
    end
end
end

__modules["appearance.Theme"] = function(require)
-- Propósito: Aplica temas y conserva los colores originales.
return function(context)
    local TS = context.TS
    local RunService = context.RunService
    local Themes = context.Themes
    local NextUI = context.NextUI
    local T = context.T
    local GLASS = context.GLASS
    local glassAlpha = context.glassAlpha
    local updateBlur = context.updateBlur
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon

    local THEME_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    local function isShown(inst, cache)
        local c = cache[inst]
        if c ~= nil then
            return c
        end
        local r
        if inst == game then
            r = true
        elseif not inst.Parent then
            r = false
        elseif inst:IsA("ScreenGui") then
            r = inst.Enabled
        elseif inst:IsA("GuiObject") and not inst.Visible then
            r = false
        else
            r = isShown(inst.Parent, cache)
        end
        cache[inst] = r
        return r
    end

    function NextUI:_ApplyGlass()
        T.Glass = NextUI._glassEnabled and GLASS or nil

        local gl, gw = self._glass, 0
        for i = 1, #gl do
            local g = gl[i]
            if self:_IsAlive(g[1]) then
                gw = gw + 1
                gl[gw] = g
                local to = glassAlpha(g[3], g[2])
                if g[1].BackgroundTransparency ~= to then
                    TS:Create(g[1], THEME_TWEEN, { BackgroundTransparency = to }):Play()
                end
            end
        end
        for i = #gl, gw + 1, -1 do
            gl[i] = nil
        end

        local ly, lw = self._glassLayers, 0
        for i = 1, #ly do
            local l = ly[i]
            if self:_IsAlive(l[1]) then
                lw = lw + 1
                ly[lw] = l
                l[1].Visible = NextUI._glassEnabled
                if NextUI._glassEnabled then
                    TS:Create(l[1], THEME_TWEEN, { GroupTransparency = GLASS[l[2]] }):Play()
                end
            end
        end
        for i = #ly, lw + 1, -1 do
            ly[i] = nil
        end

        updateBlur()
        local gt = self.Options.glass
        if gt and gt.Set and gt.Get and gt:Get() ~= NextUI._glassEnabled then
            pcall(gt.Set, gt, NextUI._glassEnabled, true)
        end
        if self._glassPaint then
            pcall(self._glassPaint)
        end
    end

    function NextUI:SetGlass(v)
        NextUI._glassEnabled = v and true or false
        self:_ApplyGlass()
        self:_Emit("AppearanceChanged", self:GetAppearance())
        return NextUI._glassEnabled
    end

    function NextUI:GetGlass()
        return NextUI._glassEnabled
    end

    local THEME_SWEEP = 0.9
    local THEME_SNAP = 0.14
    local THEME_STEPS = 120
    local WHITE = Color3.new(1, 1, 1)

    local function guiAnchor(inst)
        local g = inst
        while g and not g:IsA("GuiBase2d") do
            g = g.Parent
        end
        return g
    end

    local function sweepTime(f)
        f = math.clamp(f, 0, 1)
        return THEME_SWEEP * math.acos(1 - 2 * f) / math.pi
    end

    local function wipeable(inst, prop, wd)
        if wd < 16 or inst:FindFirstChildOfClass("UIGradient") then
            return false
        end
        if prop == "BackgroundColor3" then
            if not inst:IsA("GuiObject") or inst.BackgroundTransparency >= 0.99 then
                return false
            end
            if
                inst:IsA("ImageLabel")
                or inst:IsA("ImageButton")
                or inst:IsA("ViewportFrame")
                or inst:IsA("CanvasGroup")
                or inst:IsA("ScrollingFrame")
                or inst:IsA("TextBox")
            then
                return false
            end
            if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Text ~= "" then
                return false
            end
            return true
        end
        return prop == "Color" and inst:IsA("UIStroke")
    end

    function NextUI:_CancelWipes()
        local wipes = self._wipes
        for grad, w in pairs(wipes) do
            wipes[grad] = nil
            if grad.Parent then
                grad:Destroy()
                if w[1].Parent then
                    w[1][w[2]] = w[3]
                end
            end
        end
    end

    function NextUI:_RunSweep(gen, list, minX, span)
        if #list == 0 then
            return
        end
        local t0 = os.clock()
        local conn
        conn = RunService.Heartbeat:Connect(function()
            if NextUI._themeGen ~= gen then
                conn:Disconnect()
                return
            end
            local t = os.clock() - t0
            local f = t >= THEME_SWEEP and 1 or (1 - math.cos(math.pi * t / THEME_SWEEP)) / 2
            local bx = minX + span * f
            local pending = 0
            for i = 1, #list do
                local w = list[i]
                if not w.done then
                    local inst = w.inst
                    if not inst.Parent then
                        w.done = true
                    elseif bx >= w.x or f >= 1 then
                        if not w.grad then
                            local from = inst[w.prop]
                            local grad = Instance.new("UIGradient")
                            grad.Color = ColorSequence.new({
                                ColorSequenceKeypoint.new(0, w.to),
                                ColorSequenceKeypoint.new(0.499, w.to),
                                ColorSequenceKeypoint.new(0.501, from),
                                ColorSequenceKeypoint.new(1, from),
                            })
                            grad.Offset = Vector2.new(-0.5, 0)
                            inst[w.prop] = WHITE
                            grad.Parent = inst
                            w.grad = grad
                            NextUI._wipes[grad] = { inst, w.prop, from }
                        end
                        local o = math.clamp((bx - w.x) / w.wd, 0, 1)
                        if o >= 1 or f >= 1 then
                            NextUI._wipes[w.grad] = nil
                            w.grad:Destroy()
                            inst[w.prop] = w.to
                            w.done = true
                        else
                            w.grad.Offset = Vector2.new(o - 0.5, 0)
                            pending = pending + 1
                        end
                    else
                        pending = pending + 1
                    end
                end
            end
            if pending == 0 then
                conn:Disconnect()
            end
        end)
    end

    local function spawnBand(win)
        local main = win._main
        if win._band then
            win._band:Destroy()
            win._band = nil
        end
        local group = New("CanvasGroup", {
            Name = "ThemeBand",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            GroupTransparency = 1,
            ZIndex = 500,
            Parent = main,
        }, { New("UICorner", { CornerRadius = UDim.new(0, 12) }) })
        local glow = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0, 0),
            Size = UDim2.new(0, 200, 1, 0),
            BackgroundColor3 = T.Accent,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Parent = group,
        }, {
            New("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.3, 0.94),
                    NumberSequenceKeypoint.new(0.5, 0.78),
                    NumberSequenceKeypoint.new(0.7, 0.97),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }),
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0, 2, 1, 0),
            BackgroundColor3 = T.Accent,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Parent = glow,
        }, {
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0.15),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }),
        })
        win._band = group
        TS
            :Create(
                group,
                TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
                { GroupTransparency = 0 }
            )
            :Play()
        TS:Create(
            glow,
            TweenInfo.new(THEME_SWEEP, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            { Position = UDim2.fromScale(1, 0) }
        ):Play()
        task.delay(math.max(0, THEME_SWEEP - 0.1), function()
            if group.Parent then
                TS:Create(
                    group,
                    TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                    { GroupTransparency = 1 }
                ):Play()
            end
        end)
        task.delay(THEME_SWEEP + 0.45, function()
            if win._band == group then
                win._band = nil
            end
            if group.Parent then
                group:Destroy()
            end
        end)
    end

    function NextUI:_AddPaint(fn, inst)
        table.insert(self._paints, { fn, inst })
    end

    function NextUI:SetTheme(name, instant)
        local th = type(name) == "string" and Themes[name]
        if not th then
            return false
        end
        self.ThemeName = name
        for k, v in pairs(th) do
            T[k] = v
        end
        T.OnAccent = th.OnAccent or Color3.new(1, 1, 1)
        self:_ApplyGlass()

        self._themeGen = (self._themeGen or 0) + 1
        local gen = self._themeGen
        self._wipes = self._wipes or {}
        self:_CancelWipes()
        local animate = not instant and self.ThemeSweep ~= false

        local minX, maxX, fixed = math.huge, -math.huge, false
        if animate then
            for _, win in ipairs(self.Windows) do
                local m = win._main
                if win.Visible and m and m.Parent and m.Visible then
                    minX, maxX, fixed = m.AbsolutePosition.X, m.AbsolutePosition.X + m.AbsoluteSize.X, true
                    break
                end
            end
        end

        local binds, cache, w = self._binds, {}, 0
        local jobs, paintJobs = {}, {}

        local function place(inst)
            local g = guiAnchor(inst)
            if not g then
                return nil, 0
            end
            local x, wd = g.AbsolutePosition.X, g.AbsoluteSize.X
            if not fixed then
                if x < minX then
                    minX = x
                end
                if x + wd > maxX then
                    maxX = x + wd
                end
            end
            return x, wd
        end

        for i = 1, #binds do
            local b = binds[i]
            local inst = b[1]
            if self:_IsAlive(inst) then
                w = w + 1
                binds[w] = b
                local prop, to = b[2], T[b[3]]
                if inst[prop] ~= to then
                    if animate and isShown(inst, cache) then
                        local x, wd = place(inst)
                        jobs[#jobs + 1] = { inst, prop, to, x, wd }
                    elseif isShown(inst, cache) then
                        TS:Create(inst, THEME_TWEEN, { [prop] = to }):Play()
                    else
                        inst[prop] = to
                    end
                end
            end
        end
        for i = #binds, w + 1, -1 do
            binds[i] = nil
        end

        local paints, pw = self._paints, 0
        for i = 1, #paints do
            local p = paints[i]
            if not p[2] or self:_IsAlive(p[2]) then
                pw = pw + 1
                paints[pw] = p
                if animate and p[2] and isShown(p[2], cache) then
                    local x, wd = place(p[2])
                    paintJobs[#paintJobs + 1] = { p[1], (x or 0) + wd * 0.5 }
                else
                    pcall(p[1])
                end
            end
        end
        for i = #paints, pw + 1, -1 do
            paints[i] = nil
        end

        if animate and (#jobs > 0 or #paintJobs > 0) then
            local span = maxX - minX
            if span < 1 then
                span = 1
            end
            local buckets, order = {}, {}

            local function frac(x)
                if not x or x ~= x then
                    return 0
                end
                return math.clamp((x - minX) / span, 0, 1)
            end

            local function bucket(f)
                local step = math.floor(f * THEME_STEPS + 0.5)
                local bk = buckets[step]
                if not bk then
                    bk = { jobs = {}, paints = {} }
                    buckets[step] = bk
                    order[#order + 1] = step
                end
                return bk
            end

            local wipeList = {}
            for i = 1, #jobs do
                local j = jobs[i]
                local x, wd = j[4], j[5]
                local wiped = false
                if x and wipeable(j[1], j[2], wd) and sweepTime(frac(x + wd)) - sweepTime(frac(x)) >= 0.06 then
                    wiped = true
                    wipeList[#wipeList + 1] = { inst = j[1], prop = j[2], to = j[3], x = x, wd = wd }
                end
                if not wiped then
                    local bk = bucket(frac((x or minX) + wd * 0.5))
                    bk.jobs[#bk.jobs + 1] = j
                end
            end
            for i = 1, #paintJobs do
                local bk = bucket(frac(paintJobs[i][2]))
                bk.paints[#bk.paints + 1] = paintJobs[i][1]
            end

            local snap = TweenInfo.new(THEME_SNAP, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            for _, step in ipairs(order) do
                local bk = buckets[step]
                local function run()
                    if NextUI._themeGen ~= gen then
                        return
                    end
                    for _, j in ipairs(bk.jobs) do
                        if j[1].Parent then
                            TS:Create(j[1], snap, { [j[2]] = j[3] }):Play()
                        end
                    end
                    for _, fn in ipairs(bk.paints) do
                        pcall(fn)
                    end
                end
                if step <= 0 then
                    run()
                else
                    task.delay(sweepTime(step / THEME_STEPS), run)
                end
            end

            self:_RunSweep(gen, wipeList, minX, span)

            for _, win in ipairs(self.Windows) do
                if win.Visible and win._main and win._main.Parent and win._main.Visible then
                    pcall(spawnBand, win)
                end
            end
        end

        local dd = self.Options.theme
        if dd and dd.Set then
            pcall(dd.Set, dd, name, true)
        end
        self:_Emit("AppearanceChanged", self:GetAppearance())
        return true
    end

    do
        local KEYS = { "Window", "Side", "Panel", "Card", "Element", "Hover", "Accent", "Text", "Sub", "Off" }
        NextUI.CustomOrder = {}

        function NextUI:AddTheme(name, def)
            if type(name) ~= "string" or name == "" or type(def) ~= "table" then
                return false
            end
            local order = self.CustomOrder
            local known = table.find(order, name) ~= nil
            if Themes[name] and not known then
                warn('[NextUI] "' .. name .. '" is a built-in theme, pick another name.')
                return false
            end
            if not known and #order >= 7 then
                warn('[NextUI] You can add a maximum of 7 custom themes. "' .. name .. '" was skipped.')
                return false
            end
            local th = {}
            for _, k in ipairs(KEYS) do
                local v = def[k]
                th[k] = typeof(v) == "Color3" and v or Themes.Dark[k]
            end
            if typeof(def.OnAccent) == "Color3" then
                th.OnAccent = def.OnAccent
            end
            if typeof(def.Border) == "Color3" then
                th.Border = def.Border
            else
                local lum = 0.299 * th.Card.R + 0.587 * th.Card.G + 0.114 * th.Card.B
                th.Border = th.Card:Lerp(th.Text, lum > 0.5 and 0.3 or 0.38)
            end
            Themes[name] = th
            if not known then
                order[#order + 1] = name
            end
            if not table.find(self.ThemeOrder, name) then
                table.insert(self.ThemeOrder, name)
            end
            if self.ThemeName == name or self._wantTheme == name then
                self:SetTheme(name, true)
            end
            return true
        end

        function NextUI:AddThemes(map)
            if type(map) ~= "table" then
                return
            end
            local names = {}
            for n in pairs(map) do
                names[#names + 1] = tostring(n)
            end
            table.sort(names)
            for _, n in ipairs(names) do
                self:AddTheme(n, map[n])
            end
        end

        function NextUI:_CustomPanel(ov, closeFn, items)
            local order = self.CustomOrder
            if #order == 0 then
                return
            end
            local panel = New("Frame", {
                Name = "CustomPopup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -372, 0, 58),
                Size = UDim2.fromOffset(200, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = panel })
            Tween(sc, { Scale = 1 }, 0.14)
            local title = Text(
                panel,
                NextUI:Message("ui.customThemesTitle", "Custom themes"),
                { Size = UDim2.new(1, 0, 0, 24), Font = T.FontBold, TextSize = 12, TextColor3 = "$Sub", ZIndex = 32 }
            )
            Pad(8, 0, 0, 0).Parent = title
            for i, name in ipairs(order) do
                local th = Themes[name]
                if th then
                    local active = NextUI.ThemeName == name
                    local item = New("TextButton", {
                        Size = UDim2.new(1, 0, 0, 34),
                        BackgroundColor3 = "$Hover",
                        BackgroundTransparency = active and 0.35 or 1,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 32,
                        LayoutOrder = i,
                        Parent = panel,
                    }, { Corner(6) })
                    local chips = New("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new(0, 10, 0.5, 0),
                        Size = UDim2.fromOffset(36, 16),
                        BackgroundTransparency = 1,
                        ZIndex = 33,
                        Parent = item,
                    }, {
                        New("UIListLayout", {
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 2),
                            SortOrder = Enum.SortOrder.LayoutOrder,
                        }),
                    })
                    for _, c in ipairs({ th.Window, th.Hover, th.Accent }) do
                        New("Frame", {
                            Size = UDim2.fromOffset(10, 16),
                            BackgroundColor3 = c,
                            BorderSizePixel = 0,
                            ZIndex = 33,
                            Parent = chips,
                        }, { Corner(3), New("UIStroke", { Color = th.Border, Thickness = 1 }) })
                    end
                    Text(
                        item,
                        NextUI:Message("ui.themeNames." .. name, name),
                        { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -80, 1, 0), ZIndex = 33 }
                    )
                    local check = Icon(item, "check", 14, "Accent", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        ZIndex = 33,
                        ImageTransparency = active and 0 or 1,
                    })
                    if items then
                        items[name] = { btn = item, check = check }
                    end
                    item.MouseEnter:Connect(function()
                        if NextUI.ThemeName ~= name then
                            Tween(item, { BackgroundTransparency = 0.6 })
                        end
                    end)
                    item.MouseLeave:Connect(function()
                        if NextUI.ThemeName ~= name then
                            Tween(item, { BackgroundTransparency = 1 })
                        end
                    end)
                    item.MouseButton1Click:Connect(function()
                        NextUI:SetTheme(name)
                        if closeFn then
                            closeFn()
                        end
                    end)
                end
            end
        end
    end
end
end

__modules["assets.IconStore"] = function(require)
-- Propósito: Materializa bajo demanda los PNG Tabler incluidos y conserva sus URIs por carpeta.
return function(context, catalog)
    local resolved = {}
    local native = {
        writefile = writefile,
        readfile = readfile,
        isfile = isfile,
        makefolder = makefolder,
        isfolder = isfolder,
        getcustomasset = getcustomasset,
        getsynasset = getsynasset,
    }
    local function capability(name)
        return context.genv[name] or _G[name] or native[name]
    end
    local function get(name)
        local asset = catalog[name]
        if not asset then
            return nil, "unknown icon"
        end
        local folder = context.NextUI.IconsFolder or "NextUI/assets/icons"
        local path = folder .. "/" .. asset.fileName
        if resolved[path] then
            return resolved[path]
        end
        local write = capability("writefile")
        local resolve = capability("getcustomasset") or capability("getsynasset")
        if type(write) ~= "function" or type(resolve) ~= "function" then
            return nil, "file and custom asset APIs unavailable"
        end
        local ok, result = pcall(function()
            local make, exists = capability("makefolder"), capability("isfolder")
            local current = ""
            if type(make) == "function" then
                for segment in folder:gmatch("[^/\\]+") do
                    current = current == "" and segment or current .. "/" .. segment
                    if type(exists) ~= "function" or not exists(current) then
                        make(current)
                    end
                end
            end
            local read, isFile = capability("readfile"), capability("isfile")
            local content = type(read) == "function" and type(isFile) == "function" and isFile(path) and read(path)
                or nil
            if content ~= asset.data then
                assert(write(path, asset.data) ~= false, "icon write failed")
            end
            local uri = resolve(path)
            assert(type(uri) == "string" and uri ~= "", "icon asset resolution failed")
            return uri
        end)
        if not ok then
            return nil, tostring(result)
        end
        resolved[path] = result
        return result
    end
    return get
end
end

__modules["assets.ImageFallback"] = function(require)
-- Propósito: Alterna imagen y reserva según la carga vigente, sin superponerlas.
return function(context)
    return function(image, placeholder)
        local alive, generation, lastSource = true, 0, nil
        local state = "failed"
        local function refresh()
            if not alive then
                return
            end
            if image.Image ~= "" and image.IsLoaded then
                state = "ready"
            end
            image.Visible = state == "ready"
            placeholder.Visible = state == "failed" and placeholder.Image ~= ""
        end
        local connection = image:GetPropertyChangedSignal("IsLoaded"):Connect(refresh)
        local controller = {}
        function controller:Set(source)
            if not alive then
                return false
            end
            source = context.imageSrc(source)
            if source == lastSource then
                return true
            end
            lastSource = source
            generation = generation + 1
            local current = generation
            state = source == "" and "failed" or "loading"
            image.Image = source:match("^https?://") and "" or source
            refresh()
            if source == "" or state == "ready" then
                return true
            end
            task.spawn(function()
                if not alive or current ~= generation then
                    return
                end
                local staged = context.New("ImageLabel", { Image = "" })
                local ok, loaded = pcall(context.loadIcon, staged, source)
                if alive and current == generation then
                    if ok and loaded and staged.Image ~= "" then
                        image.Image = staged.Image
                        state = "ready"
                    else
                        state = "failed"
                    end
                    refresh()
                end
                staged:Destroy()
            end)
            return true
        end
        function controller:Destroy()
            if not alive then
                return
            end
            alive = false
            generation = generation + 1
            connection:Disconnect()
        end
        return controller
    end
end
end

__modules["assets.ImageLoader"] = function(require)
-- Propósito: Carga imágenes y resuelve alternativas de assets.
return function(context)
    local ContentProvider = context.ContentProvider
    local Cache = context.Cache
    local urlAsset = context.urlAsset
    local preloaded = context.preloaded
    local function assetId(source)
        if type(source) == "number" then
            return tostring(source)
        end
        if type(source) ~= "string" then
            return nil
        end
        local id = source:match("^(%d+)$") or source:match("^rbxassetid://(%d+)$")
        if id then
            return id
        end
        local host, path = source:lower():match("^https?://([^/]+)/(.+)$")
        if not path then
            return nil
        end
        local route = path:match("^([^?]*)")
        local query = path:gsub("#.*$", "") .. "&"
        if host == "assetdelivery.roblox.com" and (route == "v1/asset" or route == "v1/asset/") then
            return query:match("[?&]id=(%d+)&")
        end
        if host == "www.roblox.com" or host == "roblox.com" then
            if route == "asset" or route == "asset/" then
                return query:match("[?&]id=(%d+)&")
            end
            if route == "thumbs/asset.ashx" then
                return query:match("[?&]assetid=(%d+)&"), true
            end
        end
        return nil
    end
    local function imageSrc(v)
        local id, thumbnail = assetId(v)
        if id then
            return thumbnail and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420") or ("rbxassetid://" .. id)
        end
        if type(v) ~= "string" or v == "" then
            return ""
        end
        return v
    end

    local function loadIcon(icon, id)
        local num = assetId(id)
        local candidates = { imageSrc(id) }
        if num then
            local thumbnail = "rbxthumb://type=Asset&id=" .. num .. "&w=420&h=420"
            if thumbnail ~= candidates[1] then
                table.insert(candidates, thumbnail)
            end
        end

        local function try(img)
            if img == "" then
                return false
            end
            icon.Image = img
            if preloaded[img] then
                return true
            end
            local status, done = nil, false
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({ icon }, function(_, st)
                        status = st
                    end)
                end)
                done = true
            end)
            local waited = 0
            while not done and waited < 4 do
                task.wait(0.05)
                waited = waited + 0.05
            end
            if status == Enum.AssetFetchStatus.Success or (status == nil and icon.IsLoaded) then
                preloaded[img] = true
                return true
            end
            return false
        end

        if not num and type(id) == "string" and id:match("^https?://") then
            local asset, why = urlAsset(id)
            if not asset then
                warn("[NextUI] Image link failed (" .. id .. "): " .. tostring(why))
                icon.Image = ""
                return false
            end
            local loaded = try(asset)
            Cache.release()
            if not loaded then
                icon.Image = ""
            end
            return loaded
        end

        for _, c in ipairs(candidates) do
            if try(c) then
                return true
            end
        end

        if num then
            local fetched, objs = pcall(function()
                return game:GetObjects("rbxassetid://" .. num)
            end)
            if fetched and type(objs) == "table" then
                for _, ob in ipairs(objs) do
                    local tex
                    if ob:IsA("Decal") or ob:IsA("Texture") then
                        tex = ob.Texture
                    end
                    if ob:IsA("ImageLabel") or ob:IsA("ImageButton") then
                        tex = ob.Image
                    end
                    if tex and tex ~= "" and try(tex) then
                        return true
                    end
                end
            end
        end

        icon.Image = ""
        return false
    end

    context.imageSrc = imageSrc
    context.loadIcon = loadIcon
end
end

__modules["controls.Button"] = function(require)
-- Propósito: Construye el control Button.
return function(context)
    local TS = context.TS
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local Badge = context.Badge
    local attachBadge = context.attachBadge
    local isPress = context.isPress
    local attachTip = context.attachTip
    local flashError = context.flashError
    local Spinner = context.Spinner
    local lockable = context.lockable
    local self = context.self
    local getParent = context.getParent
    local index = context.index
    function self:AddButton(o)
        local d = o.Description and o.Description ~= ""
        local h = d and 60 or 38
        local holdTime = o.HoldTime or (type(o.Hold) == "number" and o.Hold) or (o.Hold and 1.2) or nil
        if holdTime then
            holdTime = math.max(holdTime, 0.2)
        end
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, h),
            BackgroundColor3 = "$Element",
            ClipsDescendants = true,
            Parent = getParent(),
        }, { Corner(5), Stroke("Border", 0.3) })
        local fill
        if holdTime then
            fill = New("Frame", {
                Name = "HoldFill",
                Size = UDim2.new(0, 0, 1, 0),
                BackgroundColor3 = "$Accent",
                BackgroundTransparency = 0.72,
                BorderSizePixel = 0,
                ZIndex = 0,
                Parent = f,
            }, { Corner(5) })
        end
        local badge, bw = Badge(f, o.Badge)
        local btnLabel = Text(f, TC(o.Title or o.Name or ""), {
            Position = UDim2.fromOffset(12, d and 10 or 0),
            Size = UDim2.new(1, -(40 + (bw and (bw + 6) or 0)), 0, d and 18 or h),
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local buttonTip = attachTip(btnLabel, TC(o.Title or o.Name or ""), false, NextUI.ButtonTipLength)
        attachBadge(btnLabel, badge, 12, d and 19 or h / 2)
        local searchEntry = index(o.Title or o.Name, o.Description, f, o.TitleKey and (o.Flag or o.TitleKey))
        if d then
            attachTip(
                Text(f, context.optionText(o, "Description"), {
                    Position = UDim2.fromOffset(12, 32),
                    Size = UDim2.new(1, -44, 0, 16),
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }),
                context.optionText(o, "Description"),
                true
            )
        end
        local chevron = Icon(
            f,
            holdTime and "fingerprint" or "chevron-right",
            14,
            "Sub",
            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) }
        )
        local _, spin = Spinner(f, 14, { Position = UDim2.new(1, -17, 0.5, 0) })
        local b = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = f })

        local obj, loading, auto = {}, false, false
        function obj:SetTitle(title)
            local translatedTitle = o.TitleKey and tostring(title or "") or TC(tostring(title or ""))
            o.Title = tostring(title or "")
            btnLabel.Text = translatedTitle
            buttonTip.text = translatedTitle
            if searchEntry then
                searchEntry.title = translatedTitle
            end
        end
        function obj:SetLoading(v)
            loading = v and true or false
            spin(loading)
            Tween(chevron, { ImageTransparency = loading and 1 or 0 }, 0.12)
            Tween(btnLabel, { TextTransparency = loading and 0.45 or 0 }, 0.12)
            Tween(f, { BackgroundColor3 = T.Element }, 0.12)
        end
        function obj:IsLoading()
            return loading
        end

        local hovered = false
        b.MouseEnter:Connect(function()
            hovered = true
            if not loading then
                Tween(f, { BackgroundColor3 = T.Hover })
            end
        end)
        b.MouseLeave:Connect(function()
            hovered = false
            Tween(f, { BackgroundColor3 = T.Element })
        end)
        local function activate()
            f.BackgroundColor3 = T.Accent
            Tween(f, { BackgroundColor3 = T.Hover }, 0.35)
            if not o.Callback then
                return
            end
            local done = false
            task.spawn(function()
                local ok, err = pcall(o.Callback)
                if not ok then
                    warn("[NextUI] " .. tostring(err))
                end
                done = true
                if auto then
                    auto = false
                    obj:SetLoading(false)
                end
                if not ok then
                    flashError(f, function()
                        return hovered and T.Hover or T.Element
                    end)
                end
            end)
            task.delay(0.15, function()
                if not done and not loading then
                    auto = true
                    obj:SetLoading(true)
                end
            end)
        end

        if holdTime then
            local holding, holdId, holdTween = false, 0, nil
            local function cancelHold()
                if not holding then
                    return
                end
                holding = false
                holdId = holdId + 1
                if holdTween then
                    holdTween:Cancel()
                    holdTween = nil
                end
                Tween(fill, { Size = UDim2.new(0, 0, 1, 0) }, 0.25)
            end
            b.InputBegan:Connect(function(i)
                if not isPress(i) or holding or loading or (obj.IsLocked and obj:IsLocked()) then
                    return
                end
                holding = true
                holdId = holdId + 1
                local id = holdId
                fill.BackgroundTransparency = 0.72
                fill.Size = UDim2.new(0, 0, 1, 0)
                local tw =
                    TS:Create(fill, TweenInfo.new(holdTime, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 1, 0) })
                holdTween = tw
                tw.Completed:Connect(function(state)
                    if state ~= Enum.PlaybackState.Completed or not holding or holdId ~= id then
                        return
                    end
                    holding = false
                    holdTween = nil
                    Tween(fill, { BackgroundTransparency = 1 }, 0.3)
                    task.delay(0.35, function()
                        if holdId == id and not holding then
                            fill.Size = UDim2.new(0, 0, 1, 0)
                            fill.BackgroundTransparency = 0.72
                        end
                    end)
                    activate()
                end)
                tw:Play()
            end)
            b.InputEnded:Connect(function(i)
                if isPress(i) then
                    cancelHold()
                end
            end)
            b.MouseLeave:Connect(cancelHold)
        else
            b.MouseButton1Click:Connect(function()
                if loading or (obj.IsLocked and obj:IsLocked()) then
                    return
                end
                activate()
            end)
        end
        if o.Loading then
            obj:SetLoading(true)
        end
        context.bindOption(f, o, "Title", function(title)
            obj:SetTitle(title)
        end)
        context.bindOption(f, o, "Description", function(description)
            if searchEntry then
                searchEntry.desc = description
            end
        end)
        lockable(f, o, obj)
        return obj
    end
end
end

__modules["controls.ButtonGroup"] = function(require)
-- Propósito: Construye el control ButtonGroup.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local safe = context.safe
    local self = context.self
    local getParent = context.getParent
    local index = context.index
    local register = context.register
    local bindVisibility = context.bindVisibility
    function self:AddButtonGroup(o)
        o = o or {}
        local values, valueIndexes = {}, {}
        for _, item in ipairs(o.Values or {}) do
            local value, title
            if type(item) == "table" then
                value = item.Value
                title = item.Title or item.Name or value
            else
                value, title = item, item
            end
            if value ~= nil then
                table.insert(values, {
                    Value = value,
                    Title = tostring(title or value),
                    TitleKey = type(item) == "table" and item.TitleKey or nil,
                    TitleValues = type(item) == "table" and item.TitleValues or nil,
                })
                valueIndexes[value] = #values
            end
        end
        if #values == 0 then
            error("[NextUI] AddButtonGroup requires at least one value", 2)
        end

        local title = o.Title or o.Name
        local holder = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = getParent(),
        }, { List(4) })
        local titleLabel
        if title and title ~= "" then
            titleLabel = Text(
                holder,
                TC(title),
                { Size = UDim2.new(1, 0, 0, 26), Font = T.FontBold, TextSize = 15, LayoutOrder = 1 }
            )
        end
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, tonumber(o.Height) or 38),
            BackgroundColor3 = "$Element",
            LayoutOrder = 2,
            Parent = holder,
        }, { Corner(6), Stroke("Border", 0.3), Pad(3, 3, 3, 3) })
        local slider = New("Frame", {
            Size = UDim2.new(1 / #values, 0, 1, 0),
            BackgroundColor3 = "$Hover",
            BorderSizePixel = 0,
            ZIndex = 1,
            Parent = f,
        }, { Corner(4) })
        local buttons = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 2,
            Parent = f,
        }, {
            New(
                "UIListLayout",
                { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }
            ),
        })
        local entries = {}
        local obj, selected = { Gui = holder }, nil
        local function isActive(value)
            return value == selected and (o.SelectionWhen == nil or NextUI.Flags[o.SelectionWhen] == true)
        end
        local function paint(instant)
            local selectedIndex = valueIndexes[selected]
            if not selectedIndex then
                return
            end
            local showSelection = o.SelectionWhen == nil or NextUI.Flags[o.SelectionWhen] == true
            slider.Visible = showSelection
            local position = UDim2.new((selectedIndex - 1) / #values, 0, 0, 0)
            if instant then
                slider.Position = position
            else
                Tween(slider, { Position = position }, 0.16)
            end
            for _, entry in ipairs(entries) do
                local active = isActive(entry.value)
                entry.icon.Visible = active and entry.icon.Image ~= ""
                entry.label.TextColor3 = active and T.Accent or (entry.hovered and T.Text or T.Sub)
            end
        end

        for index, item in ipairs(values) do
            local button = New("TextButton", {
                Size = UDim2.new(1 / #values, 0, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = index,
                ZIndex = 2,
                Parent = buttons,
            })
            local icon = Icon(button, o.Icon or "check", 12, "Accent", {
                Position = UDim2.new(0, 8, 0.5, -6),
                ZIndex = 3,
            })
            local label = Text(button, TC(context.optionText(item, "Title")), {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextSize = 12,
                Font = T.FontBold,
                TextColor3 = "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 3,
            })
            local entry = { value = item.Value, icon = icon, label = label, hovered = false }
            table.insert(entries, entry)
            button.MouseEnter:Connect(function()
                entry.hovered = true
                label.TextColor3 = isActive(entry.value) and T.Accent or T.Text
            end)
            button.MouseLeave:Connect(function()
                entry.hovered = false
                label.TextColor3 = isActive(entry.value) and T.Accent or T.Sub
            end)
            button.MouseButton1Click:Connect(function()
                obj:Set(item.Value)
            end)
        end

        local searchEntry = index(title, o.Description, holder, o.TitleKey and (o.Flag or o.TitleKey))
        local setVisible = bindVisibility(holder, o.VisibleWhen, searchEntry)
        function obj:Set(value, silent)
            if not valueIndexes[value] then
                return false
            end
            selected = value
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, value)
            end
            if not silent then
                safe(o.Callback, value)
            end
            return true
        end
        function obj:Get()
            return selected
        end
        function obj:SetTitle(title)
            local translatedTitle = o.TitleKey and tostring(title or "") or TC(tostring(title or ""))
            if not titleLabel then
                titleLabel = Text(
                    holder,
                    translatedTitle,
                    { Size = UDim2.new(1, 0, 0, 26), Font = T.FontBold, TextSize = 15, LayoutOrder = 1 }
                )
            else
                titleLabel.Text = translatedTitle
            end
            if searchEntry then
                searchEntry.title = translatedTitle
            end
        end
        function obj:SetVisible(visible)
            setVisible(visible)
        end
        context.bindOption(holder, o, "Title", function(title)
            obj:SetTitle(title)
        end)
        NextUI:_AddPaint(function()
            paint(true)
        end, f)
        if o.SelectionWhen then
            assert(type(o.SelectionWhen) == "string" and o.SelectionWhen ~= "", "SelectionWhen requires a flag")
            local disconnect = NextUI:On("FlagChanged", function(flag)
                if flag == o.SelectionWhen then
                    paint(true)
                end
            end)
            context.connect(holder.Destroying, disconnect)
        end
        local default = o.Default
        if default == nil then
            default = values[1].Value
        end
        register(o.Flag, obj, default)
        obj:Set(default, true)
        return obj
    end
end
end

__modules["controls.ColorPicker"] = function(require)
-- Propósito: Construye el control ColorPicker.
return function(context)
    local UIS = context.UIS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local makeDrop = context.makeDrop
    local Switch = context.Switch
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddColorPicker(o)
        local h = hgt(o)
        local f = row(h)
        head(f, o, 36, h)
        local preview = New("Frame", right(f, 20, 20, {}), { Corner(10), Stroke("Border", 0.2) })
        local hh, ss, vv = (o.Default or T.Accent):ToHSV()
        local aa = math.clamp(tonumber(o.DefaultAlpha) or 1, 0, 1)
        local rainbow, speed = false, o.RainbowSpeed or 0.25
        local sv = New("Frame", {
            Position = UDim2.fromOffset(0, h + 8),
            Size = UDim2.new(1, -34, 0, 96),
            BackgroundColor3 = Color3.fromHSV(hh, 1, 1),
            BorderSizePixel = 0,
            Parent = f,
        }, { Corner(5) })
        New(
            "Frame",
            { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv },
            { Corner(5), New("UIGradient", { Transparency = NumberSequence.new(0, 1) }) }
        )
        New(
            "Frame",
            { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv },
            { Corner(5), New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }) }
        )
        local cur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
            BackgroundTransparency = 1,
            Parent = sv,
        }, { Corner(5), New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
        local keys = {}
        for i = 0, 6 do
            table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
        end
        local hue = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -4, 0, h + 8),
            Size = UDim2.fromOffset(20, 96),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = f,
        }, { Corner(5), New("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys) }) })
        local hcur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(1, 4, 0, 4),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Parent = hue,
        }, { Corner(2), New("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5 }) })

        local abar = New("Frame", {
            Position = UDim2.fromOffset(0, h + 112),
            Size = UDim2.new(1, -4, 0, 12),
            BackgroundColor3 = "$Off",
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = f,
        }, { Corner(6) })
        local afill = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = abar,
        }, { New("UIGradient", { Transparency = NumberSequence.new(1, 0) }) })
        local acur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(0, 4, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = abar,
        }, { Corner(2), New("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5 }) })

        local hexFrame = New("Frame", {
            Position = UDim2.fromOffset(2, h + 132),
            Size = UDim2.fromOffset(100, 24),
            BackgroundColor3 = "$Element",
            Parent = f,
        }, { Corner(4), Stroke("Border", 0.3) })
        local hexBox = New("TextBox", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            PlaceholderText = "#FFFFFF",
            PlaceholderColor3 = "$Sub",
            Font = T.Font,
            TextSize = 11,
            TextColor3 = "$Text",
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            Parent = hexFrame,
        })
        Text(f, NextUI:Message("ui.rainbow", "Rainbow"), {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -46, 0, h + 135),
            Size = UDim2.fromOffset(70, 18),
            TextSize = 12,
            TextColor3 = "$Sub",
            TextXAlignment = Enum.TextXAlignment.Right,
        })
        local paintRb = Switch({
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -4, 0, h + 135),
            Size = UDim2.fromOffset(34, 18),
            BackgroundColor3 = "$Off",
            Parent = f,
        })
        local rbHit = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, h + 132),
            Size = UDim2.fromOffset(120, 24),
            BackgroundTransparency = 1,
            Text = "",
            Parent = f,
        })

        NextUI.SavedColors = NextUI.SavedColors or {}
        local savedRow = New("Frame", {
            Position = UDim2.fromOffset(2, h + 168),
            Size = UDim2.new(1, -8, 0, 24),
            BackgroundTransparency = 1,
            Parent = f,
        }, {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
                VerticalAlignment = Enum.VerticalAlignment.Center,
            }),
        })
        local addBtn = New("TextButton", {
            Size = UDim2.fromOffset(20, 20),
            BackgroundColor3 = "$Element",
            Text = "+",
            Font = T.FontBold,
            TextSize = 14,
            TextColor3 = "$Sub",
            AutoButtonColor = false,
            LayoutOrder = 0,
            Parent = savedRow,
        }, { Corner(5), Stroke("Border", 0.3) })

        local obj, color, mode, rbConn = {}, nil, nil, nil
        local saved = {}
        local apply

        local function refreshSaved()
            for _, c in ipairs(saved) do
                c:Destroy()
            end
            saved = {}
            for i, c in ipairs(NextUI.SavedColors) do
                local b = New("TextButton", {
                    Size = UDim2.fromOffset(20, 20),
                    BackgroundColor3 = c,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = i,
                    Parent = savedRow,
                }, { Corner(5), Stroke("Border", 0.3) })
                b.MouseButton1Click:Connect(function()
                    hh, ss, vv = c:ToHSV()
                    apply()
                end)
                b.MouseButton2Click:Connect(function()
                    local at = table.find(NextUI.SavedColors, c)
                    if at then
                        table.remove(NextUI.SavedColors, at)
                    end
                    refreshSaved()
                end)
                table.insert(saved, b)
            end
        end
        addBtn.MouseButton1Click:Connect(function()
            table.insert(NextUI.SavedColors, 1, color)
            while #NextUI.SavedColors > 8 do
                table.remove(NextUI.SavedColors)
            end
            refreshSaved()
        end)

        apply = function(silent)
            color = Color3.fromHSV(hh, ss, vv)
            sv.BackgroundColor3 = Color3.fromHSV(hh, 1, 1)
            afill.BackgroundColor3 = color
            cur.Position = UDim2.fromScale(ss, 1 - vv)
            hcur.Position = UDim2.new(0.5, 0, hh, 0)
            acur.Position = UDim2.new(aa, 0, 0.5, 0)
            preview.BackgroundColor3 = color
            preview.BackgroundTransparency = math.min(1 - aa, 0.85)
            if not hexBox:IsFocused() then
                local hx = "#" .. color:ToHex():upper()
                if hexBox.Text ~= hx then
                    hexBox.Text = hx
                end
            end
            if o.Flag then
                NextUI:SetFlag(o.Flag, color)
                NextUI:SetFlag(o.Flag .. "_alpha", aa)
            end
            if not silent then
                safe(o.Callback, color, aa)
            end
        end

        local function setRainbow(v, silent)
            rainbow = v and true or false
            paintRb(rainbow)
            if o.Flag then
                NextUI:SetFlag(o.Flag .. "_rainbow", rainbow)
            end
            if rbConn then
                rbConn:Disconnect()
                rbConn = nil
            end
            if rainbow then
                rbConn = connect(RunService.RenderStepped, function()
                    if not f.Parent then
                        return
                    end
                    hh = (os.clock() * speed) % 1
                    local isOpen = obj._open or f.Size.Y.Offset > h + 20
                    if not isOpen then
                        if os.clock() - (obj._lastRb or 0) < 0.05 then
                            return
                        end
                        obj._lastRb = os.clock()
                    end
                    apply()
                end)
            end
            if not silent then
                safe(o.RainbowCallback, rainbow)
            end
        end
        rbHit.MouseButton1Click:Connect(function()
            if obj:IsLocked() then
                return
            end
            setRainbow(not rainbow)
        end)
        NextUI:_AddPaint(function()
            paintRb(rainbow)
        end, f)

        hexBox.FocusLost:Connect(function()
            local s = hexBox.Text:gsub("[^%x]", "")
            if #s == 3 then
                s = s:gsub("(%x)", "%1%1")
            end
            if #s == 6 then
                local ok, c = pcall(Color3.fromHex, s)
                if ok then
                    hh, ss, vv = c:ToHSV()
                    apply()
                    return
                end
            end
            apply(true)
        end)

        local function drag(pos)
            if mode == "sv" then
                ss = math.clamp((pos.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
                vv = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
            elseif mode == "hue" then
                if rainbow then
                    return
                end
                hh = math.clamp((pos.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
            elseif mode == "alpha" then
                aa = math.clamp((pos.X - abar.AbsolutePosition.X) / abar.AbsoluteSize.X, 0, 1)
            end
            apply()
        end
        sv.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "sv"
                drag(i.Position)
            end
        end)
        hue.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "hue"
                drag(i.Position)
            end
        end)
        abar.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "alpha"
                drag(i.Position)
            end
        end)
        connect(UIS.InputChanged, function(i)
            if mode and isMove(i) then
                drag(i.Position)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if isPress(i) then
                mode = nil
            end
        end)

        local asPopup = o.Popup == true
        if asPopup then
            local PW, PH = 244, 198
            local inner = New("Frame", {
                Name = "PickerBody",
                Position = UDim2.fromOffset(0, -h),
                Size = UDim2.new(1, 0, 0, h + PH),
                BackgroundTransparency = 1,
                Parent = f,
            })
            for _, c in ipairs(f:GetChildren()) do
                if c ~= inner and c:IsA("GuiObject") and c.Position.Y.Offset >= h then
                    c.Parent = inner
                end
            end

            local win = (self._ctx and self._ctx.win) or NextUI.Windows[#NextUI.Windows]
            local holder, pscale, catcher
            local open = false

            local function build(main)
                holder = New("Frame", {
                    Name = "ColorPopup",
                    AnchorPoint = Vector2.new(1, 0),
                    Size = UDim2.fromOffset(PW, PH + 16),
                    BackgroundTransparency = 1,
                    Visible = false,
                    ZIndex = 45,
                    Parent = main,
                })
                pscale = New("UIScale", { Scale = 0.96, Parent = holder })
                local card = New("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = "$Card",
                    GlassKey = "Popup",
                    Active = true,
                    ZIndex = 46,
                    Parent = holder,
                }, { Corner(6), Stroke("Border", 0) })
                local pc = New("Frame", {
                    Position = UDim2.fromOffset(8, 8),
                    Size = UDim2.fromOffset(PW - 16, PH),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    ZIndex = 46,
                    Parent = card,
                })
                inner.Parent = pc
            end

            local function close()
                if not open then
                    return
                end
                open = false
                obj._open = false
                mode = nil
                if catcher then
                    catcher:Destroy()
                    catcher = nil
                end
                Tween(pscale, { Scale = 0.96 }, 0.1)
                task.delay(0.1, function()
                    if not open and holder then
                        holder.Visible = false
                    end
                end)
            end

            local function openPop()
                local main, sc = win and win._main, win and win._scale
                if not main then
                    return
                end
                if not holder then
                    build(main)
                end
                open = true
                obj._open = true
                refreshSaved()
                local k = sc.Scale
                local rel = (f.AbsolutePosition - main.AbsolutePosition) / k
                local fw, fh = f.AbsoluteSize.X / k, f.AbsoluteSize.Y / k
                local mw, mh = main.AbsoluteSize.X / k, main.AbsoluteSize.Y / k
                local ph = PH + 16
                local below = rel.Y + fh + 4
                local py = below
                if below + ph > mh - 28 then
                    py = rel.Y - 4 - ph
                end
                py = math.clamp(py, 8, math.max(8, mh - 32 - ph))
                local px = math.clamp(rel.X + fw, math.min(PW + 8, mw - 8), mw - 8)
                holder.Position = UDim2.fromOffset(math.floor(px + 0.5), math.floor(py + 0.5))
                catcher = New("TextButton", {
                    Name = "ColorCatcher",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 44,
                    Parent = main,
                })
                catcher.MouseButton1Click:Connect(close)
                pscale.Scale = 0.96
                holder.Visible = true
                Tween(pscale, { Scale = 1 }, 0.14)
            end

            NextUI._drops[f] = function(force)
                local want
                if force == nil then
                    want = not open
                else
                    want = force
                end
                if want == open then
                    return open
                end
                if want then
                    openPop()
                else
                    close()
                end
                return open
            end

            New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
                function()
                    NextUI._toggleDrop(f)
                end
            )
        else
            makeDrop(f, h, function()
                return 228
            end)
            New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
                function()
                    refreshSaved()
                    NextUI._toggleDrop(f)
                end
            )
        end

        function obj:Set(c, silent)
            hh, ss, vv = c:ToHSV()
            apply(silent)
        end
        function obj:Get()
            return color
        end
        function obj:SetAlpha(a, silent)
            aa = math.clamp(tonumber(a) or 1, 0, 1)
            apply(silent)
        end
        function obj:GetAlpha()
            return aa
        end
        function obj:SetRainbow(v, silent)
            setRainbow(v, silent)
        end
        function obj:GetRainbow()
            return rainbow
        end
        function obj:Expand(v)
            local d = NextUI._drops[f]
            if not d then
                return
            end
            if v == false then
                d(false)
            else
                refreshSaved()
                d(true)
            end
        end

        apply(true)
        setRainbow(o.Rainbow == true, true)
        register(o.Flag, obj, color)
        if o.Flag then
            register(o.Flag .. "_alpha", {
                Set = function(_, v, s)
                    obj:SetAlpha(v, s)
                end,
                Get = function()
                    return aa
                end,
            }, aa)
            register(o.Flag .. "_rainbow", {
                Set = function(_, v, s)
                    setRainbow(v, s)
                end,
                Get = function()
                    return rainbow
                end,
            }, rainbow)
        end
        lockable(f, o, obj)
        return obj
    end
end
end

__modules["controls.ColorPickerOld"] = function(require)
-- Propósito: Construye el control ColorPickerOld.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local makeDrop = context.makeDrop
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddColorPickerOld(o)
        local h = hgt(o)
        local f = row(h)
        head(f, o, 36, h)
        local preview = New("Frame", right(f, 20, 20, {}), { Corner(10), Stroke("Border", 0.2) })
        local hh, ss, vv = (o.Default or T.Accent):ToHSV()
        local sv = New("Frame", {
            Position = UDim2.fromOffset(0, h + 8),
            Size = UDim2.new(1, -34, 0, 96),
            BackgroundColor3 = Color3.fromHSV(hh, 1, 1),
            BorderSizePixel = 0,
            Parent = f,
        }, { Corner(5) })
        New(
            "Frame",
            { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv },
            { Corner(5), New("UIGradient", { Transparency = NumberSequence.new(0, 1) }) }
        )
        New(
            "Frame",
            { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv },
            { Corner(5), New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }) }
        )
        local cur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
            BackgroundTransparency = 1,
            Parent = sv,
        }, { Corner(5), New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
        local keys = {}
        for i = 0, 6 do
            table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
        end
        local hue = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -4, 0, h + 8),
            Size = UDim2.fromOffset(20, 96),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = f,
        }, { Corner(5), New("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys) }) })
        local hcur = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(1, 4, 0, 4),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Parent = hue,
        }, { Corner(2), New("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5 }) })

        local obj, color, mode = {}, nil, nil
        local function apply(silent)
            color = Color3.fromHSV(hh, ss, vv)
            sv.BackgroundColor3 = Color3.fromHSV(hh, 1, 1)
            cur.Position = UDim2.fromScale(ss, 1 - vv)
            hcur.Position = UDim2.new(0.5, 0, hh, 0)
            preview.BackgroundColor3 = color
            if o.Flag then
                NextUI:SetFlag(o.Flag, color)
            end
            if not silent then
                safe(o.Callback, color)
            end
        end
        local function drag(pos)
            if mode == "sv" then
                ss = math.clamp((pos.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
                vv = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
            elseif mode == "hue" then
                hh = math.clamp((pos.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
            end
            apply()
        end
        sv.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "sv"
                drag(i.Position)
            end
        end)
        hue.InputBegan:Connect(function(i)
            if isPress(i) then
                mode = "hue"
                drag(i.Position)
            end
        end)
        connect(UIS.InputChanged, function(i)
            if mode and isMove(i) then
                drag(i.Position)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if isPress(i) then
                mode = nil
            end
        end)

        makeDrop(f, h, function()
            return 112
        end)
        New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
            function()
                NextUI._toggleDrop(f)
            end
        )
        function obj:Set(c, silent)
            hh, ss, vv = c:ToHSV()
            apply(silent)
        end
        function obj:Get()
            return color
        end
        apply(true)
        register(o.Flag, obj, color)
        lockable(f, o, obj)
        return obj
    end
end
end

__modules["controls.Columns"] = function(require)
-- Propósito: Compone controles nativos arbitrarios en columnas transparentes de alto compartido.
return function(context)
    function context.self:AddColumns(options)
        local count, gap = options.Columns or 2, options.Gap or 8
        assert(
            type(count) == "number" and count >= 1 and count <= 6 and count % 1 == 0,
            "Columns requires 1 to 6 columns"
        )
        assert(type(gap) == "number" and gap >= 0 and gap < math.huge, "Columns requires a finite nonnegative gap")
        local root = context.New("Frame", {
            Name = options.Name or "Columns",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local object, connections, alive = { Gui = root, Columns = {} }, {}, true
        local function layout()
            if not alive then
                return
            end
            local height = 0
            for _, column in ipairs(object.Columns) do
                height = math.max(height, column.Gui.AbsoluteSize.Y / math.max(context.uiScaleOf(root), 0.01))
            end
            height = math.ceil(height)
            if root.Size.Y.Offset ~= height then
                root.Size = UDim2.new(1, 0, 0, height)
            end
        end
        for index = 1, count do
            local column = context.New("Frame", {
                Name = "Column" .. index,
                Position = UDim2.new((index - 1) / count, gap * (index - 1) / count, 0, 0),
                Size = UDim2.new(1 / count, -gap * (count - 1) / count, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Parent = root,
            }, { context.List(options.Spacing or 6) })
            local container = { Gui = column, _ctx = context.self._ctx }
            context.Elements(container, function()
                return column
            end)
            object.Columns[index] = container
            connections[#connections + 1] = column:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
        end
        root.Destroying:Connect(function()
            alive = false
            for _, connection in ipairs(connections) do
                connection:Disconnect()
            end
            table.clear(connections)
        end)
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(value)
            setVisible(value)
        end
        layout()
        return object
    end
end
end

__modules["controls.ConfigManager"] = function(require)
-- Propósito: Construye el control ConfigManager.
return function(context)
    local NextUI = context.NextUI
    local self = context.self
    function self:AddConfigManager(o)
        o = o or {}
        local list = self:AddDropdown({
            TitleKey = o.TitleKey or (not o.Title and "ui.config.title"),
            Title = o.Title or "Config",
            DescriptionKey = o.DescriptionKey or (not o.Description and "ui.config.description"),
            Description = o.Description or "Saved configs in your workspace",
            Flag = o.Flag or "_config_select",
            Values = NextUI:ListConfigs(),
        })
        table.insert(NextUI._configLists, list)
        local nameBox = self:AddTextbox({
            TitleKey = "ui.config.newName",
            Title = "New config name",
            DescriptionKey = "ui.config.nameHint",
            Description = "Existing names get (1), (2) and so on",
            Flag = (o.Flag and (o.Flag .. "_name")) or "_config_name",
            Placeholder = "my config",
        })
        local function selected()
            local name = list:Get()
            if not name then
                NextUI:Warning(
                    NextUI:Localize("config.noConfig", "No config"),
                    NextUI:Localize("config.selectFirst", "Select a config first.")
                )
            end
            return name
        end

        self:AddButton({
            TitleKey = "ui.config.save",
            Title = "Save config",
            DescriptionKey = "ui.config.saveHint",
            Description = "Creates a new config from the name above",
            Callback = function()
                local name = NextUI:CreateConfig(nameBox:Get())
                if name then
                    nameBox:Set("")
                    NextUI:Success(NextUI:Localize("config.saved", "Config saved"), name)
                else
                    NextUI:Error(
                        NextUI:Localize("config.saveFailed", "Could not save"),
                        NextUI:Localize("config.noFileAccess", "Your executor has no file access.")
                    )
                end
            end,
        })
        self:AddButton({
            TitleKey = "ui.config.update",
            Title = "Update config",
            DescriptionKey = "ui.config.updateHint",
            Description = "Overwrites the selected config with your current settings",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                if NextUI:UpdateConfig(name) then
                    NextUI:Success(NextUI:Localize("config.updated", "Config updated"), name)
                else
                    NextUI:Error(
                        NextUI:Localize("config.updateFailed", "Could not update"),
                        NextUI:Localize("config.noFileAccess", "Your executor has no file access.")
                    )
                end
            end,
        })
        self:AddButton({
            TitleKey = "ui.config.load",
            Title = "Load config",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                if NextUI:LoadConfig(name) then
                    NextUI:Success(NextUI:Localize("config.loaded", "Config loaded"), name)
                else
                    NextUI:Warning(
                        NextUI:Localize("config.notFound", "Not found"),
                        NextUI:Localize("config.missing", "That config no longer exists.")
                    )
                    NextUI:RefreshConfigs()
                end
            end,
        })
        self:AddButton({
            TitleKey = "ui.config.delete",
            Title = "Delete config",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                local win = NextUI.Windows[#NextUI.Windows]
                win:Dialog({
                    TitleKey = "ui.config.deleteTitle",
                    Title = "Delete config?",
                    Content = NextUI:Message(
                        "ui.config.deleteContent",
                        '"{name}" will be removed from your workspace.',
                        { name = name }
                    ),
                    Buttons = {
                        {
                            TitleKey = "ui.config.deleteButton",
                            Title = "Delete",
                            Primary = true,
                            Callback = function()
                                if NextUI:DeleteConfig(name) then
                                    NextUI:Info(NextUI:Localize("config.deleted", "Deleted"), name)
                                end
                            end,
                        },
                        { TitleKey = "ui.config.cancel", Title = "Cancel" },
                    },
                })
            end,
        })
        return list
    end
end
end

__modules["controls.Divider"] = function(require)
-- Propósito: Construye el control Divider.
return function(context)
    local New = context.New
    local self = context.self
    local getParent = context.getParent
    function self:AddDivider()
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            Parent = getParent(),
        })
    end
end
end

__modules["controls.Dropdown"] = function(require)
-- Propósito: Construye el control Dropdown.
local Geometry = require("rendering.ScrollGeometry")
local SelectionCard = require("rendering.SelectionCard")
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local safe = context.safe
    local Scroller = context.Scroller
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddDropdown(o)
        local values, multi = o.Values or {}, o.Multi == true
        local valueLabels = o.ValueLabels or {}
        local cards, valueImages = o.Style == "Cards", o.ValueImages or {}
        local valueDetails = o.ValueDetails or {}
        assert(not cards or not multi, "Card dropdowns require a single selection")
        local function display(value)
            return NextUI:ResolveText(valueLabels[value] or value)
        end
        local h = cards and 80 or hgt(o)
        local f = row(h)
        local caption, setTitle = head(f, o, 126, h)
        local boxStroke = Stroke("Border", 0.3)
        local box = New("Frame", right(f, 112, 26, { BackgroundColor3 = "$Element" }), { Corner(4), boxStroke })
        local shown = Text(box, "", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -26, 1, 0),
            TextSize = 11,
            TextColor3 = "$Sub",
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        local arrow = Icon(
            box,
            "chevron-down",
            12,
            "Sub",
            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0) }
        )
        local preview
        if cards then
            f.ClipsDescendants = false
            f.BorderSizePixel = 0
            preview = SelectionCard.create(context, f, o.PlaceholderIcon, caption)
            box:Destroy()
            box, boxStroke, shown = preview.Gui, preview.Border, preview.Label
            arrow = Icon(box, "chevron-down", 16, "Sub", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
            })
        end

        local win = (self._ctx and self._ctx.win) or NextUI.Windows[#NextUI.Windows]
        local obj, sel, cur, items = { Gui = f }, {}, nil, {}
        function obj:SetTitle(title)
            setTitle(title)
        end
        local popup, open = nil, false
        local ROW, MAXV = 28, 6
        local padding, searchSpace = cards and Geometry.left or 6, cards and 36 or 32

        local function useSearch()
            if o.Search ~= nil then
                return o.Search == true
            end
            return #values >= 8
        end
        local function columns(width)
            return cards and width >= 360 and 2 or 1
        end
        local function popHeight(n, withSearch, width)
            if cards then
                return Geometry.top
                    + Geometry.bottom
                    + (withSearch and searchSpace or 0)
                    + math.max(1, math.min(3, math.ceil(n / columns(width)))) * 80
                    - 8
                    + 2
            end
            return 12 + (withSearch and 32 or 0) + math.max(1, math.min(n, MAXV)) * ROW
        end
        local function result()
            if not multi then
                return cur
            end
            local t = {}
            for _, v in ipairs(values) do
                if sel[v] then
                    table.insert(t, v)
                end
            end
            return t
        end
        local function paint()
            for v, it in pairs(items) do
                it.label.Text = display(v)
                local on = multi and sel[v] or (cur == v)
                Tween(it.btn, { BackgroundColor3 = on and T.Hover or T.Element })
                Tween(it.label, { TextColor3 = on and T.Accent or T.Text })
                if it.card then
                    it.card:SetDetails(valueDetails[v])
                    it.card:SetSelected(on)
                    it.card:Layout()
                else
                    Tween(it.mark, { ImageTransparency = on and 0 or 1 })
                end
            end
            if multi then
                local r = result()
                local labels = {}
                for _, value in ipairs(r) do
                    labels[#labels + 1] = display(value)
                end
                shown.Text = #labels > 0 and table.concat(labels, ", ") or NextUI:Localize("none", "None")
            else
                shown.Text = cur and display(cur) or NextUI:Localize("none", "None")
            end
            if preview then
                preview:SetImage(cur and valueImages[cur])
                preview:SetDetails(cur and valueDetails[cur])
                preview:Layout()
            end
        end
        local function fire(silent)
            if o.Flag then
                NextUI:SetFlag(o.Flag, result())
            end
            if not silent then
                safe(o.Callback, result())
            end
        end

        local function close()
            if not open then
                return
            end
            open = false
            Tween(arrow, { Rotation = 0 })
            Tween(boxStroke, { Color = T.Border, Transparency = 0.3 })
            local p = popup
            popup, items = nil, {}
            if p then
                p.catcher:Destroy()
                Tween(p.group, { GroupTransparency = 1 }, 0.1)
                Tween(p.scale, { Scale = 0.96 }, 0.1)
                Tween(p.shadow, { GroupTransparency = 1 }, 0.1)
                task.delay(0.12, function()
                    p.holder:Destroy()
                end)
            end
            paint()
            safe(o.OnClose)
        end
        local function choose(v)
            if obj:IsLocked() or not open then
                return
            end
            if multi then
                sel[v] = not sel[v] or nil
            else
                cur = v
            end
            paint()
            fire()
            if not multi then
                close()
            end
        end

        local function openPop()
            if obj:IsLocked() then
                return
            end
            local main, sc = win and win._main, win and win._scale
            if not main then
                return
            end
            open = true
            local k = sc.Scale
            local rel = (box.AbsolutePosition - main.AbsolutePosition) / k
            local bw, bh = box.AbsoluteSize.X / k, box.AbsoluteSize.Y / k
            local mainW, mainH = main.AbsoluteSize.X / k, main.AbsoluteSize.Y / k
            local withSearch = useSearch()
            local popW = cards and math.min(math.max(bw, 360), mainW - 16) or math.max(bw, 170)
            local popH = popHeight(#values, withSearch, popW)
            if cards then
                popH = math.min(popH, math.max(1, mainH - 16))
            end
            local below = rel.Y + bh + 4
            local flip = below + popH > mainH - 28 and rel.Y - 4 - popH > 8
            local px = math.clamp(rel.X + bw, math.min(popW + 8, mainW - 8), mainW - 8)
            local py = flip and (rel.Y - 4) or below
            if cards then
                py = math.clamp(flip and py - popH or py, 8, math.max(8, mainH - 8 - popH))
            end

            local catcher = New("TextButton", {
                Name = "DropCatcher",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 39,
                Parent = main,
            })
            local holder = New("Frame", {
                Name = "DropPopup",
                AnchorPoint = Vector2.new(1, not cards and flip and 1 or 0),
                Position = UDim2.fromOffset(px, py),
                Size = UDim2.fromOffset(popW, popH),
                BackgroundTransparency = 1,
                ZIndex = 40,
                Parent = main,
            })
            local pscale = New("UIScale", { Scale = 0.96, Parent = holder })
            local shadow = New("CanvasGroup", {
                Name = "Shadow",
                Position = UDim2.fromOffset(-16, -10),
                Size = UDim2.new(1, 32, 1, 32),
                BackgroundTransparency = 1,
                GroupTransparency = 1,
                ZIndex = 40,
                Parent = holder,
            })
            for n = 1, 6 do
                local inset = (n - 1) * 3
                New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
                    BackgroundColor3 = Color3.new(0, 0, 0),
                    BackgroundTransparency = 0.92,
                    BorderSizePixel = 0,
                    ZIndex = 40,
                    Parent = shadow,
                }, { New("UICorner", { CornerRadius = UDim.new(0, 6 + (7 - n) * 3) }) })
            end
            local group = New("CanvasGroup", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Card",
                BorderSizePixel = 0,
                GlassKey = "Popup",
                GroupTransparency = 1,
                ZIndex = 41,
                Parent = holder,
            }, { Corner(6), Stroke("Border", 0) })

            local searchBox
            if withSearch then
                local sbox = New("Frame", {
                    Position = UDim2.fromOffset(padding, cards and Geometry.top or padding),
                    Size = UDim2.new(1, cards and 0 or -padding * 2, 0, 28),
                    BackgroundColor3 = "$Element",
                    Parent = group,
                }, { Corner(4), Stroke("Border", 0.3) })
                Icon(
                    sbox,
                    "search",
                    12,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) }
                )
                searchBox = New("TextBox", {
                    Position = UDim2.fromOffset(26, 0),
                    Size = UDim2.new(1, -32, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    PlaceholderText = context.optionText(
                        o,
                        "Placeholder",
                        NextUI:Message("ui.searchPlaceholder", "Search...")
                    ),
                    PlaceholderColor3 = "$Sub",
                    Font = T.Font,
                    TextSize = 11,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    Parent = sbox,
                })
            end
            local listY = (cards and Geometry.top or padding) + (withSearch and searchSpace or 0)
            local list = New("ScrollingFrame", {
                Position = UDim2.fromOffset(cards and 0 or padding, listY),
                Size = UDim2.new(1, cards and 0 or -padding * 2, 0, popH - listY - padding),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutomaticCanvasSize = cards and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = group,
            }, cards and {} or { List(2), Pad(0, 0, 8, 0) })
            Scroller(list)

            local newItems, order = {}, {}
            for idx, v in ipairs(values) do
                local card = cards and SelectionCard.create(context, list, o.PlaceholderIcon)
                local b = card and card.Gui
                    or New("TextButton", {
                        Size = UDim2.new(1, 0, 0, 26),
                        BackgroundColor3 = "$Element",
                        AutoButtonColor = false,
                        Text = "",
                        LayoutOrder = idx,
                        Parent = list,
                    }, { Corner(4) })
                local lbl = card and card.Label
                    or Text(b, display(v), {
                        Position = UDim2.fromOffset(10, 0),
                        Size = UDim2.new(1, -34, 1, 0),
                        TextSize = 12,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                local mark = not cards
                    and Icon(b, "check", 14, "Accent", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -8, 0.5, 0),
                        ImageTransparency = 1,
                    })
                local button = b
                if card then
                    card:SetImage(valueImages[v])
                    button = New("TextButton", {
                        Name = "Select",
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 5,
                        Parent = b,
                    })
                end
                local it = { btn = b, label = lbl, mark = mark, value = v, card = card }
                newItems[v] = it
                table.insert(order, it)
                b.MouseEnter:Connect(function()
                    local on = multi and sel[v] or (cur == v)
                    if not on then
                        Tween(b, { BackgroundColor3 = T.Element:Lerp(T.Hover, 0.6) }, 0.08)
                    end
                end)
                b.MouseLeave:Connect(function()
                    local on = multi and sel[v] or (cur == v)
                    Tween(b, { BackgroundColor3 = on and T.Hover or T.Element }, 0.08)
                end)
                button.MouseButton1Click:Connect(function()
                    choose(v)
                end)
            end
            local empty = Text(
                list,
                #values == 0 and NextUI:Message("ui.noItems", "No items")
                    or NextUI:Message("ui.noMatches", "No matches"),
                {
                    Size = UDim2.new(1, 0, 0, 26),
                    TextColor3 = "$Sub",
                    TextSize = 12,
                    LayoutOrder = 99999,
                    Visible = #values == 0,
                }
            )
            Pad(10, 0, 0, 0).Parent = empty

            local function applyFilter(q)
                q = q:lower():match("^%s*(.-)%s*$")
                local n = 0
                local cols = columns(popW)
                for _, it in ipairs(order) do
                    local show = q == ""
                        or display(it.value):lower():find(q, 1, true) ~= nil
                        or tostring(it.value):lower():find(q, 1, true) ~= nil
                    it.btn.Visible = show
                    if show then
                        if cards then
                            local x, width = Geometry.cell(popW, n + 1, cols, Geometry.left, Geometry.right)
                            it.btn.Size = UDim2.fromOffset(width, 72)
                            it.btn.Position = UDim2.fromOffset(x, 1 + math.floor(n / cols) * 80)
                            it.card:Layout()
                        end
                        n = n + 1
                    end
                end
                empty.Visible = n == 0
                list.CanvasPosition = Vector2.zero
                local newH = popHeight(n, withSearch, popW)
                if cards then
                    newH = math.min(newH, math.max(1, mainH - 16))
                    list.CanvasSize = UDim2.fromOffset(0, math.max(26, math.ceil(n / columns(popW)) * 80 - 8 + 2))
                    holder.Position = UDim2.fromOffset(
                        px,
                        math.clamp(flip and rel.Y - 4 - newH or below, 8, math.max(8, mainH - 8 - newH))
                    )
                end
                Tween(holder, { Size = UDim2.fromOffset(popW, newH) }, 0.12)
                Tween(list, { Size = UDim2.new(1, cards and 0 or -padding * 2, 0, newH - listY - padding) }, 0.12)
            end
            if cards then
                applyFilter("")
            end
            if searchBox then
                searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                    applyFilter(searchBox.Text)
                end)
                searchBox.FocusLost:Connect(function(enter)
                    if not enter then
                        return
                    end
                    for _, it in ipairs(order) do
                        if it.btn.Visible then
                            choose(it.value)
                            break
                        end
                    end
                end)
            end

            popup = { holder = holder, catcher = catcher, group = group, scale = pscale, shadow = shadow }
            items = newItems
            paint()
            catcher.MouseButton1Click:Connect(close)
            Tween(group, { GroupTransparency = 0 }, 0.14)
            Tween(pscale, { Scale = 1 }, 0.14)
            Tween(shadow, { GroupTransparency = 0 }, 0.14)
            Tween(arrow, { Rotation = 180 })
            Tween(boxStroke, { Color = T.Accent, Transparency = 0 })
            if searchBox then
                task.defer(function()
                    if searchBox.Parent then
                        searchBox:CaptureFocus()
                    end
                end)
            end
        end

        local function toggle(force)
            local want
            if force == nil then
                want = not open
            else
                want = force
            end
            if want == open then
                return open
            end
            if want then
                openPop()
            else
                close()
            end
            return open
        end
        NextUI._drops[f] = toggle

        function obj:IsOpen()
            return open
        end

        function obj:Set(v, silent)
            sel, cur = {}, nil
            if multi then
                for _, x in ipairs(type(v) == "table" and v or {}) do
                    sel[x] = true
                end
            else
                cur = v
            end
            paint()
            fire(silent)
        end
        function obj:Get()
            return result()
        end
        function obj:SetValueLabels(labels)
            valueLabels = labels or {}
            close()
            paint()
        end
        function obj:SetValueImages(images)
            valueImages = images or {}
            close()
            paint()
        end
        function obj:SetValueDetails(details)
            valueDetails = details or {}
            close()
            paint()
        end
        function obj:Refresh(newValues)
            values, sel, cur = newValues or {}, {}, nil
            close()
            paint()
            fire(true)
        end

        New("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
            function()
                NextUI._toggleDrop(f)
            end
        )
        NextUI:BindLocalization(f, paint)
        NextUI:_AddPaint(paint, f)
        paint()
        register(o.Flag, obj, multi and {} or nil)
        if o.Default ~= nil then
            obj:Set(o.Default, true)
        end
        lockable(f, o, obj)
        f.Destroying:Connect(function()
            NextUI._drops[f] = nil
            if popup then
                popup.catcher:Destroy()
                popup.holder:Destroy()
                popup = nil
            end
        end)
        return obj
    end
end
end

__modules["controls.Factory"] = function(require)
-- Propósito: Compone controles con las herramientas de su contenedor.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local Badge = context.Badge
    local attachBadge = context.attachBadge
    local isPress = context.isPress
    local attachTip = context.attachTip
    local inside = context.inside
    local safe = context.safe
    local bindVisibility = context.bindVisibility

    local function Elements(self, getParent)
        local function hgt(o)
            return (o.Description and o.Description ~= "") and 58 or 40
        end

        local function row(h)
            return New("Frame", {
                Size = UDim2.new(1, 0, 0, h),
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                Parent = getParent(),
            })
        end

        local function index(title, desc, frame, identity)
            local ctx = self._ctx
            if ctx and title and title ~= "" then
                local translatedTitle = NextUI:ResolveText(TC(title))
                local entry = {
                    title = translatedTitle,
                    desc = desc and NextUI:ResolveText(desc),
                    frame = frame,
                    ctx = ctx,
                    identity = identity,
                }
                entry.legacyFavoriteKey = tostring(ctx.tabName)
                    .. "|"
                    .. tostring(ctx.section or "")
                    .. "|"
                    .. translatedTitle
                if (type(title) == "table" and title.__nextUIText) or (type(desc) == "table" and desc.__nextUIText) then
                    entry.identity = entry.identity or (type(title) == "table" and title.key or nil)
                    NextUI:BindLocalization(frame, function()
                        entry.title = NextUI:ResolveText(TC(title))
                        entry.desc = desc and NextUI:ResolveText(desc)
                    end)
                end
                table.insert(NextUI._index, entry)
                return entry
            end
            return nil
        end

        local function head(f, o, rpad, h, static)
            local d = h > 40 and (not o.WrapTitle or (o.Description and o.Description ~= ""))
            local hasIcon = o.Icon and context.resolveIcon(o.Icon) ~= nil
            local inset = hasIcon and 22 or 0
            if hasIcon then
                Icon(f, o.Icon, 16, "Sub", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.fromOffset(0, o.WrapTitle and not d and h / 2 or 20),
                })
            end
            local badge, bw = Badge(f, o.BadgeKey and NextUI:Message(o.BadgeKey, o.Badge, o.BadgeValues) or o.Badge)
            local label = Text(f, TC(o.Title or o.Name or ""), {
                Position = UDim2.fromOffset(inset, d and 6 or 0),
                Size = UDim2.new(1, -(inset + rpad + (bw and (bw + 6) or 0)), 0, d and 28 or o.WrapTitle and h or 40),
                TextColor3 = static and T.Sub or "$Sub",
                TextTruncate = o.WrapTitle and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
                TextWrapped = o.WrapTitle == true,
            })
            local tipEntry = attachTip(label, TC(o.Title or o.Name or ""))
            if not o.Card then
                attachBadge(label, badge, inset, 20)
                if badge then
                    local changed = badge:GetPropertyChangedSignal("Size"):Connect(function()
                        label.Size = UDim2.new(
                            1,
                            -(inset + rpad + badge.Size.X.Offset + 6),
                            0,
                            d and 28 or o.WrapTitle and h or 40
                        )
                    end)
                    f.Destroying:Connect(function()
                        changed:Disconnect()
                    end)
                end
            end
            local searchEntry = index(o.Title or o.Name, o.Description, f, o.TitleKey and (o.Flag or o.TitleKey))
            local setVisible = bindVisibility(f, o.VisibleWhen, searchEntry)
            context.bindOption(f, o, "Title", function(title)
                label.Text = title
                tipEntry.text = title
                if searchEntry then
                    searchEntry.title = title
                end
            end)
            context.bindOption(f, o, "Description", function(description)
                if searchEntry then
                    searchEntry.desc = description
                end
            end)
            if d then
                attachTip(
                    Text(f, context.optionText(o, "Description"), {
                        Position = UDim2.fromOffset(0, 36),
                        Size = UDim2.new(1, -rpad, 0, 14),
                        TextSize = 11,
                        TextColor3 = "$Sub",
                        TextTransparency = 0.35,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }),
                    context.optionText(o, "Description"),
                    true
                )
            end
            return label,
                function(title)
                    local translatedTitle = TC(title or "")
                    label.Text = translatedTitle
                    tipEntry.text = translatedTitle
                    if searchEntry then
                        searchEntry.title = translatedTitle
                    end
                end,
                searchEntry,
                setVisible,
                badge
        end

        local function right(f, w, ht, props)
            local p = {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -4, 0, 20),
                Size = UDim2.fromOffset(w, ht),
                Parent = f,
            }
            for k, v in pairs(props or {}) do
                p[k] = v
            end
            return p
        end

        local function register(flag, obj, value)
            if flag then
                NextUI:SetFlag(flag, value)
                NextUI.Options[flag] = obj
            end
        end

        local function inlinePopup(f, width)
            local api = { open = false }
            local menu = {}
            local holder = New("Frame", {
                Name = "InlinePopup",
                Size = UDim2.fromOffset(width, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                Visible = false,
                Active = true,
                ZIndex = 31,
                Parent = f,
            }, { Corner(6), Stroke("Border", 0), Pad(8, 8, 8, 8), List(6) })
            local pscale = New("UIScale", { Scale = 1, Parent = holder })
            menu._inline = true
            Elements(menu, function()
                return holder
            end)
            api.Menu, api.Holder = menu, holder

            local conns, catcher = {}, nil
            local function close()
                if not api.open then
                    return
                end
                api.open = false
                for _, c in ipairs(conns) do
                    c:Disconnect()
                end
                conns = {}
                NextUI._toggleDrop(nil)
                if catcher then
                    catcher:Destroy()
                    catcher = nil
                end
                Tween(pscale, { Scale = 0.96 }, 0.1)
                task.delay(0.1, function()
                    if not api.open then
                        holder.Visible = false
                        holder.Parent = f
                    end
                end)
                if api.onToggle then
                    api.onToggle(false)
                end
            end
            api.close = close

            function api.toggle(anchor)
                if api.open then
                    close()
                    return
                end
                local root = f
                while root.Parent and not root.Parent:IsA("ScreenGui") do
                    root = root.Parent
                end
                local sc = root:FindFirstChildOfClass("UIScale")
                if not (root.Parent and sc) then
                    return
                end
                NextUI._toggleDrop(nil)
                api.open = true
                holder.Parent = root
                pscale.Scale = 0.96
                holder.Visible = true
                catcher = New("TextButton", {
                    Name = "InlineCatcher",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.new(0, 0, 0),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 30,
                    Parent = root,
                })
                Tween(catcher, { BackgroundTransparency = 0.4 }, 0.15)
                catcher.InputBegan:Connect(function(i)
                    if not isPress(i) then
                        return
                    end
                    if inside(holder, Vector2.new(i.Position.X, i.Position.Y)) then
                        return
                    end
                    close()
                end)

                local function place()
                    if not api.open then
                        return
                    end
                    holder.AnchorPoint = Vector2.new(0.5, 0.5)
                    holder.Position = UDim2.fromScale(0.5, 0.5)
                end
                table.insert(
                    conns,
                    root:GetPropertyChangedSignal("Visible"):Connect(function()
                        if not root.Visible then
                            close()
                        end
                    end)
                )
                place()
                task.defer(place)
                Tween(pscale, { Scale = 1 }, 0.14)
                if api.onToggle then
                    api.onToggle(true)
                end
            end
            return api
        end

        local function inlineExtras(f, o, obj, boxW)
            local slot = 0
            local function button(bg)
                local rightX = 4 + boxW + 8 + slot * 28
                slot = slot + 1
                return New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -rightX, 0, 20),
                    Size = UDim2.fromOffset(22, 22),
                    BackgroundColor3 = bg or "$Element",
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 2,
                    Parent = f,
                }, { Corner(5), Stroke("Border", 0.3) })
            end

            if o.Options ~= nil then
                local pop = inlinePopup(f, tonumber(o.OptionsWidth) or 340)
                Text(
                    pop.Holder,
                    TC(o.OptionsTitle or NextUI:Message("ui.options", ((o.Title or o.Name or "Options") .. " Options"))),
                    {
                        Size = UDim2.new(1, 0, 0, 20),
                        Font = T.FontBold,
                        TextSize = 12,
                        TextColor3 = "$Sub",
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }
                )
                if type(o.Options) == "function" then
                    safe(o.Options, pop.Menu)
                elseif type(o.Options) == "table" then
                    for _, e in ipairs(o.Options) do
                        local kind = e.Type or "Toggle"
                        local fn = pop.Menu["Add" .. kind]
                        if fn then
                            fn(pop.Menu, e)
                        else
                            warn('[NextUI] Unknown options element type "' .. tostring(kind) .. '"')
                        end
                    end
                end

                local b = button()
                local mark = Icon(
                    b,
                    "settings",
                    14,
                    "Sub",
                    { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }
                )
                if not mark.Visible then
                    mark:Destroy()
                    mark = Text(b, "...", {
                        Size = UDim2.fromScale(1, 1),
                        TextXAlignment = Enum.TextXAlignment.Center,
                        Font = T.FontBold,
                        TextColor3 = "$Sub",
                        ZIndex = 3,
                    })
                end
                local prop = mark:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
                local isOpen, hover = false, false
                local function paint()
                    Tween(b, { BackgroundColor3 = (hover or isOpen) and T.Hover or T.Element }, 0.1)
                    Tween(mark, { [prop] = isOpen and T.Accent or (hover and T.Text or T.Sub) }, 0.1)
                end
                b.MouseEnter:Connect(function()
                    hover = true
                    paint()
                end)
                b.MouseLeave:Connect(function()
                    hover = false
                    paint()
                end)
                pop.onToggle = function(v)
                    isOpen = v
                    hover = false
                    paint()
                end
                b.MouseButton1Click:Connect(function()
                    pop.toggle(b)
                end)
                NextUI:_AddPaint(paint, f)
                obj.Menu = pop.Menu
            end

            if o.Color ~= nil then
                local cs = type(o.Color) == "table" and o.Color
                    or { Default = typeof(o.Color) == "Color3" and o.Color or nil }
                local pop = inlinePopup(f, tonumber(cs.Width) or 260)
                local sw = button(cs.Default or T.Accent)
                local picker = pop.Menu:AddColorPicker({
                    TitleKey = not cs.Title and "ui.color" or nil,
                    Title = cs.Title or "Color",
                    Flag = cs.Flag,
                    Default = cs.Default,
                    DefaultAlpha = cs.DefaultAlpha,
                    Popup = false,
                    Rainbow = cs.Rainbow,
                    RainbowSpeed = cs.RainbowSpeed,
                    RainbowCallback = cs.RainbowCallback,
                    Callback = function(c, a)
                        sw.BackgroundColor3 = c
                        safe(cs.Callback, c, a)
                    end,
                })
                sw.BackgroundColor3 = picker:Get()
                sw.MouseButton1Click:Connect(function()
                    pop.toggle(sw)
                    if pop.open then
                        picker:Expand(true)
                    end
                end)
                obj.ColorPicker = picker
            end
        end

        local container = setmetatable({}, { __index = context })
        container.self = self
        container.getParent = getParent
        container.hgt = hgt
        container.row = row
        container.index = index
        container.head = head
        container.right = right
        container.register = register
        container.inlinePopup = inlinePopup
        container.inlineExtras = inlineExtras
        container.Elements = Elements
        require("controls.Title")(container)
        require("controls.Divider")(container)
        require("controls.ButtonGroup")(container)
        require("controls.Label")(container)
        require("controls.Paragraph")(container)
        require("controls.Button")(container)
        require("controls.Toggle")(container)
        require("controls.ToggleRow")(container)
        require("controls.Columns")(container)
        require("controls.Slider")(container)
        require("controls.NumberInput")(container)
        require("controls.Dropdown")(container)
        require("controls.Textbox")(container)
        require("controls.Keybind")(container)
        require("controls.ColorPicker")(container)
        require("controls.ColorPickerOld")(container)
        require("controls.RangeSlider")(container)
        require("controls.MultiSelect")(container)
        require("controls.Progress")(container)
        require("controls.Image")(container)
        require("controls.InfoGrid")(container)
        require("controls.SelectionList")(container)
        require("controls.Tabs")(container)
        require("controls.ConfigManager")(container)
        for name, constructor in pairs(self) do
            if name:sub(1, 3) == "Add" and type(constructor) == "function" then
                self[name] = function(target, options, ...)
                    return constructor(target, context.localizeOptions(options), ...)
                end
            end
        end
    end

    context.Elements = Elements
end
end

__modules["controls.Image"] = function(require)
-- Propósito: Construye el control Image.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local Badge = context.Badge
    local loadIcon = context.loadIcon
    local safe = context.safe
    local self = context.self
    local getParent = context.getParent
    local index = context.index
    function self:AddImage(o)
        local h = o.Height or 130
        local title = TC(o.Title or o.Name or "")
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, h),
            BackgroundColor3 = "$Element",
            ClipsDescendants = true,
            Parent = getParent(),
        }, { Corner(6), Stroke("Border", 0.3) })
        local scaleType = Enum.ScaleType.Crop
        if o.Fit == "Fit" then
            scaleType = Enum.ScaleType.Fit
        elseif o.Fit == "Stretch" then
            scaleType = Enum.ScaleType.Stretch
        end
        local img = New("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = "",
            ImageTransparency = 1,
            ScaleType = scaleType,
            ZIndex = 1,
            Parent = f,
        }, { Corner(6) })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 66),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = f,
        }, {
            Corner(6),
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(1, 0.2),
                }),
            }),
        })
        local titleL = Text(f, title, {
            Size = UDim2.new(1, -24, 0, 18),
            Font = T.FontBold,
            TextSize = 14,
            TextColor3 = Color3.new(1, 1, 1),
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 3,
        })
        local descL = Text(f, o.Description or "", {
            Size = UDim2.new(1, -24, 0, 14),
            TextSize = 11,
            TextColor3 = Color3.new(1, 1, 1),
            TextTransparency = 0.25,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 3,
        })
        local function layout()
            local hasDesc = descL.Text ~= ""
            titleL.Position = UDim2.new(0, 12, 1, hasDesc and -40 or -28)
            descL.Position = UDim2.new(0, 12, 1, -22)
            titleL.Visible = titleL.Text ~= ""
        end
        layout()
        index(title, o.Description, f)
        local badge = Badge(f, o.Badge, true)
        if badge then
            badge.Position = UDim2.fromOffset(10, 18)
            badge.ZIndex = 4
        end
        if o.Callback then
            local b = New(
                "TextButton",
                { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = f }
            )
            b.MouseEnter:Connect(function()
                Tween(img, { ImageTransparency = 0.15 })
            end)
            b.MouseLeave:Connect(function()
                Tween(img, { ImageTransparency = 0 })
            end)
            b.MouseButton1Click:Connect(function()
                safe(o.Callback)
            end)
        end
        local obj = {}
        local function setImage(v)
            if v == nil or v == "" then
                return
            end
            task.spawn(function()
                img.ImageTransparency = 1
                if loadIcon(img, v) then
                    Tween(img, { ImageTransparency = 0 }, 0.25)
                else
                    warn("[NextUI] Image could not be loaded: " .. tostring(v))
                end
            end)
        end
        setImage(o.Image)
        function obj:SetImage(v)
            setImage(v)
        end
        function obj:Set(t, d)
            if t ~= nil then
                titleL.Text = tostring(t)
            end
            if d ~= nil then
                descL.Text = tostring(d)
            end
            layout()
        end
        return obj
    end
end
end

__modules["controls.InfoGrid"] = function(require)
-- Propósito: Presenta imágenes y datos explícitos en tarjetas reutilizables, sin consultar datos del juego.
local InfoGridLayout = require("rendering.InfoGridLayout")
local createImageFallback = require("assets.ImageFallback")
local InfoCard = require("rendering.InfoCard")

return function(context)
    local nextUI = context.NextUI
    local New, Text, Icon = context.New, context.Text, context.Icon
    local Corner = context.Corner
    local bindImageFallback = createImageFallback(context)

    function context.self:AddInfoGrid(options)
        local fields = options.Fields
        local showImage = options.ShowImage ~= false
        assert(
            options.Columns == nil or options.Columns == 1 or options.Columns == 2,
            "InfoGrid Columns must be one or two"
        )
        assert(type(fields) == "table" and #fields > 0, "InfoGrid requires fields")
        local ids = {}
        for _, field in ipairs(fields) do
            assert(type(field.Id) == "string" and not ids[field.Id], "InfoGrid requires unique field IDs")
            ids[field.Id] = true
        end
        local root = New(options.Dimmable == true and "CanvasGroup" or "Frame", {
            Name = options.Name or "InfoGrid",
            Size = UDim2.new(1, 0, 0, 124),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local alive, busy = true, false
        local connections, records, byId = {}, {}, {}
        local function card(name)
            return InfoCard.create(context, root, name)
        end
        local photo, image, imageFallback
        if showImage then
            photo = card("ImageCard")
            image = New("ImageLabel", {
                Name = "Image",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                Image = "",
                Parent = photo,
            }, { Corner(6) })
            local placeholder = Icon(photo, options.PlaceholderIcon or "photo", 24, "Sub", {
                Name = "Placeholder",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
            })
            imageFallback = bindImageFallback(image, placeholder)
        end
        for _, field in ipairs(fields) do
            local frame = card(field.Id .. "Card")
            local iconBox = InfoCard.icon(context, frame, field.Icon)
            local label = InfoCard.caption(context, frame, "", field.Id .. "Label")
            local value = Text(frame, "", {
                Name = field.Id .. "Value",
                TextSize = 13,
                Font = field.Monospace and Enum.Font.Code or context.T.Font,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
                RichText = false,
            })
            local record = {
                frame = frame,
                icon = iconBox,
                label = label,
                value = value,
                title = context.optionText(field, "Title", field.Id),
                rawValue = field.Value,
            }
            table.insert(records, record)
            byId[field.Id] = record
        end
        local function layout()
            if not alive or busy then
                return
            end
            busy = true
            -- Nota: CanvasGroup recorta sus hijos; reserva un píxel para conservar los bordes completos.
            local inset = options.Dimmable == true and 1 or 0
            local width = root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - inset * 2
            local geometry =
                InfoGridLayout.compute(width, #records, nil, showImage, options.Columns, options.Compact == true)
            local textWidth = math.max(1, geometry.fieldWidth - 62)
            local height = options.Compact == true and 64 or 58
            for _, record in ipairs(records) do
                record.labelHeight = InfoCard.measure(context, record.label, textWidth)
                record.valueHeight = InfoCard.measure(context, record.value, textWidth)
                height = math.max(height, record.labelHeight + 4 + record.valueHeight + 20)
            end
            geometry =
                InfoGridLayout.compute(width, #records, height, showImage, options.Columns, options.Compact == true)
            if photo then
                photo.Position = UDim2.fromOffset(inset, inset)
                photo.Size = UDim2.fromOffset(geometry.photoWidth, geometry.photoHeight)
                image.Size = UDim2.fromOffset(geometry.imageSize, geometry.imageSize)
            end
            for index, record in ipairs(records) do
                record.frame.Position = UDim2.fromOffset(
                    inset + geometry.gridX + ((index - 1) % geometry.columns) * (geometry.fieldWidth + geometry.gap),
                    inset + geometry.gridY + math.floor((index - 1) / geometry.columns) * (height + geometry.gap)
                )
                record.frame.Size = UDim2.fromOffset(geometry.fieldWidth, height)
                record.icon.Position = UDim2.fromOffset(10, (height - 32) / 2)
                InfoCard.placeText(
                    record.label,
                    record.value,
                    textWidth,
                    height,
                    record.labelHeight,
                    record.valueHeight
                )
            end
            if root.Size.Y.Offset ~= geometry.height + inset * 2 then
                root.Size = UDim2.new(1, 0, 0, geometry.height + inset * 2)
            end
            busy = false
        end
        local function refresh()
            for _, record in ipairs(records) do
                record.label.Text = nextUI:ResolveText(record.title)
                record.value.Text = nextUI:ResolveText(record.rawValue == nil and "—" or record.rawValue)
            end
            layout()
        end
        local object = { Gui = root }
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(visible)
            setVisible(visible)
        end
        function object:Set(id, value)
            local record = byId[id]
            if not alive or not record then
                return false
            end
            record.rawValue = value
            refresh()
            return true
        end
        function object:SetFieldTitle(id, value)
            local record = byId[id]
            if not alive or not record then
                return false
            end
            record.title = value
            refresh()
            return true
        end
        function object:SetDimmed(value)
            if not alive or options.Dimmable ~= true then
                return false
            end
            root.GroupTransparency = value == true and 0.5 or 0
            return true
        end
        function object:SetValues(values)
            if not alive or type(values) ~= "table" then
                return false
            end
            for id in pairs(values) do
                if not byId[id] then
                    return false
                end
            end
            for id, value in pairs(values) do
                byId[id].rawValue = value
            end
            refresh()
            return true
        end
        function object:SetImage(source)
            return imageFallback and imageFallback:Set(source) or false
        end
        local function dispose()
            if not alive then
                return
            end
            alive = false
            if imageFallback then
                imageFallback:Destroy()
            end
            for _, connection in ipairs(connections) do
                connection:Disconnect()
            end
            table.clear(connections)
        end
        function object:Destroy()
            dispose()
            root:Destroy()
        end
        table.insert(connections, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
        table.insert(connections, root.Destroying:Connect(dispose))
        nextUI:BindLocalization(root, refresh)
        object:SetImage(options.Image)
        return object
    end
end
end

__modules["controls.Keybind"] = function(require)
-- Propósito: Construye el control Keybind.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local TC = context.TC
    local New = context.New
    local connect = context.connect
    local safe = context.safe
    local keyName = context.keyName
    local bindMatch = context.bindMatch
    local Keycap = context.Keycap
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddKeybind(o)
        local h = hgt(o)
        local f = row(h)
        local _, setTitle = head(f, o, 108, h)
        local mode = o.Mode or "Press"
        local key, listening, state = o.Default, false, false
        local cap = Keycap(f, { Position = UDim2.new(1, -4, 0, 20) })
        local btn = New(
            "TextButton",
            right(f, 100, 26, {
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 2,
            })
        )
        local function paint()
            cap.set(
                listening and (o.ListeningText or NextUI:Localize("keybindCapture", "Press a key...")) or keyName(key),
                listening
            )
        end
        local obj = {}
        local function cancelCapture()
            listening = false
            if NextUI._cancelKeyCapture == cancelCapture then
                NextUI._listening = false
                NextUI._cancelKeyCapture = nil
                NextUI._keyCaptureOwner = nil
            end
            if f.Parent then
                paint()
            end
        end
        function obj:SetTitle(title)
            setTitle(title)
        end
        function obj:SetListeningText(text)
            o.ListeningText = tostring(text or NextUI:Localize("keybindCapture", "Press a key..."))
            paint()
        end

        context.bindOption(f, o, "ListeningText", function(text)
            obj:SetListeningText(text)
        end)
        NextUI:BindLocalization(f, paint)
        function obj:Set(k, silent)
            if k == nil and o.Required then
                k = o.Default
            end
            if k ~= nil then
                if typeof(k) ~= "EnumItem" then
                    return false
                end
                local keyboard = k.EnumType == Enum.KeyCode and k ~= Enum.KeyCode.Unknown
                local mouse = not o.KeyboardOnly
                    and not o.MenuKey
                    and (k == Enum.UserInputType.MouseButton2 or k == Enum.UserInputType.MouseButton3)
                if not keyboard and not mouse then
                    return false
                end
            end
            key = k
            cancelCapture()
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, k)
            end
            if o.MenuKey then
                NextUI:SetMenuKey(k, o.KeepInsert)
            end
            if not silent then
                safe(o.ChangedCallback, key)
            end
            return true
        end
        function obj:Get()
            return key
        end
        function obj:GetState()
            return state
        end
        btn.MouseButton1Click:Connect(function()
            if listening then
                cancelCapture()
            else
                if NextUI._cancelKeyCapture then
                    NextUI._cancelKeyCapture()
                end
                listening = true
                NextUI._listening = true
                NextUI._cancelKeyCapture = cancelCapture
                NextUI._keyCaptureOwner = f
                paint()
            end
        end)
        f.Destroying:Connect(function()
            if listening then
                cancelCapture()
            end
        end)
        connect(UIS.InputBegan, function(i, gp)
            if listening then
                local t = i.UserInputType
                if t == Enum.UserInputType.Keyboard then
                    obj:Set(i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode or nil)
                elseif o.MenuKey then
                elseif
                    not o.KeyboardOnly
                    and (t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3)
                then
                    obj:Set(t)
                end
                return
            end
            if gp or o.MenuKey or obj:IsLocked() or not bindMatch(i, key) then
                return
            end
            if mode == "Hold" then
                state = true
                safe(o.Callback, true)
            elseif mode == "Toggle" then
                state = not state
                safe(o.Callback, state)
            else
                safe(o.Callback, key)
            end
        end, f)
        connect(UIS.InputEnded, function(i)
            if mode == "Hold" and state and bindMatch(i, key) then
                state = false
                safe(o.Callback, false)
            end
        end, f)
        NextUI:_AddPaint(paint, f)
        if not o.MenuKey and o.ShowInList ~= false then
            NextUI._keybinds = NextUI._keybinds or {}
            table.insert(NextUI._keybinds, {
                name = TC(o.Title or o.Name or ""),
                frame = f,
                key = function()
                    return key
                end,
                mode = function()
                    return mode
                end,
                state = function()
                    return state
                end,
            })
        end
        register(o.Flag, obj, key)
        paint()
        safe(o.ChangedCallback, key)
        if o.MenuKey then
            NextUI:SetMenuKey(key, o.KeepInsert)
        end
        lockable(f, o, obj)
        return obj
    end
end
end

__modules["controls.Label"] = function(require)
-- Propósito: Construye el control Label.
return function(context)
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddLabel(text)
        local current = text
        local l = Text(
            getParent(),
            context.NextUI:ResolveText(current),
            { Size = UDim2.new(1, 0, 0, 20), TextColor3 = "$Sub", TextSize = 12 }
        )
        context.NextUI:BindLocalization(l, function()
            l.Text = context.NextUI:ResolveText(current)
        end)
        return {
            Set = function(_, s)
                current = s
                l.Text = context.NextUI:ResolveText(current)
            end,
        }
    end
end
end

__modules["controls.MultiSelect"] = function(require)
-- Propósito: Construye el control MultiSelect.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local textWidth = context.textWidth
    local safe = context.safe
    local Scroller = context.Scroller
    local lockable = context.lockable
    local self = context.self
    local getParent = context.getParent
    local hgt = context.hgt
    local head = context.head
    local register = context.register
    function self:AddMultiSelect(o)
        local values = o.Values or {}
        local limit = o.Limit
        local base = hgt(o)
        local outer = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = getParent(),
        })
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = outer,
        }, { List(6) })
        local top = New("Frame", {
            Size = UDim2.new(1, 0, 0, base),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            LayoutOrder = 1,
            Parent = f,
        })
        head(top, o, 4, base)
        local box = New("Frame", {
            Size = UDim2.new(1, 0, 0, 36),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "$Element",
            LayoutOrder = 2,
            Parent = f,
        }, { Corner(5), Stroke("Border", 0.3), Pad(8, 5, 8, 5) })
        local boxBtn = New("TextButton", {
            Position = UDim2.fromOffset(-8, -5),
            Size = UDim2.new(1, 16, 1, 10),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 1,
            Parent = box,
        })
        local placeholder =
            Text(box, context.optionText(o, "Placeholder", NextUI:Message("ui.selectPlaceholder", "Select...")), {
                Size = UDim2.new(1, -24, 0, 26),
                TextColor3 = "$Sub",
                TextSize = 12,
                ZIndex = 2,
            })
        local arrow = Icon(box, "chevron-down", 12, "Sub", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 7),
            ZIndex = 2,
        })
        local chipHost = New("Frame", {
            Size = UDim2.new(1, -22, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 2,
            Parent = box,
        }, {
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                Wraps = true,
                SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        })
        local listWrap = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Visible = false,
            LayoutOrder = 3,
            Parent = f,
        })
        local list = New("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = "$Accent",
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Parent = listWrap,
        }, { List(2) })
        Scroller(list)

        local sel, items, chips, paintAll, fire = {}, {}, {}, nil, nil
        local open = false
        local function listH()
            return math.min(#values * 28, 140)
        end
        local function toggle(force)
            if force == nil then
                open = not open
            else
                open = force
            end
            Tween(arrow, { Rotation = open and 180 or 0 })
            if open then
                listWrap.Visible = true
                Tween(listWrap, { Size = UDim2.new(1, 0, 0, listH()) }, 0.18)
            else
                Tween(listWrap, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
                task.delay(0.18, function()
                    if not open then
                        listWrap.Visible = false
                    end
                end)
            end
            return open
        end
        NextUI._drops[f] = toggle

        local function count()
            local n = 0
            for _ in pairs(sel) do
                n = n + 1
            end
            return n
        end
        local function result()
            local t = {}
            for _, v in ipairs(values) do
                if sel[v] then
                    table.insert(t, v)
                end
            end
            return t
        end
        local function chip(v)
            local label = tostring(v)
            local w = math.min(math.ceil(textWidth(label, fs(11), T.Font)) + 34, 200)
            local slot =
                New("Frame", { Size = UDim2.fromOffset(w + 6, 26), BackgroundTransparency = 1, Parent = chipHost })
            local c = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(1, -6, 0, 22),
                BackgroundColor3 = "$Accent",
                BackgroundTransparency = 0.82,
                Parent = slot,
            }, {
                Corner(11),
                New(
                    "UIStroke",
                    { Color = "$Accent", Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
                ),
            })
            Text(c, label, {
                Position = UDim2.fromOffset(10, 0),
                Size = UDim2.new(1, -30, 1, 0),
                TextSize = 11,
                TextColor3 = "$Accent",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            Icon(c, "x", 10, "Accent", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
            New("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromOffset(24, 22),
                BackgroundTransparency = 1,
                Text = "",
                Parent = c,
            }).MouseButton1Click:Connect(function()
                sel[v] = nil
                paintAll()
                fire()
            end)
            return slot
        end
        paintAll = function()
            for _, c in ipairs(chips) do
                c:Destroy()
            end
            chips = {}
            for i, v in ipairs(values) do
                if sel[v] then
                    local c = chip(v)
                    c.LayoutOrder = i
                    table.insert(chips, c)
                end
            end
            placeholder.Visible = #chips == 0
            for v, it in pairs(items) do
                local on = sel[v] == true
                Tween(
                    it.btn,
                    { BackgroundColor3 = on and T.Hover or T.Element, TextColor3 = on and T.Accent or T.Text }
                )
                Tween(it.mark, { ImageTransparency = on and 0 or 1 })
            end
        end
        fire = function(silent)
            local r = result()
            if o.Flag then
                NextUI:SetFlag(o.Flag, r)
            end
            if not silent then
                safe(o.Callback, r)
            end
        end
        local function build()
            for _, it in pairs(items) do
                it.btn:Destroy()
            end
            items = {}
            for i, v in ipairs(values) do
                local b = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundColor3 = "$Element",
                    AutoButtonColor = false,
                    Text = "  " .. tostring(v),
                    Font = T.Font,
                    TextSize = 12,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = i,
                    Parent = list,
                }, { Corner(4) })
                local mark = Icon(b, "check", 14, "Accent", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    ImageTransparency = 1,
                })
                b.MouseButton1Click:Connect(function()
                    if sel[v] then
                        sel[v] = nil
                    else
                        if limit and count() >= limit then
                            return
                        end
                        sel[v] = true
                    end
                    paintAll()
                    fire()
                end)
                items[v] = { btn = b, mark = mark }
            end
        end

        local obj = {}
        function obj:Set(v, silent)
            sel = {}
            for _, x in ipairs(type(v) == "table" and v or {}) do
                sel[x] = true
            end
            paintAll()
            fire(silent)
        end
        function obj:Get()
            return result()
        end
        function obj:Refresh(newValues)
            values, sel = newValues or {}, {}
            build()
            paintAll()
            toggle(false)
            fire(true)
        end

        boxBtn.MouseButton1Click:Connect(function()
            NextUI._toggleDrop(f)
        end)
        NextUI:_AddPaint(paintAll, f)
        register(o.Flag, obj, {})
        build()
        if o.Default ~= nil then
            obj:Set(o.Default, true)
        else
            paintAll()
        end
        lockable(outer, o, obj, f)
        return obj
    end
end
end

__modules["controls.NumberInput"] = function(require)
-- Propósito: Construye el control NumberInput.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local connect = context.connect
    local isPress = context.isPress
    local safe = context.safe
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddNumberInput(o)
        local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
        local h = hgt(o)
        local f = row(h)
        head(f, o, 150, h)
        local frame =
            New("Frame", right(f, 132, 26, { BackgroundColor3 = "$Element" }), { Corner(4), Stroke("Border", 0.3) })
        local function stepper(text, pos)
            local b = New("TextButton", {
                Position = pos,
                Size = UDim2.fromOffset(26, 26),
                BackgroundTransparency = 1,
                Text = text,
                Font = T.FontBold,
                TextSize = 15,
                TextColor3 = "$Sub",
                AutoButtonColor = false,
                Parent = frame,
            })
            b.MouseEnter:Connect(function()
                Tween(b, { TextColor3 = T.Accent }, 0.1)
            end)
            b.MouseLeave:Connect(function()
                Tween(b, { TextColor3 = T.Sub }, 0.1)
            end)
            return b
        end
        local minus = stepper("-", UDim2.fromOffset(0, 0))
        local plus = stepper("+", UDim2.new(1, -26, 0, 0))
        local box = New("TextBox", {
            Position = UDim2.fromOffset(26, 0),
            Size = UDim2.new(1, -52, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            Font = T.Font,
            TextSize = 11,
            TextColor3 = "$Text",
            ClearTextOnFocus = false,
            ClipsDescendants = true,
            Parent = frame,
        })
        local obj, value, gen = { Gui = f }, min, 0
        function obj:Set(v, silent)
            v = math.clamp(math.floor((tonumber(v) or min) / inc + 0.5) * inc, min, max)
            v = math.floor(v * 10000 + 0.5) / 10000
            value = v
            box.Text = tostring(v) .. (o.Suffix or "")
            if o.Flag then
                NextUI:SetFlag(o.Flag, v)
            end
            if not silent then
                safe(o.Callback, v)
            end
        end
        function obj:Get()
            return value
        end
        local function stepSize()
            return inc * (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 10 or 1)
        end
        local function press(dir)
            if obj:IsLocked() then
                return
            end
            gen = gen + 1
            local my = gen
            obj:Set(value + dir * stepSize())
            task.spawn(function()
                task.wait(0.4)
                while gen == my and f.Parent do
                    obj:Set(value + dir * stepSize())
                    task.wait(0.06)
                end
            end)
        end
        minus.InputBegan:Connect(function(i)
            if isPress(i) then
                press(-1)
            end
        end)
        plus.InputBegan:Connect(function(i)
            if isPress(i) then
                press(1)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if isPress(i) then
                gen = gen + 1
            end
        end, f)
        box.Focused:Connect(function()
            box.Text = tostring(value)
        end)
        box.FocusLost:Connect(function()
            local n = tonumber((box.Text:gsub(",", "."):match("-?%d+%.?%d*")))
            if n then
                obj:Set(n)
            else
                obj:Set(value, true)
            end
        end)
        register(o.Flag, obj, min)
        obj:Set(o.Default or min, true)
        lockable(f, o, obj, nil, function(l)
            box.TextEditable = not l
        end)
        return obj
    end
end
end

__modules["controls.Paragraph"] = function(require)
-- Propósito: Construye el control Paragraph.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddParagraph(o)
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "$Element",
            Parent = getParent(),
        }, { Corner(5), Stroke("Border", 0.3), Pad(12, 10, 12, 12), List(4) })
        local title =
            Text(f, TC(context.optionText(o, "Title", "")), { Size = UDim2.new(1, 0, 0, 18), Font = T.FontBold })
        local body = Text(f, context.optionText(o, "Content", ""), {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            TextColor3 = "$Sub",
            TextSize = 12,
            TextYAlignment = Enum.TextYAlignment.Top,
        })
        return {
            Set = function(_, t, c)
                title.Text = t and TC(t) or title.Text
                body.Text = c or body.Text
            end,
        }
    end
end
end

__modules["controls.Primitives"] = function(require)
-- Propósito: Provee controles básicos, bloqueo y desplazamiento.
local Geometry = require("rendering.ScrollGeometry")
return function(context)
    local UIS = context.UIS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local T = context.T
    local resolveIcon = context.resolveIcon
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local textWidth = context.textWidth
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local hoverable = context.hoverable

    local function uiScaleOf(o)
        local s = 1
        while o do
            local u = o:FindFirstChildOfClass("UIScale")
            if u then
                s = s * u.Scale
            end
            o = o.Parent
        end
        return s
    end

    local function ensureScrollHook()
        if NextUI._scrollHooked then
            return
        end
        NextUI._scrollHooked = true
        connect(UIS.InputChanged, function(i)
            if not isMove(i) then
                return
            end
            local d = NextUI._scrollDrag
            if d then
                d.dragTo(i.Position.Y)
                return
            end
            if i.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            local pos = Vector2.new(i.Position.X, i.Position.Y)
            for idx = #NextUI._scrollers, 1, -1 do
                local s = NextUI._scrollers[idx]
                if not s.holder.Parent then
                    table.remove(NextUI._scrollers, idx)
                else
                    local over = s.thumb.Visible and hoverable(s.sf, pos, s.ignoreCovered) or false
                    if over ~= s.hover then
                        s.hover = over
                        s.refresh()
                    end
                end
            end
        end)
        connect(UIS.InputEnded, function(i)
            local d = NextUI._scrollDrag
            if d and isPress(i) then
                NextUI._scrollDrag = nil
                d.drag = false
                d.refresh()
            end
        end)
    end

    local function Scroller(sf, ignoreCovered)
        sf.ScrollBarThickness = 0
        local z = sf.ZIndex + 5
        local holder = New("Frame", {
            Name = "Scroller",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AnchorPoint = sf.AnchorPoint,
            Position = sf.Position,
            Size = sf.Size,
            Visible = sf.Visible,
            ZIndex = z,
            Parent = sf.Parent,
        })
        local thumb = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -Geometry.thumbInset, 0, 0),
            Size = UDim2.new(0, Geometry.thumbWidth, 0.2, 0),
            BackgroundColor3 = "$Accent",
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = z,
            Parent = holder,
        }, { Corner(2) })
        local s = {
            sf = sf,
            holder = holder,
            thumb = thumb,
            hover = false,
            thumbHover = false,
            drag = false,
            last = 0,
            token = 0,
            cur = 1,
            ignoreCovered = ignoreCovered,
        }

        local function metrics()
            local k = uiScaleOf(sf)
            return sf.AbsoluteWindowSize.Y / k, sf.AbsoluteCanvasSize.Y / k
        end

        function s.refresh()
            local win, canvas = metrics()
            local can = win > 0 and canvas > win + 1
            thumb.Visible = can
            if not can then
                return
            end
            local ratio = math.clamp(win / canvas, 0.08, 1)
            local frac = math.clamp(sf.CanvasPosition.Y / (canvas - win), 0, 1)
            thumb.Size = UDim2.new(0, Geometry.thumbWidth, ratio, 0)
            thumb.Position = UDim2.new(1, -Geometry.thumbInset, frac * (1 - ratio), 0)
            local shown = s.hover or s.drag or s.thumbHover or (os.clock() - s.last) < 0.9
            local target = 1
            if shown then
                target = (s.drag or s.thumbHover) and 0.1 or 0.45
            end
            if s.cur ~= target then
                s.cur = target
                Tween(thumb, { BackgroundTransparency = target }, 0.15)
            end
        end

        function s.dragTo(y)
            local win, canvas = metrics()
            local ratio = math.clamp(win / canvas, 0.08, 1)
            local free = holder.AbsoluteSize.Y * (1 - ratio)
            if free <= 0 or canvas <= win then
                return
            end
            local v = s.startPos + (y - s.startY) / free * (canvas - win)
            sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, math.clamp(v, 0, canvas - win))
        end

        thumb.InputBegan:Connect(function(i)
            if isPress(i) then
                s.drag, s.startY, s.startPos = true, i.Position.Y, sf.CanvasPosition.Y
                NextUI._scrollDrag = s
                s.refresh()
            end
        end)
        thumb.MouseEnter:Connect(function()
            s.thumbHover = true
            s.refresh()
        end)
        thumb.MouseLeave:Connect(function()
            s.thumbHover = false
            s.refresh()
        end)

        sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            s.last = os.clock()
            s.token = s.token + 1
            local mine = s.token
            s.refresh()
            task.delay(1, function()
                if s.token == mine then
                    s.refresh()
                end
            end)
        end)
        sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(s.refresh)
        sf:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(s.refresh)
        for _, prop in ipairs({ "Position", "Size", "AnchorPoint", "Visible" }) do
            sf:GetPropertyChangedSignal(prop):Connect(function()
                holder[prop] = sf[prop]
            end)
        end

        table.insert(NextUI._scrollers, s)
        ensureScrollHook()
        task.defer(s.refresh)
        return s
    end

    local function Spinner(parent, size, props)
        local ring = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            Visible = false,
            Parent = parent,
        }, { Corner(math.ceil(size / 2)) })
        for k, v in pairs(props or {}) do
            ring[k] = v
        end
        local st = New(
            "UIStroke",
            { Color = "$Accent", Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ring }
        )
        local grad = New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.5, 0.4),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = st,
        })
        local conn
        local function spin(on)
            ring.Visible = on and true or false
            if on and not conn then
                conn = RunService.RenderStepped:Connect(function(dt)
                    grad.Rotation = (grad.Rotation + 420 * dt) % 360
                end)
                table.insert(NextUI._conns, conn)
            elseif not on and conn then
                conn:Disconnect()
                conn = nil
            end
        end
        return ring, spin
    end

    local function Keycap(parent, props)
        local st = Stroke("Border", 0.2)
        local frame = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Size = UDim2.fromOffset(28, 22),
            BackgroundColor3 = "$Element",
            Parent = parent,
        }, { Corner(5), st })
        for k, v in pairs(props or {}) do
            frame[k] = v
        end
        local label = Text(frame, "", {
            Size = UDim2.fromScale(1, 1),
            Font = T.FontBold,
            TextSize = 11,
            TextColor3 = "$Sub",
            TextXAlignment = Enum.TextXAlignment.Center,
        })
        local pulse = 0
        local api = { Frame = frame }
        function api.set(text, listening)
            pulse = pulse + 1
            local mine = pulse
            label.Text = text
            local w = math.max(28, math.ceil(textWidth(text, fs(11), T.FontBold)) + 18)
            Tween(frame, { Size = UDim2.fromOffset(w, 22) }, 0.12)
            Tween(st, { Color = listening and T.Accent or T.Border, Transparency = listening and 0 or 0.2 })
            Tween(label, { TextColor3 = listening and T.Accent or T.Sub, TextTransparency = 0 }, 0.1)
            if listening then
                task.spawn(function()
                    local dim = true
                    while pulse == mine and frame.Parent do
                        Tween(label, { TextTransparency = dim and 0.6 or 0 }, 0.5)
                        dim = not dim
                        task.wait(0.5)
                    end
                end)
            end
        end
        return api
    end

    local function lockable(host, o, obj, dropKey, onChange)
        local locked = false
        local shield = New("TextButton", {
            Name = "Locked",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = "$Card",
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            Active = true,
            Visible = false,
            ZIndex = 9,
            Parent = host,
        }, { Corner(5) })

        local reason = { label = shield, text = tostring(o.LockedReason or ""), cut = true, needVisible = true }
        table.insert(NextUI._tips, reason)
        function obj:SetLockedReason(text)
            reason.text = text ~= nil and tostring(text) or ""
        end

        function obj:SetLocked(v, why)
            if why ~= nil then
                reason.text = tostring(why)
            end
            locked = v and true or false
            if locked then
                local d = NextUI._drops[dropKey or host]
                if d then
                    pcall(d, false)
                end
                shield.Visible = true
                Tween(shield, { BackgroundTransparency = 0.45 }, 0.15)
            else
                shield.Visible = false
                shield.BackgroundTransparency = 1
            end
            if onChange then
                onChange(locked)
            end
        end
        function obj:IsLocked()
            return locked
        end
        if o.Locked == true then
            obj:SetLocked(true)
        end
    end

    function NextUI._toggleDrop(frame)
        for f, fn in pairs(NextUI._drops) do
            if f == frame then
                fn()
            else
                fn(false)
            end
        end
    end

    local function makeDrop(f, h, bodyH)
        local open = false
        local function set(force)
            if force == nil then
                open = not open
            else
                open = force
            end
            Tween(f, { Size = UDim2.new(1, 0, 0, open and (h + bodyH()) or h) }, 0.18)
            return open
        end
        NextUI._drops[f] = set
        return set
    end

    local function Switch(props)
        local st = Stroke("Border", 0.4)
        local sw = New("Frame", props, { Corner(10), st })
        local knob = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Parent = sw,
        }, { Corner(7) })
        return function(on)
            Tween(sw, { BackgroundColor3 = on and T.Accent or T.Off })
            Tween(knob, { BackgroundColor3 = on and T.OnAccent or Color3.new(1, 1, 1) })
            Tween(st, { Color = on and T.Accent or T.Border })
            Tween(knob, { Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) })
        end,
            sw
    end

    local function Checkbox(props)
        local st = Stroke("Sub", 0.5)
        local box = New("Frame", props, { Corner(4), st })
        local mark = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            Image = resolveIcon("check") or "",
            ImageColor3 = "$OnAccent",
            ImageTransparency = 1,
            Parent = box,
        })
        return function(on)
            Tween(box, { BackgroundColor3 = on and T.Accent or T.Card })
            Tween(st, { Transparency = on and 1 or 0.5 })
            Tween(mark, { ImageTransparency = on and 0 or 1 })
        end,
            box
    end

    context.uiScaleOf = uiScaleOf
    context.ensureScrollHook = ensureScrollHook
    context.Scroller = Scroller
    context.Spinner = Spinner
    context.Keycap = Keycap
    context.lockable = lockable
    context.makeDrop = makeDrop
    context.Switch = Switch
    context.Checkbox = Checkbox
end
end

__modules["controls.Progress"] = function(require)
-- Propósito: Construye el control Progress.
return function(context)
    local NextUI = context.NextUI
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local safe = context.safe
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddProgress(o)
        local min, max = o.Min or 0, o.Max or 100
        local base = hgt(o)
        local f = row(base + 20)
        head(f, o, 74, base)
        local val = Text(
            f,
            "",
            right(f, 66, 20, {
                TextSize = 11,
                TextColor3 = "$Sub",
                TextXAlignment = Enum.TextXAlignment.Right,
            })
        )
        local bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(4, base + 6),
            Size = UDim2.new(1, -8, 0, 8),
            BackgroundColor3 = "$Off",
            ClipsDescendants = true,
            Parent = f,
        }, { Corner(4), Stroke("Border", 0.3) })
        local fill = New("Frame", {
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = o.Color or "$Accent",
            BorderSizePixel = 0,
            Parent = bar,
        }, { Corner(4) })
        local obj, value = {}, min
        function obj:Set(v, silent)
            value = math.clamp(tonumber(v) or min, min, max)
            local a = (max == min) and 0 or (value - min) / (max - min)
            Tween(fill, { Size = UDim2.fromScale(a, 1) }, o.Smooth == false and 0 or 0.3)
            if o.Suffix then
                val.Text = tostring(math.floor(value * 100 + 0.5) / 100) .. o.Suffix
            else
                val.Text = tostring(math.floor(a * 100 + 0.5)) .. "%"
            end
            if o.Flag then
                NextUI:SetFlag(o.Flag, value)
            end
            if not silent then
                safe(o.Callback, value)
            end
        end
        function obj:Get()
            return value
        end
        register(o.Flag, obj, min)
        obj:Set(o.Default or o.Value or min, true)
        return obj
    end
end
end

__modules["controls.RangeSlider"] = function(require)
-- Propósito: Construye el control RangeSlider.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Text = context.Text
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddRangeSlider(o)
        local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
        local base = hgt(o)
        local f = row(base + 22)
        head(f, o, 124, base)
        local suffix = o.Suffix or ""
        local val = Text(
            f,
            "",
            right(f, 112, 20, {
                TextSize = 11,
                TextColor3 = "$Sub",
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
        )
        local bar = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(8, base + 8),
            Size = UDim2.new(1, -16, 0, 6),
            BackgroundColor3 = "$Off",
            Parent = f,
        }, { Corner(3), Stroke("Border", 0.3) })
        local fill = New("Frame", { BackgroundColor3 = "$Accent", BorderSizePixel = 0, Parent = bar }, { Corner(3) })
        local function knob()
            return New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 3,
                Parent = bar,
            }, {
                Corner(7),
                New("UIStroke", { Color = "$Accent", Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
            })
        end
        local kLo, kHi = knob(), knob()
        local obj, lo, hi, dragging = {}, min, max, nil

        local function snap(v)
            v = math.clamp(math.floor(v / inc + 0.5) * inc, min, max)
            return math.floor(v * 10000 + 0.5) / 10000
        end
        local function paint()
            local span = (max == min) and 1 or (max - min)
            local a, b = (lo - min) / span, (hi - min) / span
            Tween(fill, { Position = UDim2.fromScale(a, 0), Size = UDim2.fromScale(b - a, 1) }, 0.06)
            Tween(kLo, { Position = UDim2.new(a, 0, 0.5, 0) }, 0.06)
            Tween(kHi, { Position = UDim2.new(b, 0, 0.5, 0) }, 0.06)
            val.Text = tostring(lo) .. suffix .. " to " .. tostring(hi) .. suffix
        end
        local function apply(a, b, silent)
            a, b = snap(tonumber(a) or min), snap(tonumber(b) or max)
            if a > b then
                a, b = b, a
            end
            lo, hi = a, b
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, { lo, hi })
            end
            if not silent then
                safe(o.Callback, lo, hi)
            end
        end
        function obj:Set(v, silent)
            if type(v) == "table" then
                apply(v[1] or v.Min, v[2] or v.Max, silent)
            end
        end
        function obj:SetRange(a, b, silent)
            apply(a, b, silent)
        end
        function obj:SetMin(v, silent)
            apply(math.min(tonumber(v) or min, hi), hi, silent)
        end
        function obj:SetMax(v, silent)
            apply(lo, math.max(tonumber(v) or max, lo), silent)
        end
        function obj:Get()
            return lo, hi
        end

        local function valueAt(x)
            local w = math.max(bar.AbsoluteSize.X, 1)
            return min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
        end
        local function drag(x)
            local v = snap(valueAt(x))
            if dragging == "lo" then
                apply(math.min(v, hi), hi)
            else
                apply(lo, math.max(v, lo))
            end
        end
        local function grow(k, big)
            Tween(k, { Size = UDim2.fromOffset(big and 17 or 14, big and 17 or 14) }, 0.08)
        end

        local hit = New("TextButton", {
            Position = UDim2.fromOffset(0, base - 4),
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            Text = "",
            Parent = f,
        })
        hit.InputBegan:Connect(function(i)
            if not isPress(i) then
                return
            end
            local v = valueAt(i.Position.X)
            if lo == hi then
                dragging = (v < lo or (v <= lo and lo >= max)) and "lo" or "hi"
            else
                dragging = math.abs(v - lo) <= math.abs(v - hi) and "lo" or "hi"
            end
            grow(dragging == "lo" and kLo or kHi, true)
            drag(i.Position.X)
        end)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                drag(i.Position.X)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = nil
                grow(kLo, false)
                grow(kHi, false)
            end
        end)

        local d = o.Default
        local defLo = (type(d) == "table" and (d[1] or d.Min)) or o.DefaultMin or min
        local defHi = (type(d) == "table" and (d[2] or d.Max)) or o.DefaultMax or max
        hit.MouseButton2Click:Connect(function()
            apply(defLo, defHi)
        end)
        register(o.Flag, obj, { defLo, defHi })
        apply(defLo, defHi, true)
        lockable(f, o, obj)
        return obj
    end
end
end

__modules["controls.SelectionList"] = function(require)
-- Propósito: Ofrece selección visual y prioridades editables sin conocer políticas de la aplicación.
local SelectionCard = require("rendering.SelectionCard")
local InfoCard = require("rendering.InfoCard")
local Geometry = require("rendering.ScrollGeometry")
return function(context)
    local ui, New = context.NextUI, context.New
    local function create(options, priority)
        assert(
            options.DetailsPosition == nil or options.DetailsPosition == "Above" or options.DetailsPosition == "Below",
            "DetailsPosition must be Above or Below"
        )
        local root = New("Frame", {
            Name = priority and "PriorityList" or "ChoiceCards",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local tiles = not priority and options.Layout == "Tiles"
        local imageAspectRatio = tiles and options.ImageAspectRatio
        if imageAspectRatio then
            assert(
                type(imageAspectRatio) == "number" and imageAspectRatio > 0 and imageAspectRatio < math.huge,
                "ImageAspectRatio must be a positive finite number"
            )
        end
        local compact = options.Compact == true and not tiles
        local fixedColumns = not priority and options.Columns
        if fixedColumns then
            assert(
                type(fixedColumns) == "number" and fixedColumns >= 1 and fixedColumns <= 6 and fixedColumns % 1 == 0,
                "Columns must be an integer between one and six"
            )
        end
        local height = tiles and 136 or compact and 48 or 80
        local items, byId, rows = {}, {}, {}
        local selected, preferences = "", { order = {}, excluded = {} }
        local displayOrder
        local reorderable = options.Reorderable ~= false
        local object, alive, busy = { Gui = root }, true, false
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(visible)
            setVisible(visible)
        end
        local function normalize(value)
            value = type(value) == "table" and value or {}
            local result, known = { order = {}, excluded = {} }, {}
            for _, id in ipairs(type(value.order) == "table" and value.order or {}) do
                if type(id) == "string" and not known[id] then
                    table.insert(result.order, id)
                    known[id] = true
                end
            end
            for _, item in ipairs(items) do
                if not known[item.Id] then
                    table.insert(result.order, item.Id)
                    known[item.Id] = true
                end
            end
            for id, excluded in pairs(type(value.excluded) == "table" and value.excluded or {}) do
                if type(id) == "string" and excluded == true then
                    result.excluded[id] = true
                end
            end
            return result
        end
        function object:Get()
            return priority and { order = table.clone(preferences.order), excluded = table.clone(preferences.excluded) }
                or selected
        end
        local function fire(silent)
            if options.Flag then
                ui:SetFlag(options.Flag, object:Get())
            end
            if not silent and not ui._applyingConfig then
                context.safe(options.Callback, object:Get())
            end
        end
        local function layout()
            if not alive or busy then
                return
            end
            busy = true
            local order = priority and (displayOrder or preferences.order) or {}
            if not priority then
                for _, item in ipairs(items) do
                    table.insert(order, item.Id)
                end
            end
            local count = 0
            for _, id in ipairs(order) do
                if byId[id] then
                    count += 1
                end
            end
            local width = root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01)
            local columns = priority and 1
                or fixedColumns and math.max(1, math.min(count, fixedColumns))
                or compact and 1
                or math.max(1, math.min(count, 3, math.floor((width + 8) / 172)))
            local rowHeight = height
            local index = 0
            for _, id in ipairs(order) do
                local item, record = byId[id], rows[id]
                if item and record then
                    index += 1
                    local excluded = preferences.excluded[id] == true
                    record.card.Label.Text = ui:ResolveText(context.optionText(item, "Title", id))
                    record.caption.Text = priority
                            and (excluded and ui:Localize("excluded", "Excluded") or tostring(index))
                        or ui:ResolveText(context.optionText(item, "Details", ""))
                    if priority and options.ShowDetails then
                        local details = ui:ResolveText(context.optionText(item, "Details", ""))
                        if details ~= "" then
                            record.caption.Text ..= " · " .. details
                        end
                    end
                    record.card.Label.TextColor3 = excluded and priority and context.T.Sub or context.T.Text
                    record.card:SetImage(item.Image)
                    record.card:SetBadge(item.Badge)
                    record.card:SetSelected(not priority and (selected == id or item.Highlighted == true))
                    record.card:SetDimmed(item.Dimmed == true)
                    if record.mark then
                        record.mark.ImageTransparency = excluded and 1 or 0
                    end
                    local x, cellWidth = Geometry.cell(width, index, columns)
                    if not priority and index == count and (count - 1) % columns == 0 then
                        cellWidth = width
                    end
                    record.layout = { index = index, x = x, width = cellWidth }
                    if tiles then
                        rowHeight = math.max(rowHeight, record.card:MinimumHeight(cellWidth))
                    end
                end
            end
            local stride = rowHeight + Geometry.gap
            for _, record in pairs(rows) do
                local geometry = record.layout
                if geometry then
                    record.card.Gui.Position =
                        UDim2.fromOffset(geometry.x, math.floor((geometry.index - 1) / columns) * stride)
                    record.card.Gui.Size = UDim2.fromOffset(geometry.width, rowHeight)
                    record.card:Layout()
                end
            end
            root.Size = UDim2.new(1, 0, 0, math.max(0, math.ceil(count / columns) * stride - 8))
            root.Visible = count > 0
            busy = false
        end
        function object:Set(value, silent)
            if not alive then
                return false
            end
            if priority then
                preferences = normalize(value)
            else
                selected = type(value) == "string" and value or ""
            end
            layout()
            fire(silent)
        end
        function object:SetDisplayOrder(value)
            if not alive or not priority then
                return false
            end
            if value == nil then
                displayOrder = nil
            else
                local nextOrder, seen = {}, {}
                for _, id in ipairs(value) do
                    if type(id) == "string" and byId[id] and not seen[id] then
                        table.insert(nextOrder, id)
                        seen[id] = true
                    end
                end
                for _, id in ipairs(preferences.order) do
                    if byId[id] and not seen[id] then
                        table.insert(nextOrder, id)
                        seen[id] = true
                    end
                end
                displayOrder = nextOrder
            end
            layout()
            return true
        end
        local function button(record, id, name, offset, icon, callback)
            local control = New("TextButton", {
                Name = name,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -offset, 0.5, 0),
                Size = UDim2.fromOffset(26, 26),
                BackgroundColor3 = "$Hover",
                Text = "",
                AutoButtonColor = false,
                Parent = record.card.Gui,
            }, { context.Corner(4) })
            local mark = context.Icon(
                control,
                icon,
                14,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
            )
            if name == "MoveUp" then
                mark.Rotation = 180
            end
            control.MouseButton1Click:Connect(function()
                if not options.ReadOnly and not object:IsLocked() and byId[id] then
                    callback()
                end
            end)
            return mark
        end
        function object:SetItems(value)
            if not alive then
                return false
            end
            local nextItems, nextById = {}, {}
            for _, item in ipairs(value or {}) do
                assert(
                    type(item.Id) == "string" and item.Id ~= "" and not nextById[item.Id],
                    "Selection lists require unique IDs"
                )
                table.insert(nextItems, item)
                nextById[item.Id] = item
                local id = item.Id
                if not rows[id] then
                    local caption = InfoCard.caption(context, root, "", "SelectionDetails")
                    local record = {
                        caption = caption,
                        card = SelectionCard.create(
                            context,
                            root,
                            options.PlaceholderIcon,
                            caption,
                            priority and (reorderable and 112 or 48) or 10,
                            compact,
                            tiles,
                            imageAspectRatio,
                            options.DetailsPosition
                        ),
                    }
                    rows[id] = record
                    if priority then
                        local function move(delta)
                            local nextValue = object:Get()
                            local index = table.find(nextValue.order, id)
                            if index and index + delta >= 1 and index + delta <= #nextValue.order then
                                table.remove(nextValue.order, index)
                                table.insert(nextValue.order, index + delta, id)
                                object:Set(nextValue)
                            end
                        end
                        if reorderable then
                            button(record, id, "MoveUp", 74, "chevron-down", function()
                                move(-1)
                            end)
                            button(record, id, "MoveDown", 42, "chevron-down", function()
                                move(1)
                            end)
                        end
                        record.mark = button(record, id, "Include", 10, "check", function()
                            local nextValue = object:Get()
                            nextValue.excluded[id] = not nextValue.excluded[id] or nil
                            object:Set(nextValue)
                        end)
                    else
                        local select = New("TextButton", {
                            Name = "Select",
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            Parent = record.card.Gui,
                        })
                        select.MouseButton1Click:Connect(function()
                            if not options.ReadOnly and not object:IsLocked() and byId[id] and not byId[id].Locked then
                                object:Set(id)
                            end
                        end)
                    end
                end
            end
            for id, record in pairs(rows) do
                if not nextById[id] then
                    record.card.Gui:Destroy()
                    rows[id] = nil
                end
            end
            items, byId = nextItems, nextById
            if priority then
                local previous = table.concat(preferences.order, "\0")
                preferences = normalize(preferences)
                if previous ~= table.concat(preferences.order, "\0") then
                    fire(true)
                end
            end
            layout()
        end
        context.lockable(root, options, object)
        object:SetItems(options.Items)
        context.register(options.Flag, object, options.Default)
        object:Set(options.Default, true)
        local resize = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
        root.Destroying:Connect(function()
            alive = false
            resize:Disconnect()
        end)
        ui:BindLocalization(root, layout)
        ui:_AddPaint(layout, root)
        function object:Destroy()
            root:Destroy()
        end
        return object
    end
    function context.self:AddChoiceCards(options)
        return create(options, false)
    end
    function context.self:AddPriorityList(options)
        return create(options, true)
    end
end
end

__modules["controls.Slider"] = function(require)
-- Propósito: Construye el control Slider.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local lockable = context.lockable
    local Switch = context.Switch
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddSlider(o)
        local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
        local h = hgt(o)
        local f = row(h)
        local hasToggle = o.Toggle == true

        local barW = math.max(30, tonumber(o.BarWidth) or (hasToggle and 52 or 96))
        local barX = hasToggle and 48 or 4
        head(f, o, barX + barW + 14 + 44 + 8, h)

        local val = New(
            "TextBox",
            right(f, 44, 20, {
                Position = UDim2.new(1, -(barX + barW + 14), 0, 20),
                BackgroundTransparency = 1,
                Text = "",
                Font = T.Font,
                TextSize = 11,
                TextColor3 = "$Sub",
                TextXAlignment = Enum.TextXAlignment.Right,
                ClearTextOnFocus = false,
                ClipsDescendants = true,
            })
        )
        local bar = New(
            "Frame",
            right(f, barW, 8, { BackgroundColor3 = "$Off", Position = UDim2.new(1, -barX, 0, 20) }),
            { Corner(4), Stroke("Border", 0.3) }
        )
        local fill = New(
            "Frame",
            { Size = UDim2.fromScale(0, 1), BackgroundColor3 = "$Accent", BorderSizePixel = 0, Parent = bar },
            { Corner(4) }
        )
        local obj, value, dragging = {}, min, false
        function obj:Set(v, silent)
            v = math.clamp(math.floor(v / inc + 0.5) * inc, min, max)
            v = math.floor(v * 10000 + 0.5) / 10000
            value = v
            local a = (max == min) and 0 or (v - min) / (max - min)
            Tween(fill, { Size = UDim2.fromScale(a, 1) }, 0.06)
            val.Text = tostring(v) .. (o.Suffix or "")
            if o.Flag then
                NextUI:SetFlag(o.Flag, v)
            end
            if not silent then
                safe(o.Callback, v)
            end
        end
        function obj:Get()
            return value
        end

        local toggled = o.ToggleDefault == true
        local paintSw
        local function paintToggle()
            if not hasToggle then
                return
            end
            paintSw(toggled)
            Tween(fill, { BackgroundTransparency = toggled and 0 or 0.65 })
            Tween(val, { TextTransparency = toggled and 0 or 0.4 })
        end
        local tflag = o.ToggleFlag or (o.Flag and (o.Flag .. "_enabled"))
        function obj:SetToggle(v, silent)
            toggled = v and true or false
            paintToggle()
            if tflag then
                NextUI:SetFlag(tflag, toggled)
            end
            if not silent then
                safe(o.ToggleCallback, toggled)
            end
        end
        function obj:GetToggle()
            return toggled
        end
        if hasToggle then
            paintSw = Switch(right(f, 34, 18, { BackgroundColor3 = "$Off" }))
            New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -2, 0, 20),
                Size = UDim2.fromOffset(42, 28),
                BackgroundTransparency = 1,
                Text = "",
                Parent = f,
            }).MouseButton1Click:Connect(function()
                obj:SetToggle(not toggled)
            end)
            NextUI:_AddPaint(paintToggle, f)
            if tflag then
                register(tflag, {
                    Set = function(_, v, silent)
                        obj:SetToggle(v, silent)
                    end,
                    Get = function()
                        return toggled
                    end,
                }, toggled)
            end
        end

        local fineF = o.FineFactor or 0.1
        local fine, anchorX, anchorV = false, 0, 0
        local function fromMouse(x)
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl) then
                if not fine then
                    fine, anchorX, anchorV = true, x, value
                end
                obj:Set(anchorV + (x - anchorX) / bar.AbsoluteSize.X * (max - min) * fineF)
            else
                fine = false
                obj:Set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
            end
        end
        local resetTo = o.Default or min
        local hit = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -(barX - 2), 0, 20),
            Size = UDim2.fromOffset(barW + 12, 28),
            BackgroundTransparency = 1,
            Text = "",
            Parent = f,
        })
        hit.InputBegan:Connect(function(i)
            if isPress(i) then
                dragging, fine = true, false
                fromMouse(i.Position.X)
            end
        end)

        hit.MouseButton2Click:Connect(function()
            obj:Set(resetTo)
        end)
        val.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton2 then
                val:ReleaseFocus()
                obj:Set(resetTo)
            end
        end)
        val.Focused:Connect(function()
            val.Text = tostring(value)
            Tween(val, { TextColor3 = T.Text }, 0.1)
            task.defer(function()
                val.SelectionStart = 1
                val.CursorPosition = #val.Text + 1
            end)
        end)
        val.FocusLost:Connect(function()
            Tween(val, { TextColor3 = T.Sub }, 0.1)
            local n = tonumber(val.Text:gsub(",", "."):match("-?%d+%.?%d*"))
            if n then
                obj:Set(n)
            else
                obj:Set(value, true)
            end
        end)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                fromMouse(i.Position.X)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if isPress(i) then
                dragging = false
            end
        end)
        register(o.Flag, obj, min)
        obj:Set(o.Default or min, true)
        obj:SetToggle(toggled, true)
        lockable(f, o, obj, nil, function(l)
            val.TextEditable = not l
        end)
        return obj
    end
end
end

__modules["controls.Tabs"] = function(require)
-- Propósito: Construye el control Tabs.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    local Elements = context.Elements
    function self:AddTabs(o)
        local names, opts = {}, {}
        if type(o) == "table" then
            if o.Tabs then
                names, opts = o.Tabs, o
            elseif o[1] then
                names = o
            else
                opts = o
            end
        end
        local ctx = self._ctx
        local holder = New("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = getParent(),
        }, { List(8) })
        local bar = New("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = "$Element",
            LayoutOrder = 1,
            Parent = holder,
        }, { Corner(6), Stroke("Border", 0.3), Pad(3, 3, 3, 3) })
        local slider = New(
            "Frame",
            { BackgroundColor3 = "$Hover", BorderSizePixel = 0, ZIndex = 1, Parent = bar },
            { Corner(4) }
        )
        local buttons = New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 2,
            Parent = bar,
        }, {
            New(
                "UIListLayout",
                { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }
            ),
        })

        local tabs = { Pages = {}, _list = {}, _by = {} }
        local current
        local function choose(t, instant)
            if not t then
                return
            end
            NextUI._toggleDrop(nil)
            current = t
            for _, x in ipairs(tabs._list) do
                x.page.Visible = x == t
                Tween(x.label, { TextColor3 = x == t and T.Accent or T.Sub })
            end
            Tween(slider, { Position = UDim2.new((t.index - 1) / #tabs._list, 0, 0, 0) }, instant and 0 or 0.18)
        end
        local function relayout()
            local n = #tabs._list
            for _, t in ipairs(tabs._list) do
                t.button.Size = UDim2.new(1 / n, 0, 1, 0)
            end
            slider.Size = UDim2.new(1 / n, 0, 1, 0)
            if current then
                slider.Position = UDim2.new((current.index - 1) / n, 0, 0, 0)
            end
        end
        NextUI:_AddPaint(function()
            for _, t in ipairs(tabs._list) do
                t.label.TextColor3 = t == current and T.Accent or T.Sub
            end
        end, bar)

        function tabs:AddTab(name)
            name = tostring(name)
            local page = {}
            local btn = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = #tabs._list + 1,
                Parent = buttons,
            })
            local label = Text(btn, TC(name), {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextSize = 12,
                Font = T.FontBold,
                TextColor3 = T.Sub,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local pf = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = false,
                LayoutOrder = 2,
                Parent = holder,
            }, { List(6) })
            local t = { button = btn, label = label, page = pf, index = #tabs._list + 1, name = name }
            if ctx then
                page._ctx = {
                    win = ctx.win,
                    tab = ctx.tab,
                    tabName = ctx.tabName,
                    section = (ctx.section and (ctx.section .. " > ") or "") .. name,
                    reveal = function()
                        local changed = ctx.reveal and ctx.reveal()
                        choose(t)
                        return changed
                    end,
                }
            end
            page.Frame = pf
            Elements(page, function()
                return pf
            end)
            table.insert(tabs._list, t)
            tabs._by[name] = t
            tabs.Pages[name] = page
            btn.MouseButton1Click:Connect(function()
                choose(t)
            end)
            relayout()
            if not current or opts.Default == name then
                choose(t, true)
            end
            return page
        end

        function tabs:Select(x)
            choose(type(x) == "number" and tabs._list[x] or tabs._by[x])
        end
        function tabs:Get()
            return current and current.name or nil
        end

        for _, n in ipairs(names) do
            tabs:AddTab(n)
        end
        return tabs
    end
end
end

__modules["controls.Textbox"] = function(require)
-- Propósito: Construye el control Textbox.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Tween = context.Tween
    local safe = context.safe
    local lockable = context.lockable
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    function self:AddTextbox(o)
        local h = hgt(o)
        local f = row(h)
        head(f, o, 126, h)

        local st = Stroke("Border", 0.3)
        local frame = New("Frame", right(f, 112, 26, { BackgroundColor3 = "$Element" }), { Corner(4), st })
        local box = New("TextBox", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 1, 0),
            BackgroundTransparency = 1,
            Text = o.Default or "",
            PlaceholderText = context.optionText(o, "Placeholder", NextUI:Message("ui.typeHere", "Type here")),
            PlaceholderColor3 = "$Sub",
            TextColor3 = "$Text",
            Font = T.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ClipsDescendants = true,
            TextWrapped = false,
            Parent = frame,
        })
        box.Focused:Connect(function()
            Tween(st, { Color = T.Accent, Transparency = 0 })
        end)
        box.FocusLost:Connect(function(enter)
            Tween(st, { Color = T.Border, Transparency = 0.3 })
            if o.Numeric then
                box.Text = tostring(tonumber(box.Text) or "")
            end
            if o.Flag then
                NextUI:SetFlag(o.Flag, box.Text)
            end
            if o.Finished == false or enter then
                safe(o.Callback, box.Text, enter)
            end
        end)
        local obj = {}
        function obj:Set(s)
            box.Text = s
            if o.Flag then
                NextUI:SetFlag(o.Flag, s)
            end
        end
        function obj:Get()
            return box.Text
        end
        register(o.Flag, obj, box.Text)
        lockable(f, o, obj, nil, function(l)
            box.TextEditable = not l
        end)
        return obj
    end
    self.AddInput = self.AddTextbox
end
end

__modules["controls.Title"] = function(require)
-- Propósito: Construye el control Title.
return function(context)
    local TC = context.TC
    local T = context.T
    local Text = context.Text
    local self = context.self
    local getParent = context.getParent
    function self:AddTitle(text)
        local l = Text(getParent(), TC(text), { Size = UDim2.new(1, 0, 0, 26), Font = T.FontBold, TextSize = 15 })
        return {
            Set = function(_, s)
                l.Text = TC(s)
            end,
        }
    end
end
end

__modules["controls.Toggle"] = function(require)
-- Propósito: Construye el control Toggle.
local layoutCard = require("rendering.ToggleCard")
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Tween = context.Tween
    local connect = context.connect
    local safe = context.safe
    local keyName = context.keyName
    local bindMatch = context.bindMatch
    local Keycap = context.Keycap
    local lockable = context.lockable
    local Switch = context.Switch
    local Checkbox = context.Checkbox
    local self = context.self
    local hgt = context.hgt
    local row = context.row
    local head = context.head
    local right = context.right
    local register = context.register
    local inlineExtras = context.inlineExtras
    function self:AddToggle(o)
        local h = o.WrapTitle and math.max(58, hgt(o)) or hgt(o)
        local f = row(h)
        local headerOptions = o
        if o.Card then
            headerOptions = table.clone(o)
            headerOptions.Icon = nil
        end
        local hasBind = o.Keybind ~= nil or o.Bind == true
        local boxW = o.Style == "Switch" and 34 or 20
        local extraW = (o.Options ~= nil and 28 or 0) + (o.Color ~= nil and 28 or 0)
        local label, setTitle, _, setVisible, badge =
            head(f, headerOptions, boxW + 14 + extraW + (hasBind and 100 or 0), h, true)
        local paintBox, switch
        local center = o.WrapTitle and not (o.Description and o.Description ~= "") and h / 2 or 20
        local box = right(f, boxW, o.Style == "Switch" and 18 or 20, {
            BackgroundColor3 = o.Style == "Switch" and "$Off" or "$Card",
        })
        box.Position = UDim2.new(box.Position.X.Scale, box.Position.X.Offset, 0, center)
        if o.Style == "Switch" then
            paintBox, switch = Switch(box)
        else
            paintBox, switch = Checkbox(box)
        end
        if o.Card then
            layoutCard(context, f, label, switch, o.Icon, badge, o)
        end
        local obj, state = { Gui = f }, false
        function obj:SetTitle(title)
            setTitle(title)
        end
        function obj:SetVisible(visible)
            setVisible(visible)
        end
        local function paint()
            paintBox(state)
            Tween(label, { TextColor3 = (o.Card or state) and T.Text or T.Sub })
        end
        function obj:Set(v, silent)
            state = v and true or false
            paint()
            if o.Flag then
                NextUI:SetFlag(o.Flag, state)
            end
            if not silent then
                safe(o.Callback, state)
            end
        end
        function obj:Get()
            return state
        end
        New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = f }).MouseButton1Click:Connect(
            function()
                obj:Set(not state)
            end
        )

        if hasBind then
            local key, listening = o.Keybind, false
            local mode = o.KeyMode or "Toggle"
            local cap = Keycap(f, { Position = UDim2.new(1, -(4 + boxW + 10 + extraW), 0, 20) })
            local btn = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -(4 + boxW + 10 + extraW), 0, 20),
                Size = UDim2.fromOffset(92, 26),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 2,
                Parent = f,
            })
            local function paintKey()
                cap.set(listening and NextUI:Localize("keybindCapture", "Press a key...") or keyName(key), listening)
            end
            NextUI:BindLocalization(f, paintKey)
            local function setKey(k)
                key, listening = k, false
                NextUI._listening = false
                paintKey()
                if o.Flag then
                    NextUI:SetFlag(o.Flag .. "_key", k)
                end
            end
            function obj:SetKey(k)
                setKey(k)
            end
            function obj:GetKey()
                return key
            end
            btn.MouseButton1Click:Connect(function()
                listening = not listening
                NextUI._listening = listening
                paintKey()
            end)
            connect(UIS.InputBegan, function(i, gp)
                if listening then
                    local t = i.UserInputType
                    if t == Enum.UserInputType.Keyboard then
                        setKey(i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode or nil)
                    elseif t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3 then
                        setKey(t)
                    end
                    return
                end
                if gp or obj:IsLocked() or not bindMatch(i, key) then
                    return
                end
                if mode == "Hold" then
                    obj:Set(true)
                else
                    obj:Set(not state)
                end
            end)
            connect(UIS.InputEnded, function(i)
                if mode == "Hold" and state and bindMatch(i, key) then
                    obj:Set(false)
                end
            end)
            NextUI._keybinds = NextUI._keybinds or {}
            table.insert(NextUI._keybinds, {
                name = TC(o.Title or o.Name or ""),
                frame = f,
                key = function()
                    return key
                end,
                mode = function()
                    return mode
                end,
                state = function()
                    return state
                end,
            })
            NextUI:_AddPaint(paintKey, f)
            if o.Flag then
                register(o.Flag .. "_key", {
                    Set = function(_, k)
                        setKey(k)
                    end,
                    Get = function()
                        return key
                    end,
                }, key)
            end
            paintKey()
        end

        NextUI:_AddPaint(paint, f)
        register(o.Flag, obj, false)
        obj:Set(o.Default or false, true)
        if o.Color ~= nil or o.Options ~= nil then
            inlineExtras(f, o, obj, boxW)
        end
        lockable(f, o, obj)
        return obj
    end
end
end

__modules["controls.ToggleRow"] = function(require)
-- Propósito: Compone una fila de interruptores nativos con visibilidad compartida.
local InfoCard = require("rendering.InfoCard")
return function(context)
    function context.self:AddToggleRow(options)
        assert(type(options.Items) == "table" and #options.Items > 0, "ToggleRow requires items")
        for _, item in ipairs(options.Items) do
            assert(type(item) == "table", "ToggleRow items must be toggle options")
            assert(item.VisibleWhen == nil, "ToggleRow visibility belongs to the row")
        end
        local root = context.New("Frame", {
            Name = options.Name or "ToggleRow",
            Size = UDim2.new(1, 0, 0, 58),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local object = { Gui = root, Controls = {} }
        local count, gap = #options.Items, 8
        local function syncHeight()
            local height = 58
            for _, control in ipairs(object.Controls) do
                height = math.max(height, control.Gui.Size.Y.Offset)
            end
            if root.Size.Y.Offset ~= height then
                root.Size = UDim2.new(1, 0, 0, height)
            end
        end
        for index, item in ipairs(options.Items) do
            local column = options.Cards and InfoCard.create(context, root, "Column" .. index)
                or context.New(
                    "Frame",
                    { Name = "Column" .. index, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = root }
                )
            column.Position = UDim2.new((index - 1) / count, gap * (index - 1) / count, 0, 0)
            column.Size = UDim2.new(1 / count, -gap * (count - 1) / count, 1, 0)
            local container = { _ctx = context.self._ctx }
            context.Elements(container, function()
                return column
            end)
            local toggle = table.clone(item)
            toggle.WrapTitle, toggle.VisibleWhen = true, options.VisibleWhen
            toggle.Card = options.Cards == true or item.Card == true
            object.Controls[index] = container:AddToggle(toggle)
            object.Controls[index].Gui:GetPropertyChangedSignal("Size"):Connect(syncHeight)
        end
        syncHeight()
        local setVisible = context.bindVisibility(root, options.VisibleWhen)
        function object:SetVisible(value)
            setVisible(value)
            for _, control in ipairs(self.Controls) do
                control:SetVisible(value)
            end
        end
        return object
    end
end
end

__modules["core.Assets"] = function(require)
-- Propósito: Carga iconos y administra la caché de imágenes.
return function(context)
    local HttpService = context.HttpService
    local ContentProvider = context.ContentProvider
    local genv = context.genv
    local NextUI = context.NextUI

    -- Nota: Los iconos se incluyen como datos locales del bundle.
    local catalog = require("core.IconAssets").assets
    local getStoredIcon = require("assets.IconStore")(context, catalog)
    local IconAssets = setmetatable({}, {
        __index = function(_, name)
            return getStoredIcon(name)
        end,
    })
    NextUI.Icons = table.freeze(IconAssets)
    NextUI.IconNames = {}
    for name in pairs(catalog) do
        table.insert(NextUI.IconNames, name)
    end
    table.sort(NextUI.IconNames)
    table.freeze(NextUI.IconNames)

    local preloaded = genv.NextUIPreloaded or {}
    genv.NextUIPreloaded = preloaded

    NextUI._iconsReady = true
    local iconQueue, iconQueued = {}, {}
    local iconFlushScheduled, iconFlushing = false, false

    local function flushIcons()
        if iconFlushing then
            return
        end
        iconFlushing = true
        task.spawn(function()
            while #iconQueue > 0 do
                local batch = iconQueue
                iconQueue = {}
                for i = 1, #batch, 100 do
                    local chunk = { table.unpack(batch, i, math.min(i + 99, #batch)) }
                    local ok = pcall(function()
                        ContentProvider:PreloadAsync(chunk)
                    end)
                    for _, id in ipairs(chunk) do
                        if ok then
                            preloaded[id] = true
                        end
                        iconQueued[id] = nil
                    end
                end
            end
            iconFlushing = false
            NextUI._iconsReady = true
        end)
    end

    local function queueIcon(id)
        if type(id) ~= "string" or preloaded[id] or iconQueued[id] then
            return
        end
        iconQueued[id] = true
        iconQueue[#iconQueue + 1] = id
        NextUI._iconsReady = false
        if not iconFlushScheduled then
            iconFlushScheduled = true
            task.defer(function()
                iconFlushScheduled = false
                flushIcons()
            end)
        end
    end

    local Cache = { dir = "NextUI/cache", pending = 0, counter = 0 }

    local function ensureFolderPath(path)
        if not (makefolder and isfolder) then
            return
        end
        local current = ""
        for part in string.gmatch(tostring(path or ""), "[^/\\]+") do
            current = current == "" and part or (current .. "/" .. part)
            local checked, exists = pcall(isfolder, current)
            if not (checked and exists) then
                local created = pcall(makefolder, current)
                if not created then
                    local verified, nowExists = pcall(isfolder, current)
                    if not (verified and nowExists) then
                        return false
                    end
                end
            end
        end
        return true
    end

    function Cache.wipe()
        pcall(function()
            if isfolder and listfiles and delfile and isfolder(Cache.dir) then
                for _, f in ipairs(listfiles(Cache.dir)) do
                    pcall(delfile, f)
                end
            end
        end)
    end

    function Cache.release()
        Cache.pending = math.max(0, Cache.pending - 1)
        if Cache.pending == 0 then
            Cache.wipe()
        end
    end

    function Cache.name()
        Cache.counter = Cache.counter + 1
        local ok, guid = pcall(function()
            return HttpService:GenerateGUID(false)
        end)
        if not ok or type(guid) ~= "string" then
            guid = tostring(os.time()) .. tostring(math.random(100000, 999999))
        end
        return Cache.dir .. "/" .. Cache.counter .. "_" .. (guid:gsub("[^%w]", "")) .. ".png"
    end

    local function isImageData(d)
        return type(d) == "string" and (d:sub(2, 4) == "PNG" or d:sub(1, 2) == "\255\216")
    end

    local function urlAsset(url)
        local getAsset = getcustomasset or getsynasset
        if not writefile then
            return nil, "writefile is not supported by your executor"
        end
        if not getAsset then
            return nil, "getcustomasset is not supported by your executor"
        end
        pcall(ensureFolderPath, Cache.dir)

        local ok, data = pcall(function()
            return game:HttpGet(url)
        end)
        if not ok then
            return nil, "download failed: " .. tostring(data)
        end
        if type(data) ~= "string" or #data < 8 then
            return nil, "download returned no data"
        end
        if not isImageData(data) then
            local head = (data:sub(1, 16):gsub("[^%w%p ]", "."))
            return nil, "the link is not a PNG or JPG file (it starts with: " .. head .. ")"
        end

        Cache.pending = Cache.pending + 1
        local path = Cache.name()
        local wok, werr = pcall(writefile, path, data)
        if not wok then
            Cache.release()
            return nil, "writefile failed: " .. tostring(werr)
        end
        local gok, asset = pcall(getAsset, path)
        if not gok or not asset then
            Cache.release()
            return nil, "getcustomasset failed: " .. tostring(asset)
        end
        return asset
    end

    local warnedIcons = {}
    local function resolveIcon(name)
        if type(name) == "number" then
            return "rbxassetid://" .. name
        end
        if type(name) ~= "string" or name == "" then
            return nil
        end
        name = context.imageSrc and context.imageSrc(name) or name
        if name:match("^rbxthumb://") then
            return name
        end
        if name:find("^https?://") then
            local a = urlAsset(name)
            if a then
                task.delay(5, Cache.release)
            end
            return a
        end
        if name:find("rbxasset") then
            return name
        end
        local found, reason = getStoredIcon(name)
        if found then
            queueIcon(found)
        elseif not warnedIcons[reason] then
            warnedIcons[reason] = true
            warn("[NextUI] " .. NextUI:Translate("ui.iconUnavailable", { name = name, details = reason }))
        end
        return found
    end

    function NextUI:GetIcon(name)
        return resolveIcon(name)
    end

    function NextUI:PreloadAllIcons()
        for _, name in ipairs(self.IconNames) do
            local id = getStoredIcon(name)
            if id then
                queueIcon(id)
            end
        end
    end

    context.Cache = Cache
    context.IconAssets = IconAssets
    context.preloaded = preloaded
    context.urlAsset = urlAsset
    context.resolveIcon = resolveIcon
end
end

__modules["core.Callbacks"] = function(require)
-- Propósito: Aísla callbacks y registra errores de configuración.
return function(context)
    local NextUI = context.NextUI
    local function safe(fn, ...)
        if fn then
            local ok, err = pcall(fn, ...)
            if not ok then
                if NextUI._configErrors then
                    table.insert(NextUI._configErrors, tostring(NextUI._configKey) .. ": " .. tostring(err))
                end
                warn("[NextUI] " .. tostring(err))
            end
        end
    end

    context.safe = safe
end
end

__modules["core.Events"] = function(require)
-- Propósito: Provee suscripciones públicas y aísla errores de los observadores.
return function(context)
    local nextUI = context.NextUI
    local listeners = {}

    function nextUI:On(eventName, callback)
        assert(type(eventName) == "string" and type(callback) == "function", "Expected an event name and callback")
        assert(not self._destroyed and not self._destroying, "NextUI instance is closing")
        local entries = listeners[eventName] or {}
        listeners[eventName] = entries
        local entry = { callback = callback, connected = true }
        table.insert(entries, entry)
        return function()
            entry.connected = false
            local index = table.find(entries, entry)
            if index then
                table.remove(entries, index)
            end
        end
    end

    function nextUI:_Emit(eventName, ...)
        local entries = table.clone(listeners[eventName] or {})
        for _, entry in ipairs(entries) do
            if entry.connected then
                local ok, message = pcall(entry.callback, ...)
                if not ok then
                    warn("[NextUI] " .. eventName .. ": " .. tostring(message))
                end
            end
        end
    end

    function nextUI:OnDestroy(callback)
        return self:On("Destroying", callback)
    end

    context.clearListeners = function()
        for _, entries in pairs(listeners) do
            for _, entry in ipairs(entries) do
                entry.connected = false
            end
        end
        table.clear(listeners)
    end
end
end

__modules["core.IconAssets"] = function(require)
-- Generado desde el catálogo mínimo Tabler; no editar.
return { assets = {
    ["activity"] = { fileName = "activity-f13c19d48f4a.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\198\073\068\065\084\120\156\237\151\225\109\171\048\020\070\157\009\048\147\020\054\232\006\144\013\186\065\097\130\167\078\000\221\032\027\004\054\232\006\120\019\204\004\121\199\121\186\017\047\208\148\000\038\170\148\035\125\058\200\182\110\238\247\051\059\245\203\121\022\120\052\207\002\143\230\089\096\042\167\211\233\077\041\085\016\071\190\219\237\014\106\005\182\044\208\034\077\028\150\002\033\094\204\038\005\088\062\066\013\233\179\167\068\133\023\177\085\129\012\021\164\079\077\129\020\047\098\171\002\021\074\200\053\033\037\044\158\205\086\005\090\164\201\053\057\005\074\060\027\239\005\088\062\066\013\025\195\080\032\198\179\217\162\064\134\010\242\029\049\037\012\158\197\022\005\042\148\016\161\035\001\017\062\041\144\225\089\108\081\160\069\154\008\031\228\015\017\044\005\066\060\139\029\241\006\203\071\168\033\066\199\178\154\115\203\119\064\132\061\231\021\190\027\223\005\050\084\016\161\102\209\148\243\146\239\119\034\156\207\241\221\248\046\080\161\132\008\057\139\150\156\071\124\055\164\079\200\157\197\119\225\187\064\139\052\017\098\150\052\216\221\057\191\016\033\231\174\196\119\225\173\000\011\070\168\033\066\199\130\026\159\225\062\067\005\017\012\247\049\190\011\159\005\174\023\172\089\048\197\103\184\215\168\037\125\098\222\024\060\153\065\001\006\191\042\165\142\068\147\091\088\146\243\131\007\053\002\115\042\148\016\193\189\045\241\133\145\055\183\176\100\207\140\047\213\099\172\064\139\052\153\130\101\096\136\007\140\204\137\121\107\240\005\222\164\232\072\166\050\248\189\177\002\022\005\100\042\123\134\086\248\002\051\034\212\016\161\227\141\198\003\120\107\081\064\166\048\152\051\086\224\085\041\085\145\169\067\107\134\166\248\002\051\050\084\016\097\240\070\224\237\155\082\170\036\001\185\069\071\082\230\124\169\030\131\002\063\193\015\070\168\033\125\066\006\091\124\134\055\021\074\136\144\115\095\226\213\185\187\128\131\005\013\122\033\194\127\011\114\223\034\077\132\152\123\131\087\103\110\129\012\021\068\048\044\024\099\119\023\161\134\008\029\119\026\123\097\110\001\183\080\075\250\196\044\106\184\203\248\046\136\080\115\158\098\047\204\042\224\096\209\010\037\068\248\100\209\108\228\060\231\188\196\094\088\082\032\069\071\034\088\022\013\057\111\249\214\068\136\057\055\216\011\179\011\056\088\214\162\128\008\031\164\255\103\165\099\121\141\189\177\035\179\161\064\137\222\137\096\137\038\066\077\129\020\123\099\105\129\008\053\228\059\114\010\148\216\027\139\010\056\040\097\208\011\025\035\166\128\187\247\198\026\005\050\084\144\107\058\150\215\216\043\107\020\112\075\182\228\154\154\002\041\246\202\226\002\014\074\084\040\033\125\114\010\148\216\043\107\021\072\209\145\244\137\041\096\176\087\086\041\224\160\132\069\001\113\116\044\175\177\119\214\044\240\170\254\253\143\112\100\020\056\168\013\088\173\192\163\120\022\120\052\207\002\143\230\215\023\248\011\193\116\031\064\172\049\111\131\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["alert-triangle"] = { fileName = "alert-triangle-dfeed46b405b.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\190\073\068\065\084\120\156\237\152\141\113\218\090\016\133\207\086\128\092\193\019\021\060\082\193\019\021\160\116\128\043\192\175\130\064\005\033\021\196\029\004\042\128\084\128\083\001\080\129\069\005\228\187\177\047\186\252\009\033\041\033\158\241\055\115\230\100\226\221\189\123\018\047\206\196\244\198\121\015\112\107\126\075\128\237\118\027\097\255\161\068\047\204\037\125\055\179\012\111\148\198\003\176\124\095\210\087\116\138\123\051\123\084\131\052\026\224\194\242\158\123\107\048\068\099\001\088\062\145\052\067\101\248\064\136\039\188\054\077\006\088\096\029\228\217\160\161\094\024\074\106\033\207\156\000\093\188\054\134\106\195\242\015\216\103\020\210\053\179\185\128\175\039\058\254\219\185\183\006\190\149\106\007\096\185\008\091\034\231\158\041\203\165\248\014\234\038\088\015\121\050\212\182\154\159\076\077\004\024\099\003\228\113\223\058\029\022\091\041\128\186\088\210\019\106\033\207\023\234\030\240\202\212\010\192\082\029\108\129\066\070\102\054\212\009\168\031\074\250\132\066\062\080\255\132\087\162\110\128\025\150\040\103\109\102\177\010\160\103\037\233\031\228\153\211\211\197\043\097\168\018\044\210\215\241\103\126\215\094\015\247\028\244\037\106\240\160\043\005\096\137\008\091\034\231\158\041\075\164\248\069\232\159\096\061\228\201\080\219\042\028\116\213\000\099\108\128\060\039\015\247\028\244\199\106\232\160\175\014\192\227\029\108\129\066\070\118\112\184\212\037\146\190\033\199\071\190\062\087\000\095\031\170\129\131\174\018\096\134\037\202\089\155\089\172\003\168\123\198\034\228\200\168\185\195\247\160\102\165\154\007\109\168\052\060\216\087\201\195\165\118\139\237\160\230\232\045\074\018\213\060\232\163\161\231\224\049\247\167\185\068\206\061\083\030\075\241\035\168\223\098\059\168\059\249\022\101\019\172\135\060\025\106\091\201\131\062\057\244\020\060\052\198\006\200\179\065\029\030\090\233\004\212\151\013\016\171\198\065\159\028\122\008\143\116\176\005\010\025\217\193\225\134\208\083\042\128\131\210\161\042\030\244\217\161\033\060\048\195\018\229\172\205\044\086\001\244\108\177\029\212\027\118\022\202\087\170\112\208\134\010\097\112\095\037\015\055\132\190\045\182\131\250\194\183\040\079\084\225\160\047\013\141\176\037\114\238\153\050\052\197\011\161\119\139\237\160\167\240\045\007\045\019\172\135\060\025\106\091\193\065\023\014\101\224\024\027\032\079\225\225\134\208\091\037\064\172\043\015\250\236\080\134\117\176\005\010\025\089\193\225\134\208\159\097\045\228\216\208\023\225\023\161\111\168\043\014\186\040\192\012\075\148\179\054\179\088\037\161\063\145\052\065\142\148\222\185\074\066\239\074\037\015\218\208\017\012\232\171\194\225\054\005\239\039\042\121\208\071\001\104\142\176\037\114\238\153\210\156\226\127\012\246\152\096\061\228\201\080\219\014\014\250\084\128\049\054\064\158\210\135\027\194\156\068\249\191\070\255\167\255\081\087\064\127\172\018\007\189\023\128\166\014\182\064\033\035\043\121\184\033\204\122\198\034\228\200\152\113\135\095\005\051\134\186\112\208\135\001\102\088\162\156\181\153\197\170\000\179\050\172\133\028\027\230\068\248\213\048\103\165\130\131\054\244\011\010\083\236\027\010\233\090\197\195\101\094\162\252\083\168\207\028\255\235\171\096\078\138\029\238\245\209\207\011\003\140\177\001\242\076\041\074\241\155\195\110\115\189\252\119\189\231\011\187\061\224\123\001\150\088\172\156\182\093\121\184\191\011\118\235\096\011\228\089\177\091\027\151\161\095\080\148\097\045\228\185\163\200\253\222\205\097\183\008\123\070\158\013\187\185\223\219\011\048\193\122\200\243\168\151\143\191\012\191\025\236\021\097\159\081\095\057\083\246\074\241\189\000\125\029\255\244\253\091\185\183\215\159\043\097\128\008\155\075\250\023\253\205\252\064\009\001\050\060\015\224\120\003\033\246\150\119\236\005\112\188\134\072\095\149\104\255\176\111\193\006\077\208\092\120\184\188\227\040\192\091\227\061\192\173\121\015\112\107\222\124\128\159\159\041\180\064\029\164\067\242\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["at"] = { fileName = "at-7f99744d4238.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\211\073\068\065\084\120\156\237\151\141\081\219\088\020\070\191\187\013\160\108\003\049\021\032\042\088\185\002\076\005\043\042\000\042\136\169\032\078\005\200\021\196\169\032\162\002\068\005\107\026\216\136\010\188\231\141\252\028\061\235\201\216\198\027\194\012\103\230\204\055\100\238\125\186\087\150\127\098\122\227\188\047\240\218\188\047\224\089\044\022\041\241\023\102\146\018\204\020\082\225\092\077\150\102\118\071\190\024\195\189\097\232\129\164\191\241\010\019\220\133\185\164\066\210\212\204\230\218\147\189\022\096\112\055\236\103\204\117\024\038\120\099\102\053\185\019\059\047\192\240\035\226\022\019\060\036\053\094\179\068\161\029\216\105\001\134\119\131\231\138\243\132\165\164\025\206\025\164\084\011\122\083\194\153\169\121\236\250\040\232\189\032\183\194\240\089\184\120\066\220\226\008\215\113\131\079\156\092\184\038\159\133\243\006\106\222\055\185\164\035\092\167\148\116\190\205\121\219\046\112\079\164\184\206\020\199\092\104\174\061\224\220\132\184\090\122\132\109\102\156\123\078\110\196\112\035\092\100\066\092\098\155\071\204\184\192\092\007\128\107\164\068\169\238\018\005\215\184\032\123\049\236\133\131\115\053\143\078\155\039\204\056\184\034\015\006\215\074\137\082\221\037\220\163\052\035\163\244\046\192\129\009\241\015\186\244\252\047\195\123\184\102\074\148\010\151\168\241\216\122\222\015\155\022\024\075\250\132\109\134\182\246\233\178\014\125\103\068\138\153\154\116\084\088\138\164\255\027\217\011\253\041\113\143\109\190\208\119\069\118\136\046\192\033\003\053\119\191\205\141\153\141\213\003\061\041\113\139\046\055\081\225\133\109\120\021\057\171\080\247\163\246\216\034\239\185\190\005\038\196\037\122\158\112\192\001\053\217\129\250\079\196\088\187\049\230\188\027\178\003\231\013\180\229\013\052\236\192\001\174\121\160\159\076\205\044\087\004\106\199\234\062\106\219\114\205\185\019\178\067\228\220\154\218\015\100\128\097\000\141\041\113\143\109\142\045\242\242\245\212\058\166\088\168\121\092\028\041\230\234\062\022\142\083\206\174\200\000\206\078\136\185\194\055\116\167\214\048\128\198\177\194\205\167\214\127\247\239\137\020\061\079\056\162\190\084\004\234\051\241\005\133\071\232\169\168\063\037\059\080\095\170\249\137\238\185\166\118\066\174\136\045\048\035\206\208\115\099\145\103\143\186\017\241\021\219\012\173\103\120\015\125\153\164\239\216\230\156\190\025\025\064\237\088\225\205\252\070\221\136\092\017\091\224\158\072\209\115\078\211\140\012\160\110\172\240\240\169\245\188\082\235\208\091\040\124\156\110\044\126\147\114\053\159\108\158\059\051\203\212\034\182\192\130\104\051\180\200\093\165\172\084\248\242\014\045\082\023\131\222\076\225\171\016\125\140\034\117\053\117\031\200\021\219\044\112\074\083\069\006\080\246\131\072\208\243\129\186\154\124\022\122\019\194\245\123\022\244\254\065\006\068\234\068\093\048\115\240\135\131\166\096\001\234\059\053\014\202\106\226\008\061\047\089\096\211\117\054\206\019\252\225\160\190\038\142\208\115\074\079\069\006\080\087\234\112\143\080\103\048\015\181\011\098\005\101\065\093\240\135\131\250\082\225\096\023\022\249\111\030\117\099\029\238\077\220\025\204\067\237\130\088\065\089\080\023\252\225\160\126\070\156\161\231\011\061\087\100\000\117\035\226\043\182\025\218\051\175\002\125\153\214\238\190\131\190\216\044\009\241\003\061\079\148\185\127\091\017\107\186\034\062\163\231\206\214\062\186\060\212\086\196\009\122\106\060\167\190\084\004\234\051\053\075\039\184\142\235\155\145\043\168\207\181\199\199\104\074\220\227\010\154\058\117\142\088\237\146\066\141\015\232\056\193\092\141\125\212\152\139\033\209\113\134\019\076\208\115\205\040\019\114\133\097\007\006\155\075\250\136\158\027\139\124\209\056\168\029\043\124\047\236\194\191\248\039\110\195\035\166\204\081\147\043\012\059\068\134\114\077\167\052\207\021\033\082\191\013\215\088\225\119\220\134\161\069\030\205\190\005\018\098\174\240\227\116\198\001\231\100\020\122\082\162\080\243\184\108\226\001\115\206\170\072\215\151\169\233\251\136\049\030\209\213\151\138\096\024\133\131\039\196\037\182\025\090\207\065\030\250\070\068\138\153\154\116\084\088\138\164\127\070\006\208\147\016\185\248\037\139\041\058\042\156\097\065\079\077\070\217\180\064\066\204\021\190\010\053\014\109\121\247\126\007\122\023\112\176\068\166\238\051\090\227\208\126\147\037\054\046\224\096\137\009\113\137\235\092\088\228\027\250\087\243\236\002\014\150\040\180\246\213\191\100\172\230\155\186\038\095\133\173\022\112\108\088\194\013\063\067\183\072\069\062\011\103\037\196\025\138\158\041\177\055\134\091\195\133\039\196\037\246\081\170\089\166\194\007\134\171\073\215\151\018\071\232\114\132\153\126\050\181\045\127\004\198\216\105\001\007\195\184\001\010\053\003\029\004\022\216\121\014\207\094\141\044\145\016\087\075\095\186\200\157\173\253\064\219\133\189\022\240\044\023\201\213\120\130\187\224\190\145\011\033\011\212\228\094\188\104\129\054\044\051\080\243\124\167\056\080\248\159\034\055\108\189\180\020\239\019\134\158\235\000\024\190\105\222\023\120\109\222\252\002\255\001\228\103\009\079\002\054\118\167\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["bell"] = { fileName = "bell-430c3e6d47df.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\104\073\068\065\084\120\156\237\153\141\081\219\064\020\132\247\085\096\165\003\211\129\168\032\114\005\152\010\098\042\136\169\032\074\005\056\021\196\084\128\169\000\165\002\156\010\032\021\032\087\064\190\027\056\144\252\123\058\221\132\048\195\055\179\179\140\057\246\189\053\242\031\152\222\057\031\005\222\154\143\002\219\120\124\124\252\130\077\036\229\200\177\068\115\051\187\196\147\098\040\025\044\158\097\087\168\208\118\042\073\167\020\169\241\036\164\046\112\131\021\218\079\069\129\017\158\004\067\073\096\249\137\164\159\040\132\051\051\155\043\001\041\011\220\098\057\242\092\163\082\082\141\102\232\004\121\150\020\056\198\123\211\187\000\139\231\216\005\042\212\230\200\204\238\005\207\103\110\081\147\074\210\057\103\150\120\052\189\010\176\216\055\172\212\038\043\022\203\240\023\056\091\099\003\180\078\201\217\239\120\020\134\162\096\161\025\246\021\173\179\066\099\150\170\212\128\243\019\061\093\074\003\180\206\015\206\079\241\206\068\021\120\094\230\039\090\231\026\077\088\166\198\055\224\231\050\108\174\246\227\193\115\102\017\015\236\206\005\088\098\140\093\161\038\043\180\113\175\239\130\140\066\210\002\013\080\147\083\050\220\237\193\196\020\184\195\134\122\197\045\095\048\120\137\007\067\078\142\085\106\151\184\039\231\008\015\198\080\048\012\157\104\243\210\025\089\224\061\191\014\121\099\236\010\053\057\179\014\151\082\215\002\119\216\080\175\092\154\217\068\061\032\115\046\233\011\242\044\201\060\198\131\048\020\004\131\114\236\022\053\057\178\231\231\250\088\200\029\074\186\067\077\142\201\093\226\007\233\082\160\148\244\013\121\046\173\231\189\239\033\123\174\246\111\225\156\236\025\126\144\046\005\092\224\087\228\009\030\114\008\178\167\216\005\242\252\032\219\221\118\144\046\005\042\073\159\145\103\100\145\015\222\117\200\046\036\221\032\207\047\051\043\020\064\151\002\015\088\134\060\159\024\082\227\189\033\059\195\092\190\167\038\251\019\126\144\046\005\030\177\023\024\016\252\179\033\016\031\149\031\116\200\065\126\212\128\080\136\143\202\015\058\228\032\063\106\064\040\196\071\229\007\029\114\144\031\053\032\020\226\163\242\131\014\057\200\143\026\016\010\241\081\249\065\135\028\228\071\013\008\133\248\168\252\160\067\100\023\106\063\079\175\200\119\079\125\201\096\070\141\013\144\103\100\001\175\051\161\005\230\106\191\212\095\019\062\198\147\193\140\005\118\130\060\151\022\240\086\229\096\001\130\115\236\006\101\200\115\078\248\012\079\006\115\166\216\005\242\212\104\100\007\222\212\237\045\064\104\142\173\047\191\066\067\130\107\060\025\204\202\176\123\181\047\163\026\141\108\079\137\157\005\008\156\232\233\030\201\208\091\082\163\051\219\241\081\115\095\129\007\044\067\255\003\059\223\027\237\043\080\099\003\244\063\240\199\204\134\218\130\161\173\080\160\208\246\191\028\252\107\086\104\074\129\185\182\176\179\064\040\020\173\177\151\146\012\218\153\201\217\012\123\064\158\021\199\221\109\209\236\028\022\010\075\085\010\252\160\195\217\066\079\207\106\158\095\022\248\193\101\023\041\010\148\106\127\086\094\176\212\041\190\001\103\111\176\066\175\124\055\179\082\061\072\081\032\199\042\053\046\035\088\160\025\250\205\130\053\103\062\243\117\169\246\242\043\084\240\253\037\030\077\239\002\014\022\156\098\023\168\011\231\044\063\195\123\145\164\128\131\018\011\236\004\133\112\205\242\099\188\055\201\010\056\040\049\197\074\181\047\167\038\238\178\041\089\126\134\039\033\105\001\007\037\114\108\140\010\189\254\203\105\137\042\241\216\096\121\247\117\050\146\023\248\215\124\020\120\107\222\125\129\191\243\032\087\064\214\029\012\215\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["brand-discord"] = { fileName = "brand-discord-3e66833f3410.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\137\073\068\065\084\120\156\237\152\143\085\226\074\020\135\239\173\192\088\193\131\010\054\086\240\066\005\098\005\047\188\006\140\021\060\168\064\108\224\137\021\128\021\108\168\064\182\002\217\010\012\021\176\223\024\006\103\146\073\048\123\084\142\103\253\206\249\206\143\003\119\110\230\098\254\168\042\159\156\175\001\142\205\215\000\199\230\207\028\096\187\221\070\196\223\024\099\034\101\026\174\084\117\038\045\176\054\021\145\107\052\172\048\151\050\151\170\090\144\157\120\245\000\028\056\034\046\049\021\145\158\132\041\176\175\013\027\217\245\120\068\147\033\214\034\050\019\145\155\166\030\085\020\091\217\029\212\108\060\195\008\015\049\081\213\177\004\160\215\088\068\254\195\067\020\056\197\131\131\180\014\192\001\083\041\127\220\017\190\150\002\051\236\137\207\090\202\077\069\248\090\010\188\098\136\153\052\160\216\008\003\060\017\017\134\088\098\046\229\249\059\019\145\019\236\194\006\083\041\175\159\068\202\107\042\068\193\000\167\100\016\197\032\108\062\017\145\239\232\178\193\169\145\166\005\249\012\181\099\121\221\169\225\050\081\231\084\163\071\068\100\059\171\095\198\064\085\115\009\208\054\192\148\184\068\203\061\166\052\042\072\015\106\035\098\045\245\003\055\177\193\094\075\175\153\136\156\163\229\134\218\140\172\209\054\192\035\209\147\023\046\104\178\032\131\080\031\019\083\052\020\184\066\151\024\035\052\100\244\090\145\065\232\053\036\230\104\089\083\223\039\107\040\214\160\065\076\060\224\030\026\004\107\223\011\246\176\037\092\206\216\194\138\244\008\110\138\181\025\113\141\150\123\022\015\201\015\131\061\044\136\115\180\092\177\135\041\233\209\052\192\003\017\163\101\164\045\183\178\247\128\061\164\034\114\139\150\021\123\056\035\061\106\003\176\176\039\229\211\210\229\148\197\005\249\097\176\143\136\120\066\151\190\170\174\197\033\052\064\042\254\228\075\085\077\228\008\176\151\092\252\231\195\072\043\103\066\104\128\041\113\137\150\137\058\247\235\143\132\189\140\197\127\190\220\176\151\140\220\019\026\032\023\127\234\129\054\060\068\168\029\018\102\216\024\035\204\165\028\056\151\000\078\125\034\047\183\218\137\182\215\207\209\178\212\202\217\016\026\096\075\184\156\178\168\032\061\040\027\018\110\115\151\129\086\054\213\181\222\192\154\136\120\066\075\065\221\041\185\199\027\128\005\049\241\128\150\159\170\218\147\000\212\230\226\255\164\092\150\090\249\166\186\214\091\088\183\022\145\191\208\210\087\231\066\086\220\067\241\144\152\163\229\158\098\243\094\013\106\183\068\019\181\111\138\242\078\245\022\150\045\136\115\180\092\080\107\222\123\166\058\192\088\252\139\102\162\013\023\048\181\091\162\137\013\235\034\114\015\229\157\234\045\044\027\075\203\158\170\003\044\008\119\218\129\006\206\077\003\181\185\116\056\037\186\214\091\088\055\036\230\104\185\083\213\084\118\084\007\200\197\063\200\064\155\007\168\054\118\025\104\101\093\215\122\011\235\018\241\127\173\095\170\051\236\111\015\096\160\222\108\042\195\024\079\112\137\227\166\053\093\235\013\172\073\228\189\006\248\008\216\083\034\127\242\000\023\020\047\200\163\193\158\134\196\028\045\075\109\025\096\074\092\162\101\162\206\045\203\064\205\144\184\069\195\010\115\041\253\065\109\065\030\132\030\017\241\013\019\041\141\209\048\210\202\023\070\237\088\252\219\232\013\053\025\249\076\117\128\033\049\071\203\082\157\105\013\212\060\017\017\134\040\112\133\022\251\058\070\139\121\029\097\136\218\003\141\227\229\210\114\086\084\007\232\137\255\183\064\129\125\117\190\089\106\214\226\063\218\223\146\159\170\218\147\029\028\043\034\030\209\164\165\175\077\191\074\024\088\084\016\039\104\185\083\231\193\193\231\067\098\038\126\205\091\176\193\148\099\045\200\103\056\214\076\068\254\065\203\134\207\035\114\079\104\128\140\184\070\151\129\086\238\070\212\253\079\140\240\045\184\165\255\191\228\030\250\039\226\223\125\012\087\212\077\201\061\138\053\088\188\034\190\161\165\192\129\238\254\043\192\231\137\212\155\143\112\129\049\090\236\235\021\090\204\235\033\222\162\203\153\211\063\038\190\099\132\150\031\124\030\147\030\138\053\104\144\072\217\192\165\192\177\112\097\227\028\123\242\194\082\043\023\251\033\056\070\046\254\197\185\022\046\080\052\239\141\197\223\188\097\160\149\179\192\160\024\132\003\164\082\255\150\154\024\104\160\121\027\244\079\164\254\037\053\049\210\202\223\194\150\198\001\012\028\100\044\254\061\056\196\021\205\167\100\103\232\159\017\215\216\070\107\255\214\001\012\028\036\149\242\095\134\039\088\229\078\157\059\212\239\064\255\153\248\119\026\203\006\051\250\207\164\133\131\003\024\056\072\068\164\082\094\124\049\174\133\161\014\053\127\045\244\079\133\205\098\079\202\139\124\129\051\250\023\100\043\138\159\154\175\001\142\205\215\000\199\230\211\015\240\011\043\111\017\079\029\204\095\025\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["chart-bar"] = { fileName = "chart-bar-41aa490102ce.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\002\073\068\065\084\120\156\237\152\237\109\194\064\012\064\239\054\160\147\148\013\090\054\096\019\070\104\059\017\043\036\027\181\019\164\207\018\032\236\080\039\119\023\106\144\242\036\235\100\233\249\235\023\031\057\061\057\235\001\209\172\007\068\179\030\032\012\195\176\231\057\016\091\098\067\076\209\165\148\190\114\206\093\106\164\249\128\211\242\071\162\134\093\110\060\098\137\003\186\148\210\027\081\067\159\115\126\079\013\044\113\192\192\083\203\055\007\188\240\086\179\248\001\044\228\246\068\047\242\167\104\042\022\216\167\104\033\244\034\127\138\166\098\129\125\138\022\066\047\242\167\104\042\022\216\167\104\033\244\034\127\138\166\098\129\125\138\022\066\087\254\076\186\244\199\231\134\059\108\014\236\163\022\098\136\219\019\093\249\133\236\178\057\194\029\054\007\246\081\011\049\192\237\137\174\252\066\250\108\062\055\220\097\115\096\031\181\016\003\220\158\232\202\047\100\244\185\225\014\155\003\251\168\133\024\224\246\068\095\212\087\073\013\244\119\007\088\208\023\245\085\082\003\253\221\001\022\244\069\125\149\212\064\127\119\128\005\125\081\095\037\103\168\145\175\200\007\098\075\108\136\217\208\255\102\207\051\244\118\023\178\160\187\190\074\004\252\061\207\145\168\130\254\163\158\215\208\223\093\200\130\238\250\042\017\240\187\084\255\253\126\052\192\066\255\129\231\002\122\147\175\018\001\095\021\148\066\255\081\207\107\104\175\250\163\055\249\042\017\240\221\002\011\122\168\175\018\001\223\045\176\160\135\250\042\017\240\221\002\011\122\168\175\018\001\223\045\176\160\135\250\042\017\240\221\002\011\122\168\175\018\001\223\045\176\160\135\250\042\017\240\221\002\011\122\168\175\018\001\223\045\176\160\135\250\042\017\240\221\002\011\122\168\175\018\001\223\045\176\160\135\250\042\017\240\221\002\011\122\168\175\018\001\223\045\176\160\135\250\042\017\240\085\193\131\241\195\254\027\222\011\183\014\232\082\195\215\233\059\211\231\169\191\085\056\096\207\083\253\131\230\206\236\242\156\063\182\078\071\124\016\175\196\077\231\159\233\137\079\187\188\144\137\167\102\061\032\154\245\128\104\158\254\128\095\249\059\143\064\185\049\219\160\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["check"] = { fileName = "check-1e5d56f7c951.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\001\074\073\068\065\084\120\156\237\213\219\077\003\065\016\068\209\238\008\048\025\017\130\157\193\076\100\056\003\059\004\050\194\068\096\170\132\016\200\251\234\121\169\215\082\031\105\052\031\216\187\117\127\176\202\147\139\000\111\017\224\045\002\188\069\128\183\008\240\022\001\163\220\239\247\035\174\119\028\058\169\234\135\204\216\101\000\198\039\249\027\079\055\004\188\226\158\216\093\192\204\120\250\066\192\001\247\196\174\002\022\198\211\009\001\087\220\019\187\009\088\025\159\085\245\044\011\118\017\080\059\158\220\003\090\198\147\107\064\235\120\114\011\232\049\158\092\002\122\141\167\205\000\188\236\077\068\046\056\148\117\225\223\153\021\158\151\164\211\120\178\004\124\226\058\224\252\202\090\241\034\194\179\146\116\028\079\150\128\027\174\023\156\255\178\022\190\016\207\073\210\121\060\089\002\142\184\046\056\143\178\026\095\140\103\036\025\048\158\054\003\168\101\064\203\119\045\076\001\084\051\164\230\059\165\204\001\084\050\168\228\179\045\138\002\200\050\204\242\153\094\138\003\104\109\032\014\205\254\077\059\143\039\197\169\178\018\049\039\235\128\241\084\029\064\198\136\172\131\198\083\083\000\109\068\100\029\056\158\154\003\104\033\034\235\224\241\212\037\128\016\193\095\236\179\252\072\024\127\197\061\092\183\000\047\017\224\045\002\188\069\128\183\008\240\022\001\222\158\062\224\027\142\236\161\049\081\004\232\118\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["chevron-down"] = { fileName = "chevron-down-0e7b2deb4ea0.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\001\055\073\068\065\084\120\156\237\214\219\077\195\064\016\133\225\057\021\000\029\080\010\037\152\014\188\029\208\017\233\032\046\129\086\168\128\116\096\206\121\136\184\025\123\215\059\097\020\049\159\180\154\135\196\235\249\165\060\004\118\229\050\032\090\006\068\203\128\104\025\016\045\003\162\101\064\180\012\136\246\127\002\230\121\126\048\179\035\143\020\000\019\167\027\222\063\112\060\243\200\035\239\127\177\010\045\001\111\028\183\060\103\005\192\193\028\240\238\209\062\150\151\019\239\190\227\220\212\018\112\226\184\225\249\172\160\051\130\247\142\246\117\121\121\005\112\111\021\192\083\133\047\026\056\142\060\223\021\236\140\224\157\163\253\092\094\244\019\154\056\055\085\007\200\202\011\011\026\035\188\238\106\010\016\143\023\123\220\113\214\028\032\061\011\244\060\187\100\087\128\236\089\100\207\051\091\118\007\072\203\066\045\223\109\209\021\032\053\139\213\124\103\175\238\000\089\091\144\071\022\063\067\231\242\002\030\023\043\017\075\010\028\150\023\183\000\169\140\040\112\090\094\092\003\100\035\162\192\113\121\113\015\144\095\034\010\156\151\151\139\004\008\035\006\142\131\241\159\037\207\019\151\159\056\221\093\044\224\175\100\064\180\012\136\150\001\209\050\032\090\006\068\203\128\104\025\016\237\234\003\222\001\010\075\132\049\008\038\111\146\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["chevron-right"] = { fileName = "chevron-right-4cc30a759809.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\001\031\073\068\065\084\120\156\237\215\203\109\194\080\016\133\225\057\021\064\058\072\041\148\064\058\200\237\032\029\037\029\224\150\082\001\238\192\156\179\064\066\072\176\192\243\192\210\252\210\104\182\243\073\246\226\194\054\094\003\170\107\064\117\013\168\174\001\213\053\096\089\150\131\153\157\056\106\000\152\184\211\242\000\156\185\246\156\107\003\192\159\037\229\001\152\185\118\156\219\006\146\016\030\128\035\215\137\115\223\064\002\098\053\064\017\241\109\102\191\156\251\006\130\017\046\000\085\133\112\003\168\010\132\043\064\101\035\220\001\042\019\017\002\080\089\136\048\128\202\064\132\002\084\052\034\028\160\158\032\190\136\152\184\095\046\005\160\030\032\102\002\062\184\095\174\026\240\015\224\211\086\004\078\120\015\142\087\239\255\009\061\057\126\224\221\127\226\232\227\085\024\032\227\120\021\002\200\058\094\185\003\050\143\087\174\128\236\227\149\027\160\226\120\229\002\168\058\094\173\006\240\248\035\215\118\031\245\004\156\185\246\156\219\006\018\142\087\030\128\153\107\199\185\054\144\116\188\242\000\028\204\108\226\204\156\031\030\063\113\167\181\026\080\093\003\170\107\064\117\013\168\174\001\213\109\030\112\001\000\046\141\049\097\152\053\045\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["circle-check"] = { fileName = "circle-check-a97ea58f0465.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\134\073\068\065\084\120\156\237\152\139\081\219\074\024\133\207\095\001\074\005\145\043\136\082\193\053\021\224\084\016\169\130\107\042\064\174\000\167\002\076\005\113\042\192\084\128\169\000\081\065\068\005\228\219\177\101\107\109\073\182\100\017\038\051\124\051\103\206\128\247\127\073\171\245\195\244\143\243\049\192\123\243\049\064\193\235\235\107\132\093\160\161\086\004\040\066\142\037\202\145\099\142\238\205\108\137\159\204\073\003\208\116\040\233\010\013\037\133\106\071\038\105\033\105\098\102\153\058\098\168\053\052\030\096\255\163\084\253\144\074\250\193\032\057\222\138\214\003\208\124\044\233\026\005\168\079\114\116\201\016\051\181\160\213\000\052\239\182\075\170\106\094\208\066\171\061\158\009\209\076\038\032\046\148\020\106\165\017\026\074\058\067\085\164\196\077\240\163\048\116\016\026\008\176\107\020\107\159\103\228\138\206\212\002\114\198\034\078\210\103\180\203\076\171\187\145\227\141\024\058\008\197\110\176\088\062\238\138\187\198\167\120\103\200\157\074\026\163\051\084\102\070\238\004\111\196\080\035\235\002\087\168\140\107\126\072\129\037\126\050\212\136\176\133\246\135\152\152\089\170\006\026\007\032\113\044\233\006\149\121\068\174\249\028\239\013\106\005\216\066\210\023\084\038\177\134\237\089\059\192\058\225\019\114\094\240\130\066\018\230\120\239\172\107\102\242\239\068\142\006\086\083\179\105\128\084\254\214\113\205\015\073\180\196\223\012\234\070\216\066\254\016\019\171\217\074\149\003\144\036\212\234\234\151\113\167\194\020\127\115\168\159\202\191\120\142\129\173\143\229\050\117\003\204\036\125\071\005\207\102\022\234\047\066\015\153\252\035\246\214\204\098\237\096\104\015\130\159\176\080\091\018\107\120\144\222\002\122\136\229\031\032\025\061\012\112\015\067\030\004\070\216\003\042\120\033\048\192\123\129\252\035\172\104\236\027\185\023\170\129\181\057\118\134\010\190\178\126\137\111\168\026\032\149\191\255\126\017\052\194\079\134\220\177\182\205\059\114\114\127\194\043\097\253\028\187\064\005\151\172\159\226\027\170\006\088\072\250\015\021\036\214\195\246\033\111\044\191\121\199\179\153\133\170\161\034\230\222\204\134\042\097\200\131\160\133\252\001\206\173\225\054\031\003\057\099\249\141\020\124\035\247\028\175\132\184\161\164\059\084\112\111\071\012\240\132\133\218\050\176\138\227\171\128\245\067\073\063\145\035\177\157\134\120\061\086\117\243\137\029\184\179\196\070\216\003\042\088\018\243\021\223\096\200\131\160\087\108\003\001\123\107\202\176\252\055\022\160\130\196\214\141\241\090\172\142\205\023\144\227\021\219\064\156\215\143\247\135\131\245\141\001\187\176\060\199\206\080\153\004\057\110\208\046\137\029\217\188\131\252\175\216\006\098\013\219\224\253\225\096\125\038\255\013\100\096\205\091\104\132\253\068\199\144\088\187\230\035\236\001\021\060\018\239\254\183\161\106\128\133\090\062\196\196\196\170\190\218\101\018\107\209\188\131\188\067\117\120\136\023\242\007\072\236\136\194\196\197\170\031\034\177\035\114\236\082\145\243\222\142\024\096\140\093\163\130\095\004\141\240\131\016\027\203\047\232\072\172\067\243\014\242\205\177\011\084\112\073\174\041\190\161\106\128\008\123\064\005\057\065\159\240\163\032\126\132\205\068\028\026\019\059\199\059\065\174\223\088\128\010\190\146\111\137\111\216\027\192\065\096\038\255\065\078\172\227\085\236\010\061\196\242\239\230\179\153\133\218\193\208\030\004\207\228\127\156\206\008\030\224\127\013\122\120\194\066\109\249\065\015\099\220\195\208\030\004\135\218\255\066\051\177\154\111\069\125\067\253\084\254\007\074\199\192\042\142\243\202\001\028\021\073\114\116\110\059\123\176\111\168\027\097\119\040\064\005\019\171\185\120\077\003\184\004\153\252\119\217\028\013\172\230\011\246\169\172\107\062\033\231\005\047\040\172\171\089\059\128\131\132\177\252\007\201\177\068\231\086\147\176\043\212\010\176\059\020\161\050\137\053\028\032\141\003\056\072\156\202\223\074\142\028\157\091\079\219\137\026\017\118\135\002\084\102\098\053\091\167\224\224\000\014\010\204\228\159\074\142\028\077\041\048\193\059\067\238\043\108\140\002\084\230\214\042\190\196\239\098\232\032\020\113\201\167\232\059\218\037\211\234\055\210\091\252\104\200\233\114\165\146\066\237\115\139\198\228\204\241\070\012\029\013\069\083\237\111\167\002\087\108\161\237\207\235\047\052\176\196\093\092\132\185\195\032\212\246\231\245\000\085\049\177\003\219\166\140\161\086\208\076\172\213\221\112\013\245\137\059\109\220\085\159\169\005\173\007\112\048\068\128\141\081\221\221\104\203\004\077\105\062\199\091\097\168\051\012\018\106\053\200\008\125\070\109\120\070\115\228\026\207\212\017\067\189\192\048\017\054\212\106\024\071\128\190\032\199\035\202\145\099\142\022\052\189\196\079\166\183\001\222\139\143\001\222\155\127\126\128\063\215\126\210\064\028\019\007\172\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["circle-x"] = { fileName = "circle-x-a997bed459ee.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\118\073\068\065\084\120\156\237\152\129\081\219\074\020\069\239\171\000\165\130\200\021\068\084\240\077\005\056\021\068\170\224\155\010\144\043\192\169\000\083\065\156\010\016\021\096\042\064\084\128\168\128\127\118\100\025\045\150\100\009\012\124\102\056\051\103\238\036\202\219\125\079\090\043\024\211\039\231\107\128\143\230\107\128\138\199\199\199\136\056\198\177\074\002\140\208\177\194\002\029\075\188\050\179\021\249\106\094\053\000\077\135\146\078\113\044\041\212\048\114\073\153\164\153\153\229\122\033\134\131\161\241\128\248\023\083\237\135\084\210\111\006\041\200\065\012\030\128\230\099\073\103\024\224\062\041\240\132\033\022\026\192\160\001\104\222\029\151\084\205\060\096\166\242\140\231\066\154\201\005\212\133\146\066\149\078\112\044\233\000\155\072\169\155\145\189\048\220\009\013\004\196\025\198\218\230\014\221\166\011\013\128\053\099\081\039\233\059\062\103\161\242\105\020\100\039\134\059\097\179\115\034\150\143\187\227\174\241\057\249\098\088\059\149\052\197\003\172\179\096\237\132\236\196\176\147\245\006\167\088\199\053\063\102\131\021\249\106\216\035\034\050\109\015\049\051\179\084\029\116\014\192\194\177\164\115\172\115\131\174\249\130\220\027\236\021\016\153\164\031\088\039\177\142\227\217\058\192\122\193\091\116\089\241\128\033\011\022\228\222\089\239\153\203\127\018\005\142\172\101\207\174\001\082\249\071\199\053\063\102\161\021\249\102\176\111\068\100\242\135\152\089\203\081\106\028\128\069\066\149\119\191\142\123\043\204\201\055\135\253\083\249\055\207\049\178\245\107\185\078\219\000\011\073\191\176\226\206\204\066\189\035\244\144\203\127\197\094\152\089\172\103\024\110\065\241\045\017\234\137\196\058\062\072\111\001\061\196\242\095\032\057\061\140\072\015\067\015\010\035\226\026\043\030\040\012\200\078\168\027\075\250\131\142\196\204\150\228\006\174\079\136\170\161\159\092\207\180\003\106\010\226\000\043\014\169\091\145\027\154\006\072\229\159\191\191\020\077\200\078\168\187\039\002\172\072\108\253\212\184\022\235\169\121\071\193\181\111\100\039\212\045\137\099\172\056\161\110\078\110\104\026\032\147\244\015\086\036\182\110\164\011\234\010\226\000\235\036\232\056\199\058\119\102\022\106\007\172\025\203\175\189\050\179\177\106\024\122\080\148\201\031\224\200\250\061\238\009\241\007\251\240\147\053\151\100\039\172\057\150\116\137\021\087\214\099\128\091\034\212\019\035\107\120\125\053\065\109\044\255\142\053\145\088\143\039\234\096\189\136\184\198\138\021\181\135\228\006\067\015\138\030\137\013\020\108\253\155\046\040\143\213\062\068\098\061\155\175\096\189\071\098\003\245\094\063\222\031\028\252\251\206\130\093\080\030\235\131\007\200\229\255\007\050\178\255\207\017\186\161\214\253\221\134\166\001\050\125\242\015\113\038\127\128\196\122\220\049\234\238\137\000\235\036\232\056\199\058\005\107\126\035\059\097\205\088\126\237\149\245\024\096\074\156\097\197\095\138\038\100\039\212\021\196\001\086\036\182\030\156\107\177\252\070\238\204\044\212\014\168\091\018\199\088\113\066\221\156\220\096\232\065\081\068\092\099\069\223\187\053\086\249\133\190\192\041\053\075\114\003\215\039\196\066\229\245\152\235\153\118\064\205\061\017\096\197\033\117\043\114\195\214\000\014\010\115\249\031\228\196\214\119\243\189\160\135\088\061\158\154\225\022\020\047\228\255\056\157\083\060\034\223\013\122\184\037\066\061\241\155\030\166\164\135\225\022\020\135\218\254\066\051\179\150\111\069\251\134\253\083\249\063\080\058\070\214\240\058\111\028\192\209\176\072\129\071\246\236\012\238\027\246\141\136\075\012\176\098\102\045\055\175\107\000\183\064\046\255\205\082\224\200\090\190\096\191\150\245\158\183\232\178\226\001\195\182\061\091\007\112\176\096\044\255\131\228\088\225\145\181\044\248\082\216\043\032\046\049\194\058\137\117\188\064\058\007\112\176\112\042\255\040\057\010\060\178\061\029\039\246\136\136\075\012\176\206\204\090\142\078\197\206\001\028\108\176\144\255\086\114\020\056\103\131\025\249\098\088\251\148\152\098\128\117\046\172\225\075\252\115\012\119\194\038\110\241\057\254\194\231\228\042\127\071\122\065\246\134\053\221\090\169\164\080\219\092\224\148\053\011\178\019\195\222\176\105\170\237\227\084\225\054\203\084\254\111\156\139\015\031\013\172\072\087\023\017\238\101\016\234\233\215\235\001\054\049\179\029\199\166\142\225\032\104\038\086\249\052\092\067\251\196\189\109\220\093\095\104\000\131\007\112\048\068\064\076\177\237\105\012\101\134\115\154\047\200\065\024\190\024\006\009\085\014\050\193\239\056\132\059\092\162\107\060\215\011\049\220\011\012\019\017\099\149\195\056\002\252\129\142\027\044\208\177\196\140\166\087\228\171\217\219\000\031\197\215\000\031\205\167\031\224\063\092\215\222\064\009\219\220\195\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["clock"] = { fileName = "clock-53a28905cb88.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\146\073\068\065\084\120\156\237\152\141\081\219\074\020\133\207\173\000\165\130\200\021\068\169\224\153\010\032\021\068\174\224\065\005\200\021\224\084\016\083\193\035\021\032\042\192\084\128\168\032\114\005\122\223\142\145\208\162\127\219\025\038\051\124\051\103\206\000\123\207\221\043\175\100\108\211\095\206\199\000\239\205\199\000\037\069\081\068\216\025\154\107\071\128\034\228\216\160\028\057\110\209\189\153\109\240\131\057\104\000\054\029\074\186\066\115\073\161\166\145\073\074\037\045\205\044\211\158\024\154\012\027\015\176\127\081\162\227\144\072\250\193\032\057\062\137\201\003\176\249\088\210\053\010\208\049\201\209\037\067\172\053\129\073\003\176\121\119\092\018\181\179\069\169\118\103\060\019\098\051\153\128\186\080\082\168\157\206\209\092\210\009\106\035\161\110\137\143\194\208\032\108\032\192\174\081\172\038\207\200\053\093\107\002\100\198\162\078\210\103\244\150\181\118\175\070\142\247\098\104\016\154\253\196\098\249\184\043\238\054\190\194\247\134\236\068\210\005\058\065\117\214\100\047\240\094\012\245\242\210\224\010\213\113\155\159\211\096\131\031\012\061\034\044\085\115\136\165\153\037\234\161\119\000\130\099\073\063\081\157\071\228\054\159\227\157\080\059\151\244\031\114\124\099\125\170\030\088\031\096\169\164\047\168\206\194\122\142\103\231\000\047\129\079\200\121\201\022\133\004\230\120\047\212\255\198\002\228\200\169\249\132\247\066\141\091\159\201\127\037\114\052\179\142\158\125\003\036\242\143\206\022\205\009\218\224\131\080\095\096\021\212\117\246\170\067\089\132\165\242\135\088\090\199\081\106\013\037\036\212\238\234\215\185\036\100\133\143\130\140\002\171\160\182\181\087\027\148\038\242\047\158\099\102\047\143\229\058\173\161\004\172\037\125\071\037\207\102\022\106\002\100\020\088\005\245\134\141\134\242\076\254\035\246\198\204\098\189\161\053\148\226\039\044\212\043\011\235\185\145\218\032\163\192\042\168\055\108\052\148\199\242\031\032\025\017\051\220\195\144\007\133\017\246\128\074\182\020\006\248\036\200\041\176\010\050\026\189\134\032\034\199\078\080\201\087\098\054\120\069\035\148\162\068\254\249\251\069\209\057\062\009\114\010\172\130\140\070\175\033\136\184\197\206\080\201\037\049\043\188\162\017\074\081\042\233\031\084\178\176\137\199\199\065\078\129\085\144\209\232\053\004\017\177\252\099\116\111\102\115\213\104\132\082\148\202\031\224\212\006\222\132\218\032\167\192\042\200\104\244\026\130\136\185\164\059\084\114\111\035\006\120\194\066\189\050\179\150\199\215\016\228\020\088\005\025\134\077\130\136\008\123\064\037\027\098\190\226\021\141\080\138\014\110\236\032\198\203\129\133\253\129\163\232\253\224\096\125\111\193\088\136\201\177\019\084\103\097\019\135\032\167\119\063\222\015\014\214\103\242\223\064\102\182\223\017\138\229\223\128\037\011\027\057\004\025\017\246\128\074\030\169\117\191\171\104\027\032\213\017\110\098\007\089\177\014\024\130\250\185\246\184\137\083\249\003\044\108\068\179\046\200\139\181\231\016\045\181\247\054\098\128\011\236\026\149\252\162\232\028\223\027\050\099\249\027\041\249\070\246\045\222\010\117\238\111\103\168\228\146\245\043\188\162\109\128\008\123\064\037\057\069\159\240\131\032\055\086\115\136\222\108\106\126\099\001\042\249\202\250\013\094\209\024\192\065\097\038\255\070\094\216\192\203\061\006\114\099\249\067\060\155\089\168\022\198\174\053\212\128\226\181\252\127\167\051\138\103\248\193\144\125\142\173\197\213\071\049\185\169\090\096\221\019\022\234\149\031\172\189\192\061\012\053\160\056\084\243\003\205\210\058\062\021\029\027\250\039\242\255\161\116\204\172\229\113\222\058\128\163\037\036\071\167\246\230\012\030\027\250\070\216\029\010\080\201\210\058\046\094\223\000\046\032\147\255\110\154\163\153\117\124\192\062\148\151\158\079\200\121\201\022\133\093\061\059\007\112\016\024\203\191\145\028\027\116\106\029\129\251\066\175\000\187\067\017\170\179\176\158\007\072\239\000\014\130\019\249\071\201\145\163\083\059\210\113\162\071\132\221\161\000\213\089\090\199\209\041\025\028\192\065\131\181\252\167\146\035\071\043\026\044\241\189\033\251\010\187\064\001\170\115\099\045\031\226\223\098\104\016\154\184\240\021\250\142\222\146\105\247\029\233\013\062\026\050\093\086\034\041\084\147\027\116\065\102\142\247\098\104\052\052\077\212\060\078\037\174\089\170\215\175\215\183\108\096\131\187\186\008\115\015\131\080\175\095\175\007\168\141\165\013\028\155\058\134\038\193\102\098\237\094\013\183\161\099\226\158\054\238\170\175\053\129\201\003\056\024\034\192\046\080\215\171\049\149\037\090\177\249\028\159\132\161\189\097\144\080\187\065\206\209\103\052\133\103\116\139\220\198\051\237\137\161\163\192\048\017\054\215\110\024\071\128\190\032\199\035\202\145\227\022\165\108\122\131\031\204\209\006\120\047\062\006\120\111\254\250\001\254\007\157\085\230\064\012\228\249\033\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["cloud-data-connection"] = { fileName = "cloud-data-connection-0df1ea91a19f.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\035\073\068\065\084\120\156\237\152\225\085\218\080\024\134\223\111\002\211\009\138\019\168\019\052\076\096\058\129\113\130\210\009\138\019\104\039\040\078\032\078\096\152\160\056\065\217\192\048\001\125\238\073\099\001\073\184\225\094\074\061\135\231\156\231\188\127\228\187\223\171\049\004\076\239\156\099\129\067\115\044\112\104\142\005\214\089\044\022\151\068\134\169\164\158\042\102\170\028\227\189\153\149\100\020\012\163\192\226\025\113\139\061\181\083\226\128\018\247\100\048\134\065\176\120\066\184\197\115\117\099\138\125\011\252\107\196\040\240\064\100\184\011\083\236\091\064\137\160\002\044\159\017\174\192\058\143\120\199\098\133\128\159\059\039\082\073\067\073\039\184\204\189\153\229\218\145\208\002\191\136\158\254\242\140\003\022\042\180\001\126\062\033\010\073\103\184\204\005\175\153\146\157\049\236\004\075\100\196\045\246\244\150\190\053\044\095\195\235\123\170\046\157\019\172\249\206\235\006\100\103\012\189\224\224\132\248\129\025\110\098\098\102\169\060\096\150\155\241\128\053\019\243\124\237\058\094\005\056\048\033\158\240\028\155\232\219\150\223\126\013\243\082\085\243\150\025\224\196\058\094\074\190\005\238\136\047\184\206\004\167\056\230\224\066\158\048\047\213\219\002\053\099\188\054\207\059\147\097\043\013\135\077\048\231\144\153\118\160\097\230\050\110\249\011\159\249\134\173\112\216\080\210\055\172\121\102\240\057\025\004\115\167\196\025\054\081\112\078\159\108\197\176\021\014\042\036\125\194\154\190\117\184\092\218\096\118\170\138\158\170\247\137\043\092\230\218\204\070\106\193\176\021\014\089\016\203\124\096\104\073\070\135\163\006\196\045\214\060\114\086\070\054\226\083\096\038\233\035\214\156\154\199\181\185\011\156\149\016\047\088\051\227\172\083\178\017\195\086\024\058\038\046\177\230\043\067\239\200\189\192\121\011\162\102\206\089\009\217\136\079\129\161\086\255\137\075\236\091\199\251\181\015\156\149\017\015\088\051\177\045\111\112\062\005\018\098\166\213\183\126\199\080\213\053\058\037\131\225\156\075\098\168\213\055\203\027\051\027\170\133\173\005\028\012\079\213\126\223\222\007\115\236\081\160\036\027\241\042\224\160\196\080\171\151\210\190\249\204\242\099\178\021\239\002\014\074\164\146\070\090\189\043\197\198\253\230\115\159\229\029\157\010\056\040\145\016\185\170\107\213\121\134\161\184\165\167\088\168\250\032\084\146\094\116\046\224\011\069\023\196\043\044\181\151\179\246\050\212\193\254\239\183\000\187\095\017\035\173\146\211\225\158\140\138\097\052\088\060\033\030\048\213\102\010\085\119\151\146\140\066\236\002\079\068\170\118\010\010\244\201\040\024\070\129\229\115\085\159\153\125\184\182\045\143\201\190\188\041\192\034\169\170\203\032\193\016\030\113\168\234\217\233\014\047\049\132\018\221\229\087\104\137\077\005\094\136\004\067\057\181\063\143\221\204\060\039\126\098\040\037\051\063\144\175\108\042\080\018\039\024\202\169\197\047\048\103\102\066\190\178\169\064\170\234\155\129\019\012\193\205\184\193\018\111\049\195\016\230\152\081\160\208\018\134\081\160\120\174\255\225\159\056\004\074\020\090\253\002\096\019\019\219\242\033\165\011\177\011\036\196\024\155\074\076\208\093\006\037\025\005\195\232\080\036\023\143\014\170\158\086\029\083\028\177\248\072\145\217\075\129\127\201\177\192\161\057\022\056\052\239\190\192\111\000\028\034\064\109\082\174\135\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["coins"] = { fileName = "coins-ea38cebb9a5c.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\128\073\068\065\084\120\156\237\151\219\113\219\072\016\069\187\055\001\194\017\024\142\064\216\239\253\088\042\002\065\017\008\140\192\010\065\202\128\142\128\100\004\162\034\088\170\106\255\013\069\176\080\006\096\002\198\158\054\030\158\001\192\023\008\150\075\101\159\170\083\183\064\206\244\076\227\069\073\229\157\243\187\129\159\205\175\213\064\081\020\161\136\252\141\145\099\128\046\057\166\142\047\170\154\201\133\056\216\000\155\014\136\027\076\068\100\042\195\216\136\200\082\068\158\105\038\039\071\099\111\003\108\254\051\241\032\221\179\060\148\028\031\104\226\011\057\010\189\013\176\241\128\088\096\140\151\096\141\051\029\225\106\236\106\224\137\136\177\143\023\220\072\121\127\167\108\034\019\007\230\134\082\062\027\230\084\202\103\166\143\053\115\111\201\179\080\244\096\003\137\148\103\223\101\139\115\092\178\104\038\039\064\189\080\202\231\231\030\039\232\050\083\213\165\156\065\095\003\255\018\127\097\205\043\078\089\040\039\007\067\221\128\216\136\200\021\214\216\067\029\147\131\233\107\224\027\225\126\254\073\079\060\235\187\160\118\040\034\255\097\077\070\237\079\228\096\020\061\088\164\032\092\062\233\229\026\120\083\213\080\206\064\209\131\069\010\194\037\197\107\029\231\022\250\007\035\172\185\200\045\084\016\109\114\156\227\074\079\188\026\148\011\069\228\014\239\049\064\151\091\234\173\201\193\028\219\128\075\138\107\076\241\149\013\100\226\192\244\080\202\007\053\194\024\035\236\227\153\185\049\121\022\067\026\024\131\103\076\104\032\039\207\226\152\006\182\056\193\049\176\090\015\108\124\078\142\194\049\013\124\192\024\019\217\253\171\122\136\023\092\010\183\030\155\207\201\209\080\244\096\255\005\209\192\130\205\024\190\010\165\188\167\167\082\102\040\034\031\209\229\013\051\041\159\145\141\144\148\200\228\066\040\122\176\201\130\104\096\241\206\152\099\161\084\064\220\096\040\101\211\134\125\022\161\145\098\142\198\070\202\198\237\225\174\063\059\136\162\007\139\158\221\000\037\238\136\184\114\008\107\147\165\087\228\094\020\061\088\188\032\092\110\041\100\005\015\194\212\152\088\096\128\099\144\227\076\247\172\127\076\003\198\028\031\117\207\165\101\218\130\072\228\050\044\089\123\070\118\080\244\096\035\005\209\135\109\222\174\198\070\090\048\101\065\036\210\207\027\174\043\141\156\026\041\105\243\034\034\064\035\174\252\136\125\244\054\161\232\065\209\130\216\133\045\110\175\213\006\134\219\162\079\216\230\011\218\162\041\121\052\212\139\136\068\068\062\099\027\059\129\107\178\225\212\006\222\084\053\020\007\134\127\037\034\172\121\197\132\113\041\057\024\234\070\196\082\202\063\075\106\082\234\254\073\054\040\122\048\177\221\192\035\222\163\017\083\096\035\014\012\255\070\040\214\092\107\107\204\080\168\061\149\242\047\216\154\130\218\127\144\013\238\194\223\097\082\065\052\048\161\051\198\133\225\222\120\184\214\203\053\208\217\143\119\096\048\169\032\026\024\223\025\227\194\112\111\060\164\056\211\113\110\161\005\090\054\080\215\219\143\119\096\048\177\032\026\024\223\025\227\194\112\111\188\195\028\087\122\098\035\148\139\136\059\188\199\014\212\243\246\227\029\024\020\040\136\006\198\119\198\184\048\220\027\223\067\038\229\043\212\052\182\148\076\073\155\027\017\019\052\226\202\080\246\192\092\037\026\188\003\131\162\057\081\023\053\110\153\179\038\123\097\252\161\006\070\133\189\120\123\246\014\012\246\099\155\189\065\151\057\062\106\207\047\049\227\219\013\108\113\130\099\208\169\197\030\188\061\123\007\006\251\137\136\175\216\038\071\187\026\027\113\096\188\215\000\223\043\031\037\082\222\014\055\056\132\103\092\082\106\077\173\078\125\162\193\059\168\097\078\034\229\027\160\077\206\252\015\100\003\099\011\162\129\239\155\154\124\021\016\049\134\082\190\077\130\202\043\052\094\049\175\076\049\019\158\021\074\228\228\119\168\177\179\190\225\029\184\048\111\042\156\005\241\255\054\121\083\213\080\028\024\103\139\077\176\230\090\091\087\105\040\212\158\138\255\059\176\165\118\064\054\040\238\133\034\015\242\227\149\022\083\096\035\014\124\191\017\255\095\205\020\103\090\189\105\134\066\221\136\088\160\101\205\139\170\078\197\225\096\003\135\096\161\152\120\194\054\115\092\233\137\141\080\047\034\238\240\030\219\220\082\111\077\054\156\221\128\193\162\075\041\023\237\035\019\238\235\074\099\203\038\082\210\230\069\196\004\141\184\050\148\126\086\170\154\072\011\197\081\096\051\075\217\221\196\185\172\180\103\243\198\104\013\024\052\097\103\112\041\063\206\234\185\108\049\097\243\107\178\151\081\027\168\169\026\073\100\132\223\001\114\047\023\105\160\134\070\002\034\198\080\202\183\073\080\121\133\198\043\230\149\041\102\194\179\194\198\115\242\040\020\223\053\191\027\248\217\188\251\006\254\007\188\133\213\064\215\168\029\203\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["crown"] = { fileName = "crown-f7fa98a1860d.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\049\073\068\065\084\120\156\237\150\141\113\218\064\016\133\223\086\128\082\065\068\007\118\005\033\029\224\014\232\032\162\130\224\010\032\029\184\003\232\192\162\130\164\131\224\010\044\085\224\124\023\124\088\135\078\063\158\129\040\158\209\055\243\230\101\184\219\093\061\233\046\099\211\007\103\012\048\052\099\128\161\025\003\012\205\024\096\104\198\000\077\188\188\188\044\036\173\145\099\105\102\015\186\002\087\009\192\195\167\146\126\162\004\057\010\116\075\136\131\046\204\181\002\060\098\051\133\228\004\248\138\095\020\067\023\133\135\207\176\053\138\177\036\196\006\191\024\181\000\060\192\066\210\119\148\032\055\240\065\061\161\054\085\120\116\206\041\208\045\061\015\234\009\061\023\058\190\016\087\187\164\118\135\159\136\005\120\198\018\228\217\080\180\196\059\161\246\017\155\233\141\018\057\038\200\211\251\040\209\111\141\101\200\083\080\251\009\063\097\040\128\162\002\155\160\042\185\164\059\138\221\090\020\234\050\108\141\170\044\145\163\246\059\189\054\120\020\122\037\216\022\205\020\082\082\231\214\078\196\002\228\146\190\160\115\014\058\134\248\133\007\080\147\170\126\116\246\102\054\019\176\158\043\236\089\160\091\214\015\058\131\189\055\216\022\165\170\179\183\215\158\030\067\001\052\088\233\120\007\098\020\104\073\147\007\085\160\230\017\155\233\141\018\221\176\239\032\096\061\149\244\011\077\144\167\118\148\216\183\208\241\107\037\040\198\189\153\173\084\193\080\000\077\230\216\022\181\177\161\209\018\119\251\051\108\141\170\184\144\027\252\068\215\062\214\221\090\134\218\184\099\255\014\063\017\011\144\074\250\141\186\200\197\003\160\071\148\032\207\222\206\062\179\135\222\185\234\071\233\043\114\015\063\083\055\083\123\253\170\030\067\053\024\228\026\079\144\231\030\101\168\250\091\140\018\221\156\015\241\208\055\085\253\040\197\112\125\054\232\059\242\148\244\077\240\000\067\053\024\148\043\124\083\119\232\032\105\135\062\163\038\150\012\217\224\141\208\059\195\214\168\137\039\052\071\169\194\163\188\183\200\151\053\084\131\033\043\133\233\239\141\203\195\239\009\255\222\161\047\232\156\189\069\006\196\160\079\174\134\030\104\078\159\130\061\043\069\158\065\103\024\170\065\241\028\107\076\207\250\006\251\134\060\037\186\097\207\065\061\160\062\085\253\040\253\160\062\195\255\194\158\092\097\200\059\214\119\120\064\083\128\084\225\069\046\040\254\132\159\096\207\066\199\115\090\160\140\245\029\222\155\215\250\149\142\255\001\184\250\007\085\096\253\025\115\107\158\169\069\094\080\052\128\131\006\005\054\065\158\169\069\026\092\003\102\167\010\095\096\201\236\004\175\209\022\032\087\143\079\120\013\152\061\199\182\200\179\183\202\017\174\210\022\096\165\030\151\232\026\188\103\118\091\128\222\111\225\210\048\059\087\207\175\223\022\032\085\120\014\011\154\004\023\249\090\048\251\025\075\144\103\106\013\247\175\049\128\131\070\005\054\065\158\169\053\052\186\020\204\076\021\190\184\146\153\009\030\165\043\064\174\158\159\242\082\048\115\142\109\145\103\111\045\071\183\043\192\074\061\047\211\165\120\239\204\174\000\231\111\099\008\090\191\122\087\128\084\225\121\028\130\169\181\220\187\214\000\014\066\020\216\004\013\193\147\153\165\106\193\080\043\004\088\232\248\055\207\191\014\081\162\005\001\118\120\035\157\001\254\119\198\000\067\051\006\024\154\049\192\208\140\001\134\230\195\007\248\003\181\184\085\064\117\072\051\062\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["device-floppy"] = { fileName = "device-floppy-33610d11ec52.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\053\073\068\065\084\120\156\237\152\139\081\027\049\016\134\087\021\248\210\065\220\001\029\224\084\016\082\001\114\009\233\032\084\144\116\016\167\002\156\010\056\087\000\037\164\003\206\021\040\159\130\037\044\223\158\188\118\114\024\038\254\102\118\254\153\125\252\235\053\224\007\078\222\056\231\003\078\205\249\128\083\243\127\028\016\066\184\070\188\136\092\016\013\241\047\233\136\207\206\185\133\028\065\245\000\030\120\131\220\018\051\025\159\185\059\226\136\125\007\220\033\051\121\057\230\238\192\035\006\015\224\193\123\017\249\078\188\052\115\119\192\017\181\003\090\017\185\036\018\063\137\047\152\063\160\177\030\144\012\249\065\175\008\237\189\126\082\094\244\039\105\238\140\071\012\046\197\252\017\105\136\196\212\057\247\075\054\080\015\072\134\218\160\087\132\118\181\159\180\151\191\056\226\143\137\006\198\001\201\096\086\244\082\174\214\119\161\125\176\159\146\151\035\143\200\038\187\096\026\144\012\070\069\047\229\106\125\023\218\171\253\148\189\028\113\068\097\178\013\134\001\201\096\082\244\082\046\234\135\130\093\225\023\193\210\203\129\071\244\076\018\152\005\036\131\065\209\075\185\168\031\010\118\133\095\002\091\047\253\035\058\218\223\161\061\084\147\008\070\001\201\096\080\244\082\238\144\009\113\012\107\236\026\084\005\111\047\059\071\208\095\236\079\168\201\008\038\001\201\048\095\244\082\158\137\200\146\056\244\136\053\113\133\093\043\021\240\175\238\079\168\201\008\243\038\131\177\096\189\105\191\154\140\048\111\050\024\011\214\155\246\171\201\008\243\038\131\177\096\189\105\191\154\140\048\111\050\024\011\214\155\246\171\201\008\243\038\003\013\070\175\017\047\079\223\031\034\015\196\002\139\031\168\009\060\002\146\097\214\033\061\212\100\132\121\147\193\054\140\052\200\045\049\019\157\086\068\062\097\213\161\085\240\050\237\087\147\017\230\077\006\219\048\114\135\204\164\078\139\213\007\180\010\094\001\201\048\227\144\030\106\050\194\188\201\032\065\187\151\157\055\159\010\115\055\240\209\032\129\095\064\050\244\171\251\213\100\132\121\147\065\130\246\086\148\239\015\194\199\000\226\027\241\145\072\172\156\115\051\169\128\095\064\050\244\171\251\213\100\132\121\147\065\130\246\071\164\033\018\083\183\249\254\064\237\002\185\039\018\029\181\119\232\032\204\152\246\171\201\008\243\038\131\004\237\029\050\033\018\083\055\124\192\154\090\131\014\194\140\105\191\154\140\048\111\050\072\208\222\074\249\043\180\036\110\136\200\087\098\038\207\172\220\043\252\021\242\242\150\255\136\035\140\180\082\254\020\052\086\110\207\179\031\193\043\032\025\102\212\253\106\050\194\188\201\096\027\070\026\100\073\092\018\026\043\226\010\171\014\173\130\087\064\050\204\056\164\135\154\140\048\111\050\208\096\212\139\254\081\098\033\070\240\048\237\087\147\017\230\077\006\099\193\122\211\126\053\025\097\222\100\048\022\172\055\237\087\147\017\230\059\100\066\036\166\110\243\186\062\054\236\190\064\238\137\196\224\251\070\237\128\086\202\063\198\037\113\227\054\255\090\028\011\246\190\151\167\247\141\043\034\177\114\003\175\092\181\003\188\216\095\215\199\102\238\006\094\000\006\015\136\112\068\043\229\079\225\020\172\220\192\179\031\217\119\064\131\044\137\083\029\177\034\170\239\027\142\216\011\135\120\121\126\093\159\016\099\178\038\030\136\005\015\124\033\123\048\029\240\154\057\031\112\106\206\007\156\154\055\127\192\111\233\171\156\064\190\067\071\198\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["device-gamepad-2"] = { fileName = "device-gamepad-2-f070b492c2ee.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\116\073\068\065\084\120\156\237\152\065\110\034\071\020\134\223\147\162\108\221\179\200\190\057\129\219\039\112\115\002\227\019\012\068\217\155\089\100\061\176\143\052\204\058\082\066\159\192\248\004\224\019\152\044\179\026\178\203\034\018\237\109\164\017\243\085\119\087\187\010\010\012\054\054\178\134\079\250\252\039\211\175\234\213\003\202\246\140\202\027\231\056\192\161\057\014\112\104\142\003\028\154\239\111\128\197\098\017\017\023\024\139\072\042\101\198\242\116\166\152\227\008\111\084\117\038\059\160\184\053\028\254\061\049\192\008\095\138\161\136\244\117\203\065\182\026\128\131\039\196\159\104\242\053\200\177\163\170\035\114\035\143\014\080\029\126\140\017\190\054\029\085\029\202\006\054\014\192\225\205\161\239\048\022\159\123\028\074\249\185\157\209\100\038\079\160\218\063\193\084\068\090\120\138\203\092\178\255\136\012\162\024\164\218\220\188\242\009\186\100\216\101\211\156\220\027\085\191\158\136\092\161\075\142\103\244\155\073\000\197\032\108\216\150\242\115\239\242\153\141\186\228\139\065\223\022\113\141\046\153\170\182\037\192\166\001\198\068\042\015\100\186\102\147\125\067\239\001\113\133\046\013\013\188\011\193\001\216\032\022\145\047\232\210\080\103\003\106\082\121\120\165\046\121\054\145\061\193\222\017\049\017\255\078\252\070\143\095\073\143\117\003\244\068\228\035\090\110\088\220\034\107\168\153\019\017\026\114\158\191\035\247\006\251\015\136\043\180\252\071\143\159\072\143\117\003\076\068\228\028\045\151\044\030\145\230\089\042\229\043\031\161\075\142\166\110\034\001\118\093\071\253\047\196\239\104\249\074\205\015\164\199\186\001\230\068\132\150\134\086\031\159\192\051\151\181\239\196\174\235\168\055\181\102\141\075\067\171\115\088\086\006\096\097\044\254\231\255\158\069\102\179\002\158\231\196\009\134\240\106\093\118\093\071\189\249\255\057\186\052\117\233\157\010\013\208\034\174\209\114\171\170\169\084\240\060\149\242\007\216\009\186\220\099\139\218\137\004\216\117\093\085\063\070\151\190\170\246\196\033\052\064\079\252\011\220\215\165\069\006\234\114\194\030\102\229\021\124\046\236\223\019\255\028\134\027\250\180\200\154\208\000\019\089\115\129\093\168\075\165\124\069\013\043\175\224\115\096\239\136\184\195\088\124\102\244\105\144\053\138\030\044\158\019\102\003\075\067\151\046\206\075\195\025\006\196\021\134\120\199\121\114\178\192\027\128\133\177\108\184\192\175\001\103\104\017\215\184\142\166\058\239\246\242\000\203\139\111\213\185\192\047\009\189\035\226\035\118\209\229\127\252\017\045\125\117\238\228\242\000\061\041\055\177\244\213\041\222\055\244\139\136\083\076\133\123\132\009\046\243\007\254\140\150\027\206\212\034\011\150\007\152\200\022\023\056\004\107\219\034\242\009\035\220\023\029\156\137\255\237\116\198\153\026\100\129\098\013\135\152\019\238\001\026\186\197\005\102\093\091\086\127\245\126\014\230\103\067\155\222\035\210\236\191\032\106\248\243\250\220\245\127\080\019\203\019\046\048\235\018\226\014\247\069\134\061\122\207\164\130\030\083\226\020\045\077\173\046\178\098\001\069\045\226\026\045\183\250\200\005\102\077\066\140\049\194\167\242\055\254\139\035\035\061\103\178\004\125\134\034\242\030\045\031\168\027\144\222\000\061\217\225\002\083\159\016\099\140\208\165\163\170\067\009\192\154\182\172\126\212\114\108\170\234\148\012\194\186\046\241\009\045\153\086\127\185\114\007\152\200\150\023\152\218\132\024\099\132\046\029\093\115\120\011\107\219\178\227\016\172\073\165\236\103\153\082\123\070\122\003\124\033\098\121\160\161\225\183\051\033\198\024\161\075\071\031\057\188\133\061\186\132\251\138\026\114\108\106\096\008\234\035\098\142\053\212\041\033\197\023\003\069\011\194\229\140\154\041\089\067\073\068\220\097\044\062\153\086\111\233\182\176\215\080\252\207\181\097\038\101\223\156\244\160\126\065\212\080\163\132\020\095\012\060\055\139\078\208\242\129\154\001\089\192\243\136\024\099\130\046\153\238\120\120\011\123\014\101\117\136\041\054\213\025\130\186\132\184\195\026\158\023\103\047\190\024\040\026\017\023\232\210\197\012\207\113\128\177\248\100\250\196\195\091\232\059\148\240\016\029\229\019\192\243\084\202\239\142\017\090\254\226\089\066\138\098\065\085\056\198\109\201\244\153\135\183\208\123\040\171\067\108\162\163\213\125\171\007\048\176\081\079\252\111\165\235\200\116\079\135\183\208\123\068\092\224\099\220\208\187\069\022\120\003\024\216\168\045\229\199\229\004\067\244\117\195\207\135\231\064\111\211\247\010\215\241\025\123\244\207\201\130\149\001\012\108\020\011\191\139\072\249\027\226\041\254\131\019\225\031\116\089\060\145\023\132\222\166\103\023\207\209\146\097\176\183\226\155\230\056\192\161\057\014\112\104\222\252\000\223\000\134\012\225\064\104\003\175\020\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["droplet"] = { fileName = "droplet-1146297c6044.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\135\073\068\065\084\120\156\237\152\241\081\226\064\020\135\223\171\224\114\021\136\021\016\043\184\164\002\099\005\167\021\136\021\008\021\008\021\232\085\000\086\096\172\128\080\001\088\193\133\010\184\111\007\215\219\128\192\038\217\209\097\134\111\230\155\223\031\194\190\247\027\022\068\085\142\156\083\129\239\230\084\224\051\086\171\085\034\034\183\152\161\097\130\035\085\205\037\048\193\011\176\124\143\120\192\207\184\081\213\039\009\072\208\002\044\159\136\200\011\238\035\213\128\175\068\176\002\044\031\017\083\236\200\126\022\034\114\065\137\146\108\141\098\016\040\048\036\110\209\229\002\035\220\124\085\070\020\232\145\173\009\082\128\229\019\217\094\114\160\170\125\001\126\222\023\145\123\116\073\053\192\085\106\093\128\229\034\098\142\038\045\051\150\139\201\015\120\092\065\116\209\178\016\094\033\030\087\146\141\009\081\096\076\100\232\098\022\043\200\015\120\092\076\076\209\101\194\227\174\200\198\180\042\192\082\025\049\070\151\129\190\095\157\077\120\124\095\182\175\210\021\143\159\144\141\104\092\128\101\034\098\142\038\045\051\150\137\201\157\240\188\130\232\162\165\196\115\109\120\149\218\020\024\019\025\186\092\176\072\065\238\132\231\197\196\020\093\026\095\165\070\005\088\034\035\198\232\050\208\029\087\103\019\158\223\151\064\087\169\118\001\134\071\196\028\077\090\102\012\143\073\111\056\167\032\186\104\041\241\092\107\094\165\038\005\198\068\134\046\023\012\046\072\111\056\039\038\166\232\082\251\042\213\042\192\208\140\024\163\203\064\061\175\206\038\156\215\151\150\087\201\187\000\195\034\098\142\038\045\051\134\197\100\099\056\183\032\186\104\041\241\092\061\175\082\157\002\099\034\067\203\018\019\006\021\100\099\056\055\038\166\232\226\125\149\188\010\048\036\145\237\239\058\119\012\025\146\173\225\252\030\241\128\046\169\122\124\087\242\045\096\150\079\228\063\175\170\154\072\064\152\145\139\200\047\180\228\204\072\201\189\040\238\133\131\059\178\190\251\046\087\028\062\033\131\193\156\140\024\163\203\185\170\046\100\015\062\005\122\196\003\090\150\028\026\145\193\097\086\073\252\064\203\029\179\134\228\078\124\010\076\136\075\180\140\056\180\071\006\135\089\067\226\022\045\207\204\202\200\157\248\020\152\018\049\090\082\245\120\115\053\129\089\137\084\063\044\094\245\192\123\205\167\192\138\112\073\245\235\010\008\179\246\238\184\247\135\006\014\093\017\046\169\158\010\124\014\163\018\169\022\088\050\043\034\119\226\083\032\151\234\231\115\170\095\087\224\085\003\188\007\038\196\037\090\070\028\218\035\131\195\172\033\113\139\150\103\102\101\228\078\124\010\092\139\200\035\090\074\014\253\073\006\135\089\127\137\008\045\055\122\224\095\145\062\005\058\114\204\191\137\013\028\158\075\245\125\080\096\170\158\095\121\015\193\249\017\241\130\049\090\094\245\192\253\055\248\022\072\100\061\192\229\137\001\055\100\107\056\255\145\184\150\042\169\122\124\088\040\122\193\144\092\170\175\130\161\117\009\206\125\036\174\165\202\051\231\102\228\065\020\189\096\080\068\044\164\250\101\203\048\196\129\214\188\078\239\231\221\099\015\093\150\216\241\061\207\187\128\129\161\049\145\203\118\137\018\135\012\029\144\007\225\028\187\120\132\046\102\249\132\115\010\210\011\197\090\048\060\038\114\217\046\097\088\008\127\014\226\066\214\111\244\025\026\186\024\099\071\214\127\150\118\100\155\037\214\090\222\160\088\155\247\018\019\060\195\016\188\097\086\119\121\131\098\035\040\017\017\125\169\254\230\108\194\008\251\044\095\146\181\105\092\192\066\145\142\176\128\136\252\198\058\252\065\179\248\066\090\160\024\004\138\068\068\134\137\136\116\100\237\025\026\222\112\033\107\039\152\179\120\073\182\070\241\168\057\021\248\110\142\190\192\063\080\033\118\064\000\239\159\203\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["eye-bolt"] = { fileName = "eye-bolt-180504528bcc.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\221\073\068\065\084\120\156\237\150\141\113\218\074\020\070\191\091\129\149\010\034\042\008\169\032\114\005\118\042\176\168\032\184\130\056\021\128\043\176\092\065\072\005\064\005\134\014\148\010\044\042\240\059\059\178\140\132\086\066\252\204\131\204\112\102\206\124\154\129\123\119\175\089\022\155\254\113\046\003\156\154\203\000\167\230\050\192\169\185\012\112\106\046\003\020\188\189\189\245\137\047\024\074\114\207\001\070\202\153\073\202\112\129\169\164\165\153\185\231\131\049\060\008\054\126\071\060\072\010\181\027\169\168\099\144\103\114\111\012\247\226\128\141\111\146\138\062\251\014\098\184\019\108\060\146\244\027\003\060\038\025\094\219\142\071\107\167\001\216\124\044\233\009\155\248\131\110\003\169\114\221\179\163\143\161\114\221\243\013\054\049\048\179\068\029\049\236\004\155\255\073\060\200\207\051\186\099\144\170\003\244\010\197\251\037\221\161\015\215\235\023\185\021\195\173\176\224\019\017\171\206\035\142\089\044\213\030\208\055\148\052\196\031\184\073\066\223\001\217\138\097\043\044\050\037\034\085\089\097\204\002\019\242\096\088\227\150\072\036\093\097\153\132\053\006\100\035\134\141\208\120\072\140\176\140\219\124\068\227\005\233\133\186\059\034\086\126\222\029\011\076\168\121\038\189\080\211\039\102\170\015\113\079\221\152\244\098\232\229\189\225\011\150\089\098\076\195\005\089\131\154\128\248\141\145\252\204\036\125\167\062\035\107\080\223\039\018\229\063\136\101\190\082\179\032\107\120\007\160\081\064\188\096\168\053\043\012\105\148\145\094\168\155\018\145\218\153\209\227\154\244\066\143\128\072\085\253\036\082\229\067\100\100\005\195\026\052\121\034\098\085\185\054\179\153\026\160\038\086\251\021\091\102\096\045\087\037\189\034\073\083\044\147\080\051\032\043\024\086\160\056\086\125\035\143\020\015\201\070\168\155\073\250\134\005\127\240\065\249\015\212\024\111\176\096\110\102\145\090\160\159\171\249\129\101\006\182\049\184\111\128\087\034\192\130\037\069\125\178\021\079\093\207\222\175\087\094\235\019\047\088\144\241\218\039\178\021\234\022\196\023\044\072\169\235\145\031\024\086\160\040\035\174\176\096\065\209\087\178\021\079\093\207\154\007\088\241\090\064\182\242\094\055\211\186\239\095\051\011\085\194\176\002\069\177\142\115\132\038\248\011\051\028\225\045\022\204\109\203\017\042\160\111\172\252\008\058\098\234\038\228\007\134\053\040\074\084\255\153\191\182\255\233\075\188\011\077\003\004\196\002\063\099\065\134\061\243\092\101\005\212\205\084\253\020\124\204\173\227\095\191\011\222\001\028\108\166\079\188\096\153\005\014\172\225\071\133\154\128\152\096\211\016\115\188\165\062\035\143\130\097\035\108\104\072\140\176\076\134\215\214\048\132\131\186\088\156\087\213\255\149\072\116\100\090\007\112\176\153\009\113\131\101\050\028\216\198\023\234\024\176\094\044\233\039\006\120\207\026\137\090\216\058\128\131\166\137\234\095\106\199\024\031\089\036\213\017\096\157\080\249\177\013\208\145\210\187\071\054\098\216\009\154\063\040\255\203\248\072\196\149\105\007\014\194\026\083\034\210\154\191\102\022\170\005\195\206\176\064\172\246\171\114\130\011\076\149\187\100\003\025\233\106\131\226\217\007\175\015\137\017\150\185\167\102\076\054\178\211\000\014\022\138\148\111\244\010\119\037\097\067\003\178\002\061\067\085\143\142\099\110\029\174\091\195\189\096\209\088\249\063\107\159\113\023\122\182\113\212\232\053\037\034\173\089\097\127\243\125\062\246\030\160\128\197\099\237\054\072\207\074\027\163\126\072\140\112\027\025\126\167\118\166\018\007\015\080\192\070\250\132\051\084\158\001\126\195\130\037\142\217\064\162\018\212\189\018\238\189\093\200\168\255\068\126\096\120\082\024\032\085\247\079\111\197\000\149\097\207\097\128\088\124\050\120\133\219\184\103\000\247\222\015\078\062\128\015\134\010\213\241\086\058\215\001\166\068\164\053\043\236\051\064\170\013\206\110\000\054\063\036\070\088\166\118\116\010\206\113\128\087\034\192\130\185\121\142\078\193\057\014\144\106\125\043\053\030\157\130\115\028\032\086\126\043\101\248\192\230\019\181\112\118\003\236\202\063\063\192\127\028\214\138\064\132\004\148\131\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["fingerprint"] = { fileName = "fingerprint-906982dca042.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\005\077\073\068\065\084\120\156\237\152\139\081\227\072\020\069\239\139\000\019\193\202\017\172\137\096\229\008\016\017\172\137\000\019\193\216\017\140\055\130\049\017\000\017\140\136\000\111\004\107\034\024\017\129\247\180\229\214\116\219\082\219\160\153\162\166\106\078\213\173\091\165\247\233\126\250\026\076\191\056\191\007\248\104\126\234\000\155\205\102\132\201\204\086\216\079\225\135\013\192\102\051\073\055\104\132\050\213\010\089\171\214\010\253\195\080\107\253\000\012\245\130\141\231\146\062\161\092\111\163\148\052\055\179\082\061\120\247\000\187\141\127\065\153\250\177\150\116\197\032\238\202\188\025\067\111\134\205\127\194\102\058\206\011\114\252\129\082\172\025\096\136\191\025\067\039\195\198\051\213\103\061\087\059\079\104\129\220\134\086\120\003\181\035\044\147\052\069\127\161\144\087\242\007\248\155\049\116\018\187\013\124\069\003\180\207\029\154\177\137\181\078\096\215\107\138\254\070\175\104\074\237\082\239\192\208\081\088\112\128\125\069\035\020\242\130\010\022\095\225\031\130\161\163\048\192\061\086\160\144\071\052\097\243\021\254\097\028\029\128\205\079\177\207\040\228\206\204\038\106\129\252\075\108\132\114\213\238\088\161\082\056\117\110\240\078\168\159\168\126\206\214\058\225\237\148\028\128\102\003\236\063\228\220\243\047\202\105\092\225\013\228\142\176\047\200\121\138\021\186\182\150\141\209\035\083\189\158\167\036\111\140\119\098\168\019\026\078\084\111\202\243\138\070\052\093\043\128\188\079\216\076\111\099\070\159\057\222\064\159\076\241\000\142\177\037\062\118\134\058\161\225\051\054\066\158\185\153\205\020\064\206\076\245\151\248\061\220\210\111\129\055\208\175\084\252\154\045\201\025\227\173\024\106\133\070\035\204\013\016\050\180\224\236\119\228\056\238\208\082\245\237\226\024\161\137\234\215\230\062\023\244\092\225\091\232\089\096\247\040\100\104\193\186\033\134\090\161\209\076\241\153\125\164\137\107\222\064\206\051\054\066\030\119\139\021\228\149\106\129\252\092\210\003\058\067\158\021\249\023\120\003\121\107\197\095\239\091\114\022\248\001\169\001\150\138\207\216\181\005\031\027\226\005\118\143\066\198\214\177\121\015\117\185\234\111\074\200\021\117\015\248\022\114\102\058\114\242\060\169\001\074\197\247\226\216\130\205\017\159\041\094\228\206\058\094\173\251\080\187\084\124\114\230\022\060\091\196\115\197\067\030\092\037\079\106\128\103\108\132\060\023\052\089\225\091\136\151\074\015\152\235\251\021\186\106\137\125\069\158\039\051\203\181\163\037\046\226\173\123\109\061\232\160\201\006\107\160\062\202\037\252\013\027\032\207\057\041\021\190\101\047\094\017\059\199\183\016\115\199\093\220\019\197\029\228\036\215\247\180\030\116\080\159\108\064\184\194\206\144\227\149\240\000\111\032\126\172\190\087\220\211\122\208\065\125\178\001\225\092\245\027\197\081\016\046\021\064\252\088\125\175\184\167\245\160\131\250\147\026\116\065\121\178\158\112\175\184\167\245\160\131\250\147\026\116\065\121\178\158\112\133\249\091\208\113\078\138\059\182\133\120\178\222\211\122\208\065\189\107\214\185\192\049\168\079\110\128\112\169\244\091\108\131\053\016\139\234\061\173\007\029\212\151\074\044\112\012\234\221\176\157\039\128\120\169\184\255\181\197\031\202\082\113\124\108\045\235\191\123\000\226\019\213\031\178\001\186\182\224\075\234\032\094\042\093\063\083\093\239\185\179\224\067\072\188\084\092\127\069\060\090\195\209\103\128\111\216\000\057\214\196\134\120\003\241\082\233\250\092\241\199\042\234\065\124\166\120\192\071\226\005\030\097\168\021\026\148\074\111\160\194\206\144\103\104\193\047\070\226\015\216\037\242\092\091\112\139\056\200\217\096\033\099\219\173\065\040\211\225\223\006\067\011\214\112\164\006\088\042\253\123\165\084\060\224\021\113\183\233\045\196\103\138\207\224\157\005\183\136\131\156\165\226\053\238\044\200\033\094\042\094\099\110\193\030\028\169\001\166\216\103\228\121\164\184\192\183\016\159\041\222\224\220\130\230\196\115\037\110\017\071\075\142\099\104\187\179\076\124\162\248\047\194\091\098\011\188\193\080\043\020\143\176\103\228\089\083\060\196\183\016\047\176\123\228\121\178\224\007\153\131\156\013\022\114\078\078\133\055\144\178\194\254\068\158\146\156\049\190\133\248\002\187\065\079\200\125\241\043\188\193\080\039\020\119\110\128\080\166\189\123\148\088\212\143\156\082\241\045\112\075\202\002\111\032\167\192\238\081\200\065\094\023\209\130\251\208\188\084\188\129\043\026\063\224\091\136\087\216\025\242\092\016\095\225\091\136\079\177\207\200\179\038\062\196\035\200\123\192\046\145\167\053\175\013\067\157\208\120\129\221\032\207\220\226\251\252\001\187\068\158\127\136\079\241\045\196\007\216\055\020\050\182\221\155\198\067\094\038\254\104\065\103\200\241\098\102\153\078\192\080\039\052\046\176\123\228\121\178\224\062\039\062\081\252\144\085\196\247\127\215\047\149\120\211\120\200\155\136\127\181\168\254\182\076\201\089\234\004\142\013\144\041\190\207\031\105\092\224\013\228\084\216\025\242\092\091\176\056\241\092\135\111\154\177\237\093\133\247\146\028\192\193\006\038\170\255\101\094\161\130\133\087\120\003\241\005\118\131\060\037\057\099\188\129\156\082\241\179\180\034\231\002\239\141\161\094\176\185\076\241\085\114\012\109\247\046\119\144\147\235\240\042\220\146\227\134\239\069\239\001\028\108\176\084\124\134\231\022\060\236\014\114\150\138\159\133\053\057\067\188\023\134\122\195\230\038\138\031\230\131\179\075\206\000\091\235\251\243\242\098\102\153\122\098\232\135\192\006\023\216\013\122\066\005\155\171\240\008\114\038\122\199\155\038\133\161\095\154\223\003\124\052\191\252\000\255\003\200\080\161\079\078\012\116\191\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["hash"] = { fileName = "hash-54cdc444250b.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\056\073\068\065\084\120\156\237\150\093\145\156\096\016\069\027\005\251\173\130\036\014\192\193\056\128\056\024\009\160\004\036\196\065\192\193\058\000\009\027\005\128\130\201\153\135\126\153\106\126\154\033\075\118\139\083\117\235\188\116\021\247\242\244\069\242\201\057\007\028\205\057\224\104\206\001\143\220\110\183\171\136\148\228\078\017\069\209\047\153\193\123\255\200\191\024\208\163\064\238\188\083\232\007\158\196\123\255\072\068\118\131\050\049\106\137\050\082\040\096\019\239\189\197\222\003\114\084\018\165\161\080\134\077\188\247\022\123\015\168\081\074\148\130\066\021\054\241\222\091\236\061\160\071\129\040\009\133\058\108\226\189\183\216\109\000\101\098\212\018\101\164\076\192\038\222\251\041\246\028\144\163\146\040\013\133\050\108\226\189\159\098\207\001\053\074\137\082\080\168\194\038\222\251\041\246\028\208\163\064\148\132\066\029\054\241\222\079\177\056\128\015\093\068\228\055\009\228\035\025\200\079\070\189\201\012\107\006\244\040\144\035\024\024\240\138\039\089\051\096\064\047\228\008\070\006\004\060\201\154\001\023\017\169\201\071\143\024\073\198\128\055\153\097\113\192\018\012\140\081\075\148\217\191\230\189\095\098\143\001\057\042\137\210\080\040\195\038\222\251\037\246\024\080\163\148\040\005\133\042\108\226\189\095\098\143\001\061\010\068\073\040\212\097\019\239\253\018\079\013\160\076\140\090\162\140\148\009\216\196\123\191\134\103\007\228\168\036\074\067\161\012\155\120\239\215\240\236\128\026\165\068\041\040\084\097\019\239\253\026\158\029\208\163\064\148\132\066\029\054\241\222\175\097\113\000\031\189\200\249\022\218\204\192\128\087\060\201\154\001\003\122\033\071\048\050\032\224\073\214\012\184\200\087\123\011\049\042\070\045\081\102\255\148\247\222\195\214\001\057\042\137\210\080\040\195\038\222\123\015\091\007\212\040\037\074\065\161\010\155\120\239\061\108\029\208\163\064\148\132\066\029\054\241\222\123\112\015\160\076\140\090\162\140\148\009\216\196\123\239\101\203\128\028\149\068\105\040\148\097\019\239\189\151\045\003\106\148\018\165\160\080\133\077\188\247\094\182\012\232\081\032\074\066\161\014\155\120\239\189\108\025\240\046\034\223\200\157\063\081\020\125\151\025\188\247\094\034\226\130\066\087\017\169\200\157\043\133\106\060\137\247\222\139\123\192\255\198\057\224\104\206\001\071\243\233\007\252\005\231\213\068\064\095\178\146\233\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["home"] = { fileName = "home-d2579a9d7a67.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\245\073\068\065\084\120\156\237\151\141\113\211\064\016\133\119\105\032\162\131\164\131\116\128\169\128\080\001\086\007\012\021\064\003\144\014\048\021\096\042\192\174\032\041\129\014\098\055\128\248\142\228\132\117\146\158\245\115\073\200\076\190\153\157\157\241\219\123\183\047\063\182\236\246\196\121\014\240\216\060\007\232\163\170\170\011\218\087\042\080\186\251\154\158\157\123\009\192\242\075\251\183\124\164\116\247\149\101\038\123\128\158\229\035\165\103\014\145\053\192\145\229\035\165\103\012\145\045\192\192\229\035\165\103\010\145\037\128\088\190\164\002\157\154\103\008\225\212\044\212\242\126\183\224\144\153\169\204\010\048\102\177\049\179\099\152\028\096\202\066\083\206\028\099\082\128\057\139\204\057\219\197\232\000\057\022\200\225\017\025\021\032\231\197\185\188\006\007\200\117\225\033\057\060\007\005\200\113\081\031\115\189\143\006\152\123\193\016\230\220\033\003\204\049\030\203\212\187\122\003\076\053\156\195\148\059\059\003\076\049\202\197\216\187\091\001\132\065\069\125\192\228\146\126\111\112\255\123\218\103\170\181\027\188\229\254\053\189\166\053\132\193\013\173\160\186\168\048\120\065\191\055\184\255\055\173\181\215\029\059\238\127\073\175\105\013\098\176\163\157\080\157\096\208\058\019\225\236\059\218\210\204\206\169\130\058\100\071\093\083\043\044\190\209\059\193\163\162\245\177\231\108\065\175\113\170\001\231\023\102\182\166\058\067\096\208\117\166\160\125\167\022\054\140\141\221\254\057\236\232\013\240\234\011\176\167\150\156\089\211\107\090\203\164\224\215\048\196\160\117\134\145\159\180\133\141\099\131\213\107\122\003\188\042\090\013\051\078\235\069\138\001\252\164\033\242\210\186\255\233\135\080\122\242\206\130\095\069\171\065\111\220\151\034\197\000\126\210\016\121\099\102\175\168\200\015\234\035\099\215\244\026\230\078\205\236\146\122\067\069\182\238\190\176\003\152\171\104\053\232\141\251\082\164\024\192\079\026\034\223\208\010\042\114\230\238\191\172\003\102\207\105\087\084\164\245\174\194\140\188\047\069\138\001\252\164\033\178\212\083\024\151\243\200\082\079\145\098\000\063\105\136\044\245\020\198\229\060\178\212\083\164\024\192\079\026\034\075\061\133\113\057\143\044\245\020\041\006\240\147\134\200\082\079\097\092\206\035\075\061\069\138\001\252\164\033\178\212\083\024\151\243\200\082\079\145\098\000\063\105\136\044\245\020\198\229\060\178\212\083\164\024\192\079\026\034\075\061\133\113\057\143\044\245\020\041\006\240\147\134\200\082\079\097\092\206\035\075\061\069\138\001\252\118\180\019\042\114\230\007\031\084\232\163\046\100\188\119\030\233\156\118\069\069\246\200\005\189\151\250\112\031\152\110\172\249\168\176\166\062\249\221\163\002\122\069\171\225\117\233\201\120\231\060\047\159\154\217\023\234\130\138\108\061\121\212\072\249\123\088\129\241\210\166\063\172\205\165\244\228\097\047\229\104\128\000\033\054\214\252\045\060\004\091\063\242\211\015\012\013\080\208\214\212\067\133\216\082\023\004\216\209\037\078\013\134\032\075\227\091\145\221\126\101\060\161\114\178\167\174\169\021\139\175\108\032\163\002\252\143\060\007\120\108\158\124\128\063\231\088\199\064\168\093\152\048\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["id"] = { fileName = "id-72582b6fece0.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\151\073\068\065\084\120\156\237\152\141\081\219\064\016\133\247\042\064\148\144\014\220\001\162\002\236\010\066\042\008\084\016\083\001\078\005\033\021\096\042\224\092\001\164\131\080\129\207\021\040\223\014\163\139\214\058\111\248\025\203\038\227\111\230\205\243\113\187\186\183\182\108\060\014\242\193\057\012\176\107\014\003\236\154\255\127\128\166\105\070\216\025\170\069\068\031\087\104\155\036\244\136\162\136\220\133\016\244\241\070\220\001\008\255\021\155\161\093\145\208\148\033\190\227\069\054\014\064\248\091\108\140\246\129\057\067\076\240\030\197\001\008\127\129\093\163\125\226\146\033\102\184\161\055\000\225\071\216\003\234\242\132\046\080\228\034\009\223\042\100\168\133\091\071\068\078\080\139\158\123\026\214\222\019\001\025\104\158\138\200\055\212\242\132\070\052\038\124\080\200\018\197\014\113\021\066\152\074\135\128\012\133\166\009\077\115\124\112\200\082\139\200\061\106\089\132\016\106\233\080\026\096\137\085\168\229\152\166\132\015\014\089\042\076\243\180\036\178\028\227\153\210\000\013\150\161\161\087\211\066\233\103\236\092\184\197\144\242\136\110\104\249\137\023\161\167\022\145\091\084\161\046\009\077\232\141\210\129\250\006\203\176\031\176\140\089\040\212\187\013\010\037\021\166\033\106\041\019\229\057\076\194\013\244\046\177\010\149\232\061\195\212\187\121\204\066\161\222\109\080\040\185\199\106\241\137\180\158\226\006\122\019\118\132\074\172\232\169\240\012\245\013\150\097\063\096\025\179\080\168\119\027\216\062\023\145\031\232\037\124\009\033\220\072\007\250\107\225\031\019\090\031\098\133\198\212\071\233\064\125\131\101\216\055\121\204\066\161\222\109\096\059\138\253\148\186\067\083\225\229\071\051\116\134\090\022\097\237\083\227\181\112\094\131\101\184\158\201\099\022\010\245\110\003\219\075\172\066\045\159\066\008\191\005\216\027\097\015\168\037\177\119\140\191\025\174\233\230\049\011\133\122\183\129\237\132\029\161\150\079\097\243\000\189\123\250\181\112\077\055\143\089\040\212\187\013\108\071\177\183\208\028\093\161\132\174\209\024\181\044\194\030\222\066\231\242\254\055\241\045\170\080\151\132\038\212\071\233\064\125\131\101\216\055\121\204\066\161\222\109\080\040\137\098\095\133\018\139\080\120\246\233\093\098\021\042\209\123\207\080\223\096\025\246\077\030\179\080\168\119\027\020\074\052\192\028\157\160\018\011\052\166\053\225\006\122\245\111\071\168\196\138\158\010\207\080\223\096\025\246\003\150\049\011\133\122\183\161\011\165\231\082\254\042\113\035\027\160\167\150\231\225\215\135\088\033\029\058\074\007\234\221\060\102\161\080\239\054\012\013\113\220\060\102\161\080\239\054\012\013\113\220\060\102\161\080\239\054\012\013\113\220\060\102\161\080\239\054\012\013\113\220\060\102\161\080\239\054\176\093\075\249\115\252\189\036\052\225\184\040\029\056\207\205\099\022\010\245\110\003\219\075\172\066\219\032\113\220\049\158\225\060\055\143\089\040\212\187\013\108\039\236\008\109\131\021\199\085\120\134\243\220\060\102\161\080\239\054\176\093\075\249\115\252\189\172\208\152\227\162\116\224\060\055\143\089\040\212\039\044\135\163\190\087\051\020\100\169\176\037\106\233\189\066\189\112\052\069\177\095\017\078\195\218\179\050\020\100\169\229\013\063\171\076\197\254\176\053\167\105\130\015\014\089\238\177\090\254\114\021\094\240\195\214\008\139\210\185\141\096\142\102\232\023\023\072\248\086\033\195\009\054\021\027\126\133\106\206\127\196\051\189\001\020\046\112\129\093\163\125\226\146\240\051\220\080\028\064\097\136\057\118\134\246\129\059\194\143\241\030\027\007\080\024\226\002\155\138\189\157\134\068\111\155\041\225\103\120\017\119\000\133\033\070\216\024\213\242\252\189\127\219\195\104\232\071\020\133\247\030\225\245\241\070\254\057\192\190\115\024\096\215\028\006\216\053\031\126\128\063\086\191\184\064\108\069\089\120\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["id-badge-2"] = { fileName = "id-badge-2-19ac5b6b3c80.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\214\073\068\065\084\120\156\237\152\141\109\226\064\016\133\103\043\192\233\036\029\028\116\224\084\146\043\129\171\136\043\193\174\040\166\002\231\027\037\032\222\122\061\056\177\099\130\196\039\141\086\179\051\111\126\036\088\036\146\221\057\143\005\110\205\099\129\075\250\190\175\057\094\177\103\172\194\114\026\051\251\151\082\106\108\033\022\091\224\115\248\003\054\133\093\090\104\137\037\023\104\204\236\015\054\133\054\165\180\181\005\088\114\129\158\099\042\029\011\060\113\206\230\199\022\096\064\169\077\056\140\127\151\069\138\056\204\023\014\072\056\140\127\151\098\017\122\249\023\242\021\123\198\042\236\203\048\159\212\166\166\044\240\069\026\027\121\189\164\137\067\159\154\227\128\205\130\102\082\155\186\115\022\056\177\075\217\018\210\196\161\079\099\211\095\147\081\104\036\181\169\219\115\204\165\077\217\235\037\077\028\250\044\209\232\167\022\024\188\094\210\196\161\143\052\066\048\200\041\129\076\116\087\056\082\182\226\188\010\101\165\046\058\153\071\028\135\252\080\048\006\178\198\166\127\244\218\148\125\020\198\160\110\207\113\006\157\204\035\142\067\126\040\024\003\089\205\049\245\203\191\075\217\151\113\012\234\134\243\136\227\144\031\010\034\144\110\205\108\111\031\207\239\006\203\105\177\061\037\027\155\008\053\195\121\196\113\200\015\005\107\195\056\225\060\226\056\228\135\130\181\097\156\112\030\113\028\242\067\193\218\048\078\056\143\056\014\249\161\096\109\024\039\156\071\028\135\252\080\064\120\107\031\175\077\133\149\232\176\023\100\141\093\048\065\119\162\195\206\122\116\225\060\226\056\228\135\002\194\111\028\021\022\049\248\197\156\168\059\113\214\163\011\231\017\199\033\063\020\016\150\248\024\200\114\093\199\177\193\166\112\068\094\113\186\078\250\113\047\117\197\113\200\015\005\132\037\062\006\178\092\183\053\179\255\216\181\037\142\088\141\188\049\064\039\253\184\151\186\226\056\228\135\002\194\197\056\215\197\251\185\080\054\172\043\142\067\126\040\032\092\140\115\093\188\159\011\101\195\186\226\056\228\135\002\194\197\056\215\197\251\185\080\054\172\043\142\067\126\040\032\092\140\115\093\188\159\011\101\195\186\226\056\228\135\002\194\018\031\003\089\174\219\090\249\119\160\195\094\072\111\172\000\058\233\071\158\212\021\199\033\063\020\016\150\248\024\200\114\221\027\071\133\149\232\072\127\226\028\128\078\250\145\039\117\197\113\200\015\005\132\059\142\013\022\113\068\086\113\158\185\162\027\228\159\064\023\206\035\142\067\126\040\032\188\181\248\061\063\098\053\178\198\046\008\116\197\252\019\232\194\121\196\113\200\015\005\107\195\056\225\060\226\056\228\135\130\181\097\156\112\030\113\028\242\067\193\218\048\078\056\143\056\014\249\161\096\109\024\039\156\071\028\135\124\017\252\050\006\175\085\105\129\198\166\255\191\179\054\109\202\254\079\042\045\080\115\028\176\223\200\046\101\207\237\096\001\231\115\137\191\216\051\182\193\110\077\139\237\243\225\157\132\221\053\143\005\110\205\099\129\091\115\247\011\188\003\132\020\166\064\078\149\238\011\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["info-circle"] = { fileName = "info-circle-746cebd8cb4b.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\128\073\068\065\084\120\156\237\152\141\081\219\074\020\133\207\173\000\165\130\200\021\068\084\240\068\005\144\010\034\087\240\160\002\228\010\112\042\136\169\224\145\010\016\021\096\042\064\084\128\168\192\239\219\017\050\090\235\199\094\227\012\147\025\190\153\051\039\100\124\207\189\215\094\047\054\166\191\156\207\005\062\154\207\005\026\086\171\085\130\157\162\084\053\017\074\144\099\137\042\228\184\065\119\102\182\196\223\205\187\022\096\232\088\210\037\074\037\197\010\163\148\084\072\154\153\089\169\061\049\020\012\131\071\216\191\040\215\097\200\037\253\100\145\010\015\034\120\001\134\207\036\093\161\008\029\146\010\093\176\196\066\001\004\045\192\240\238\184\228\234\231\005\021\170\207\120\041\196\048\165\128\186\088\082\172\090\103\040\149\116\132\250\200\169\155\225\059\097\104\043\012\016\097\087\040\083\151\039\228\154\046\020\000\153\153\168\147\244\021\109\178\080\253\106\084\248\040\134\182\066\179\095\088\038\031\247\140\187\193\231\248\222\144\157\075\058\071\071\168\205\130\236\041\062\138\161\081\094\027\092\162\054\110\248\148\006\075\252\221\208\035\193\010\117\151\152\153\089\174\017\070\023\032\056\147\244\011\181\121\064\110\248\010\063\024\244\138\176\066\210\055\212\102\106\035\199\115\112\129\215\192\071\228\188\225\005\197\004\086\248\193\121\237\089\202\127\037\042\052\177\129\158\099\011\228\242\143\142\027\062\037\104\137\255\049\232\155\096\133\252\037\102\054\112\148\122\023\032\036\086\253\236\183\113\183\194\028\255\227\208\063\151\255\228\057\038\246\122\045\183\025\090\096\033\233\007\106\120\050\179\088\001\144\145\074\250\015\057\220\242\011\005\064\125\041\255\138\189\054\179\076\027\024\234\064\241\035\022\235\141\169\133\015\240\140\069\200\081\081\255\005\223\025\234\051\249\023\072\073\198\004\247\048\228\065\097\130\221\163\134\023\010\035\060\008\114\042\236\008\057\014\145\225\056\038\103\137\175\233\091\032\151\127\254\126\083\116\134\007\065\078\170\250\099\133\035\035\163\249\247\206\144\225\106\078\081\195\005\057\115\124\077\223\002\133\164\127\080\195\212\002\143\207\161\096\150\076\254\049\186\051\179\084\045\118\089\224\196\204\010\125\000\204\146\074\186\069\013\119\182\195\002\143\088\172\055\038\214\115\125\013\065\125\170\250\246\137\144\163\066\223\201\040\020\008\089\009\118\143\026\150\228\028\227\107\012\121\080\180\194\214\080\208\121\204\024\148\063\099\017\106\083\017\243\005\015\134\188\209\121\188\031\028\060\126\180\096\027\148\087\216\017\242\032\038\040\167\129\188\209\121\188\031\028\060\190\148\255\011\100\098\225\071\232\006\121\075\144\209\233\181\013\178\018\236\030\053\060\016\227\254\111\077\039\148\162\066\007\120\019\147\179\194\214\144\209\233\181\013\034\082\237\241\038\046\228\047\048\181\061\174\081\114\086\216\026\050\058\189\182\065\068\166\061\174\209\115\236\010\053\252\166\232\012\015\130\156\021\182\134\140\078\175\109\016\113\131\157\162\134\011\098\230\248\154\078\040\069\009\118\143\026\246\186\065\200\057\196\002\207\088\132\026\142\137\089\226\107\122\067\041\044\229\191\145\167\022\120\140\200\088\097\109\042\244\157\156\066\059\064\121\038\255\248\060\153\089\172\013\012\117\160\120\033\255\227\116\073\241\004\223\025\050\086\216\038\059\191\154\148\063\098\177\222\248\073\237\057\238\097\168\003\197\177\186\095\104\102\054\240\173\168\015\050\042\236\008\181\121\033\035\194\071\161\054\151\255\129\210\049\177\158\235\188\119\001\071\079\072\133\078\108\227\012\014\065\125\042\255\247\193\011\058\163\190\208\008\212\037\216\045\138\080\195\204\006\158\188\177\005\092\064\169\183\001\028\021\154\216\192\023\236\247\242\218\243\017\057\111\112\139\199\067\061\007\023\112\016\152\201\127\035\057\150\232\196\006\002\247\133\094\017\118\139\018\212\102\106\035\023\200\232\002\014\130\115\249\071\201\081\161\019\219\241\056\109\131\030\009\118\139\034\212\102\102\003\071\167\097\235\002\014\026\044\228\223\074\142\010\205\105\048\195\247\134\236\075\236\028\069\168\205\181\245\124\137\223\196\208\086\104\226\194\231\232\007\218\164\084\253\055\210\107\124\103\200\116\089\185\164\088\093\174\209\057\153\021\062\138\161\157\161\105\174\238\113\106\112\205\010\213\055\079\041\222\124\012\176\196\093\093\130\185\203\032\022\055\017\074\213\125\198\027\102\182\229\216\180\049\020\004\195\100\170\095\013\055\208\033\113\183\141\123\214\023\010\032\120\001\007\075\068\216\057\026\122\053\066\153\161\057\195\087\120\016\134\246\134\069\098\213\139\156\161\175\040\132\039\116\131\220\224\165\246\196\208\065\096\153\004\075\085\047\227\136\208\055\228\120\064\021\114\220\160\130\161\151\248\187\057\216\002\031\197\231\002\031\205\095\191\192\255\118\182\215\064\199\163\154\124\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["keyboard"] = { fileName = "keyboard-d0300b893f8c.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\057\073\068\065\084\120\156\237\152\225\113\211\064\016\133\119\043\176\232\000\119\144\014\016\021\016\042\064\116\002\021\064\007\152\010\048\021\032\087\128\075\112\007\150\043\112\190\093\229\052\178\178\177\255\249\078\025\125\051\111\119\038\111\165\121\027\039\103\203\042\051\103\089\032\055\203\002\185\089\022\200\205\178\064\110\222\230\002\231\243\249\011\173\017\145\007\084\161\156\116\104\143\054\170\250\155\126\129\162\001\130\087\180\063\168\150\050\105\069\228\051\139\116\116\103\186\192\063\090\045\101\211\178\192\071\186\163\200\033\124\035\034\191\208\028\248\170\170\027\129\241\002\173\136\124\064\137\191\232\027\131\123\122\054\200\245\094\068\126\162\079\040\177\083\213\090\096\188\192\145\086\161\196\090\085\015\082\000\100\123\160\253\071\137\142\108\239\232\023\011\156\105\003\012\012\094\009\016\047\204\231\197\192\015\007\074\129\120\097\062\047\006\126\056\144\192\174\165\063\098\013\059\202\090\025\113\007\063\204\231\197\192\015\007\018\216\071\090\133\140\225\111\048\113\007\063\204\231\197\192\015\007\018\216\029\109\133\140\019\118\069\031\184\131\031\230\243\098\224\135\003\009\236\070\250\227\204\104\176\183\244\129\059\248\097\062\047\006\126\056\080\010\196\011\243\121\049\240\195\129\082\032\094\152\207\139\129\031\014\148\002\241\194\124\094\012\252\112\160\020\136\023\230\243\098\224\135\003\009\236\090\174\159\211\181\244\126\133\174\113\144\254\195\088\043\035\070\215\027\209\253\195\124\094\012\252\112\032\129\125\164\165\112\209\057\061\246\111\113\224\250\053\125\096\114\125\116\255\048\159\023\003\063\028\072\096\119\180\021\050\078\216\021\125\096\226\223\226\214\245\145\031\230\243\098\224\135\003\009\236\070\174\159\211\181\136\216\207\082\136\215\056\161\232\250\070\174\223\063\204\231\197\192\015\007\074\129\120\097\062\047\006\126\056\080\010\196\011\243\121\049\240\059\218\248\229\095\107\185\015\052\195\255\200\120\129\086\046\031\041\183\232\187\150\241\072\249\003\061\162\196\078\131\071\202\070\230\252\080\111\176\068\043\151\175\066\137\236\244\249\183\111\076\023\168\104\091\084\234\018\059\244\200\002\029\221\081\244\002\022\105\132\179\088\250\175\022\087\040\039\246\190\177\071\027\130\111\100\066\184\192\156\088\022\200\205\178\064\110\150\005\114\179\044\144\155\217\047\240\004\171\156\102\064\130\080\156\134\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["keyframes"] = { fileName = "keyframes-a12c3205d421.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\057\073\068\065\084\120\156\237\152\141\113\226\072\016\133\187\035\088\093\004\139\035\088\017\193\161\008\014\071\112\082\004\135\035\088\136\192\108\004\198\017\152\141\000\057\002\203\017\088\142\096\229\008\124\095\131\132\071\012\098\196\122\171\216\031\190\170\087\207\229\215\211\067\139\145\228\178\202\047\206\121\128\083\115\030\224\212\156\007\056\053\127\230\000\175\175\175\099\236\095\020\035\163\064\183\170\186\196\091\080\155\138\200\053\170\208\076\085\023\226\016\202\067\028\061\000\027\126\198\166\178\159\041\031\096\134\111\161\254\009\027\200\006\251\144\137\170\022\248\154\080\030\066\081\111\216\108\042\034\159\209\033\102\170\058\149\026\214\084\216\007\212\080\138\200\144\026\251\125\048\015\209\123\000\054\074\069\228\006\245\033\211\250\040\116\172\091\146\095\226\193\060\068\175\001\216\036\198\086\040\066\013\047\104\036\027\114\105\095\197\010\037\090\031\005\214\047\100\115\207\184\204\180\254\166\066\249\033\130\003\208\060\194\158\144\185\139\125\205\005\110\053\049\246\128\092\042\116\161\245\081\160\166\192\062\033\151\075\242\037\030\204\187\056\056\000\077\035\108\133\098\228\146\105\125\068\026\168\077\197\063\010\005\117\067\220\242\008\043\197\255\166\134\212\148\161\092\058\008\013\096\031\040\149\054\095\104\056\193\061\168\159\099\255\033\151\005\245\025\110\249\072\054\023\196\165\064\137\242\077\133\114\220\067\209\094\104\054\021\255\137\243\149\070\099\188\019\214\229\034\242\055\114\185\098\221\028\183\124\130\093\035\023\119\200\131\249\046\138\060\104\146\138\127\028\030\209\136\070\021\222\009\107\035\044\151\003\231\153\154\133\248\055\237\021\249\028\015\230\046\222\000\044\142\177\021\138\080\195\011\138\105\080\074\015\234\030\185\248\231\057\081\110\124\242\136\159\115\241\135\028\246\201\241\045\173\001\234\133\015\104\032\109\018\085\205\229\008\232\053\146\205\133\112\041\101\243\033\042\242\129\108\206\247\007\212\080\161\011\237\145\227\107\020\109\097\145\109\056\146\054\153\238\060\113\250\066\191\084\252\163\152\211\047\193\045\031\099\119\200\165\119\110\040\090\067\241\004\187\070\046\183\170\154\202\059\160\239\066\252\243\156\105\125\081\200\167\226\063\044\050\237\153\187\003\060\097\003\121\227\094\085\071\242\003\160\119\046\237\039\083\073\239\011\124\013\249\018\251\007\053\244\206\021\089\065\132\125\067\046\023\218\243\166\013\065\255\129\108\222\230\046\127\209\191\194\223\149\255\030\003\024\020\149\034\242\017\053\228\020\036\248\187\161\247\010\027\201\027\207\170\058\144\154\247\228\138\214\080\148\138\255\196\088\080\152\225\223\013\125\173\103\042\109\050\173\111\066\242\169\028\184\073\067\185\162\045\020\231\210\190\217\140\076\235\226\099\161\095\042\254\069\185\215\250\225\064\062\198\238\144\203\189\246\204\141\221\001\034\172\064\031\145\075\162\063\230\069\246\140\236\141\110\047\170\152\159\045\143\080\131\189\241\007\125\114\124\141\162\022\245\194\092\252\055\224\144\133\165\244\160\238\177\111\243\017\061\010\114\251\189\229\049\114\177\061\130\057\190\197\027\192\160\193\024\187\067\046\005\074\212\153\126\031\172\141\176\125\155\095\178\118\137\091\205\013\150\074\155\043\242\057\030\204\093\246\014\096\208\100\130\093\035\151\037\077\046\241\078\088\183\194\070\210\102\187\057\249\004\219\237\123\171\245\027\063\148\239\210\057\128\065\179\133\248\127\006\124\161\153\109\226\065\253\013\150\074\155\091\173\055\039\031\201\230\219\113\121\068\118\180\170\080\142\123\028\028\192\160\105\129\125\066\046\153\238\060\153\168\075\197\127\226\060\082\023\227\150\071\216\019\050\111\120\065\049\053\101\040\151\014\250\012\096\013\075\105\223\212\198\144\198\005\110\053\049\246\128\092\158\145\109\094\225\086\099\121\140\092\046\201\151\120\048\239\066\081\016\154\199\088\046\237\033\042\148\032\099\133\034\212\096\087\206\190\246\002\183\245\055\088\042\109\102\090\255\219\036\148\031\066\081\047\216\036\021\255\136\116\145\105\125\196\058\214\125\037\031\227\193\060\068\239\001\012\054\155\138\255\090\223\101\166\206\149\099\205\055\044\066\013\207\200\061\090\007\243\016\138\142\130\013\167\210\061\196\076\157\015\111\080\095\202\219\155\189\117\180\140\080\030\226\232\001\012\054\029\099\169\112\165\144\081\160\005\027\047\241\022\212\166\034\050\071\021\154\236\214\132\242\016\223\053\192\207\196\121\128\083\115\030\224\212\156\007\056\053\191\252\000\255\003\116\058\120\079\243\000\147\219\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["layers-intersect"] = { fileName = "layers-intersect-67fc1fd92fe4.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\242\073\068\065\084\120\156\237\151\141\081\219\064\016\133\119\043\064\233\000\119\224\014\048\021\132\084\128\210\073\168\128\116\016\167\002\156\010\144\042\176\075\072\007\152\010\148\239\152\156\176\172\213\158\144\044\004\051\254\102\118\118\230\222\189\119\183\252\028\070\229\147\115\030\096\110\206\003\204\205\121\128\064\085\085\183\180\092\068\150\084\070\141\097\079\237\168\181\170\254\166\187\040\053\024\046\158\209\030\168\149\076\067\033\034\223\024\100\079\055\025\059\192\035\109\037\211\082\048\192\053\221\068\169\065\112\249\092\068\126\081\239\193\119\085\093\139\193\152\001\010\017\185\162\034\127\168\031\028\180\163\015\134\220\075\017\249\073\125\165\034\165\170\174\196\096\204\000\079\180\140\138\044\084\245\175\156\000\178\151\180\045\021\217\147\253\133\222\098\204\000\021\173\134\003\006\103\089\016\223\043\223\092\236\003\249\189\014\024\010\241\189\242\205\197\099\200\186\165\229\242\142\239\060\103\086\180\026\246\042\173\133\185\024\033\035\163\061\080\043\153\134\066\058\222\121\206\062\201\000\143\180\149\076\075\193\221\174\233\013\056\187\162\213\176\071\105\045\204\197\000\254\092\102\124\231\057\191\162\213\160\155\119\053\023\003\248\011\113\222\121\244\138\086\195\122\103\214\033\216\046\165\199\059\207\190\094\249\230\098\000\255\019\045\163\034\011\061\120\231\209\123\029\096\129\117\073\219\082\145\214\059\207\158\094\249\230\098\000\191\027\128\236\234\041\176\187\126\100\087\143\152\139\001\252\110\000\178\171\167\192\238\250\145\093\061\098\046\006\240\187\001\200\174\158\002\187\235\071\118\245\136\185\024\192\239\006\032\187\122\010\236\174\031\217\213\035\230\098\000\191\027\128\236\234\041\176\187\126\100\087\143\152\139\001\252\110\000\178\171\167\192\238\250\145\093\061\098\046\006\240\187\001\200\174\158\002\187\235\071\118\245\136\185\024\192\239\006\032\187\122\010\236\174\031\217\213\035\230\098\000\191\027\128\188\167\093\080\145\133\030\252\161\075\129\191\051\031\105\073\219\082\145\103\228\140\222\162\054\029\067\072\231\001\001\228\066\154\031\053\054\212\157\254\255\168\145\002\127\069\171\193\247\146\207\242\165\136\220\083\055\084\164\212\163\143\026\145\023\147\005\065\230\001\017\228\092\102\252\176\023\105\092\234\016\046\088\209\106\008\104\237\101\075\033\205\239\194\020\148\218\241\213\015\180\046\021\225\114\021\173\134\144\214\094\182\100\180\013\117\069\077\065\073\221\112\244\158\110\162\148\009\151\171\104\053\132\120\123\115\121\253\151\243\130\026\195\051\181\163\214\028\185\150\004\222\165\122\015\048\004\226\079\146\223\105\034\255\036\007\116\065\252\073\242\059\077\228\239\105\135\063\014\011\125\195\059\239\065\246\146\182\165\034\157\239\124\010\111\128\066\154\191\156\027\234\078\123\190\243\093\144\187\164\221\083\043\121\165\084\231\165\241\240\006\200\229\003\188\243\041\058\007\008\048\068\033\205\239\194\020\148\058\240\171\031\072\013\144\209\054\212\084\067\148\148\251\206\167\080\042\009\131\228\050\211\059\159\162\215\000\031\153\243\000\115\115\030\096\110\062\253\000\255\000\134\128\144\064\213\184\007\036\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["layout-sidebar-left-collapse"] = { fileName = "layout-sidebar-left-collapse-a8fad92a608a.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\213\073\068\065\084\120\156\237\153\129\109\211\096\016\133\239\038\072\216\032\221\160\027\016\038\032\076\128\179\009\076\000\027\052\076\144\048\001\206\004\100\004\058\065\211\009\204\119\066\054\077\124\182\159\017\197\141\200\039\061\157\116\126\247\242\095\218\038\150\235\118\225\092\023\152\154\235\002\083\243\127\044\080\085\213\123\074\097\102\183\104\142\158\147\035\058\160\141\187\127\161\246\226\168\019\014\062\167\108\209\210\166\161\052\179\119\044\114\164\166\012\045\240\141\178\180\105\041\089\224\013\053\197\081\010\135\047\204\236\014\189\004\214\238\190\177\132\190\005\074\051\123\141\106\190\162\015\004\029\168\013\248\042\074\003\215\059\051\021\136\091\152\217\103\244\022\213\236\221\125\105\009\157\047\070\208\003\101\142\106\110\220\253\135\157\129\239\175\046\016\016\121\075\249\142\106\142\196\190\162\182\232\124\049\066\164\131\097\147\124\099\033\086\202\077\155\001\243\082\000\054\201\055\022\098\165\220\180\025\048\047\005\096\147\124\099\033\086\202\077\155\001\243\082\000\054\201\055\022\098\165\220\180\025\048\047\005\096\147\124\099\033\086\202\077\155\001\243\082\000\054\201\055\022\098\165\220\180\025\048\047\005\096\147\124\053\216\087\148\059\020\196\109\066\105\009\248\042\074\003\190\052\055\109\006\204\075\001\216\036\095\128\181\176\223\135\015\058\063\223\241\086\148\006\124\105\110\218\012\152\151\002\176\169\190\194\078\015\031\220\187\251\194\018\240\087\148\006\124\078\105\145\054\003\230\165\000\108\131\062\044\133\181\015\031\196\175\208\142\218\130\153\138\210\128\175\149\027\164\205\128\121\041\000\091\175\143\203\043\202\022\157\179\246\142\027\180\128\185\222\220\154\180\025\048\047\005\096\235\245\113\249\129\050\071\079\089\123\207\225\003\230\122\115\107\210\102\192\188\020\128\173\215\199\229\035\101\134\158\178\246\011\090\096\069\217\162\115\214\222\179\004\115\189\185\053\105\051\096\094\010\192\054\232\195\082\216\165\254\017\215\096\043\172\189\196\229\124\015\004\088\011\059\093\226\222\221\023\150\128\183\162\052\224\115\074\139\180\025\048\047\005\096\147\124\053\216\087\148\141\241\238\163\002\123\105\009\248\164\220\180\025\048\047\005\096\147\124\099\033\086\202\077\155\001\243\082\000\054\201\055\022\098\165\220\180\025\048\047\005\096\147\124\099\033\086\202\077\155\001\243\082\000\054\201\055\022\098\165\220\180\025\048\047\005\096\147\124\099\033\086\202\077\155\001\243\082\000\054\201\055\022\098\165\220\180\025\048\031\031\115\051\084\115\227\211\061\216\122\036\118\078\109\209\249\098\132\148\118\250\104\113\135\062\250\191\121\180\248\009\173\080\205\222\255\224\209\098\097\167\223\154\083\178\246\142\027\191\206\005\002\150\040\237\244\167\048\005\123\239\120\247\131\161\005\230\148\029\154\106\137\061\090\177\192\145\154\226\104\016\022\041\140\251\022\251\245\047\166\025\122\078\030\209\001\109\056\248\198\006\144\022\120\201\092\023\152\154\235\002\083\115\241\011\252\004\139\131\197\064\031\119\186\207\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["man"] = { fileName = "man-9f2e9ce1cb77.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\250\073\068\065\084\120\156\237\151\225\081\219\064\016\133\119\043\064\238\000\254\229\079\038\076\026\136\092\129\077\005\200\021\132\084\016\083\065\066\005\056\021\032\042\064\110\032\033\029\144\073\001\022\021\056\223\197\028\035\057\210\073\058\047\016\018\190\153\055\111\198\123\179\183\079\058\217\178\202\051\231\037\064\019\235\245\250\024\203\068\228\016\057\174\209\066\085\191\224\166\040\050\131\193\019\236\002\165\210\076\033\034\071\004\041\113\019\172\003\092\097\169\132\041\008\048\198\077\080\100\002\195\103\034\114\142\250\048\083\213\133\024\096\025\160\016\145\119\200\115\137\230\034\226\142\203\103\052\065\158\165\170\166\098\128\101\128\021\150\032\207\129\170\222\008\080\059\196\190\033\079\073\109\132\239\140\101\128\018\219\067\158\003\109\015\112\075\045\193\119\198\050\064\033\245\035\148\163\083\084\162\079\104\138\060\075\253\011\143\080\038\207\249\033\118\016\162\144\250\093\104\098\169\070\087\223\097\029\032\193\114\212\022\098\137\166\004\040\113\019\020\153\067\144\076\154\095\037\022\098\204\131\004\120\076\254\223\000\028\147\009\150\137\200\171\059\197\224\142\214\141\108\142\215\037\062\152\193\001\024\252\061\054\151\250\175\174\005\037\154\019\228\012\239\077\239\000\012\126\136\157\035\231\015\073\033\034\031\008\114\141\119\210\043\192\221\240\087\040\065\143\065\137\198\218\035\068\103\000\134\159\098\023\104\155\091\148\163\215\232\045\242\204\180\229\235\146\094\153\108\238\162\231\043\250\137\082\169\191\071\121\142\232\229\246\104\165\079\128\021\150\160\042\223\145\251\065\186\161\062\023\145\143\200\115\170\170\115\105\160\109\045\159\239\203\230\098\188\065\085\074\234\035\188\149\062\001\074\108\015\121\206\104\122\130\255\134\122\038\245\171\122\073\125\138\255\001\107\115\108\130\060\051\173\220\045\234\011\017\057\070\158\031\170\186\047\001\020\005\161\105\042\155\171\083\162\019\026\230\248\061\119\245\043\228\089\106\203\187\014\107\011\169\191\102\140\085\181\144\010\172\153\098\011\217\236\151\109\215\183\233\012\208\005\027\038\216\010\221\195\166\141\125\089\187\198\170\140\088\090\226\209\052\110\052\020\230\234\028\140\037\009\214\043\232\016\118\110\224\096\184\066\186\143\070\042\061\143\218\016\172\002\228\216\004\121\102\090\121\056\029\172\201\164\231\195\062\004\171\000\115\105\248\122\148\010\125\214\196\096\021\032\147\142\171\203\154\028\011\222\165\024\172\002\164\082\063\223\125\024\235\214\115\018\131\085\128\004\091\161\033\140\008\080\226\059\097\018\192\065\136\053\214\027\134\055\217\219\164\137\131\249\255\173\000\204\087\235\077\057\088\143\197\164\137\131\249\130\003\082\014\214\099\049\105\226\096\190\224\128\148\131\245\088\076\154\056\152\047\056\032\229\096\061\022\147\038\014\230\011\014\072\057\088\143\197\164\137\131\249\130\003\082\014\214\099\049\105\226\096\190\224\128\148\131\245\088\076\154\056\152\047\056\032\229\096\061\022\147\038\014\230\115\175\005\123\200\113\203\124\009\126\079\087\061\022\203\000\169\108\254\059\059\166\012\088\072\133\174\122\044\102\001\158\138\151\000\079\205\179\015\240\011\255\136\086\064\136\082\184\162\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["map"] = { fileName = "map-acd848c88867.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\167\073\068\065\084\120\156\237\152\225\113\211\064\016\133\165\010\114\233\136\018\160\001\160\131\028\021\096\042\224\092\001\003\021\164\004\058\202\165\002\243\045\072\154\219\211\105\037\089\204\236\120\226\111\230\205\122\157\247\158\180\063\227\190\187\113\238\007\120\115\063\192\155\183\125\192\229\114\009\140\239\232\019\018\126\162\047\125\223\103\230\097\134\254\039\020\145\240\129\238\223\093\065\143\118\083\021\007\084\146\081\066\103\030\150\153\187\049\250\051\157\143\204\137\093\007\024\197\045\050\074\104\243\033\091\250\233\082\239\172\150\037\182\020\027\100\148\208\226\033\123\250\233\080\239\172\150\154\061\197\027\200\040\161\233\144\107\250\201\170\119\086\203\200\198\226\087\148\208\087\084\242\013\069\244\128\090\100\148\144\016\081\064\045\154\253\188\127\207\152\080\139\192\203\191\103\252\064\001\181\024\139\019\093\025\255\133\207\019\124\215\243\085\224\099\028\180\116\200\018\171\253\140\009\181\008\248\095\024\001\213\168\098\230\095\240\047\062\128\063\005\070\028\244\128\044\118\247\011\106\017\240\171\000\052\139\071\176\043\063\158\086\103\096\196\065\245\033\135\250\213\034\224\087\001\120\036\051\043\030\193\174\252\120\103\157\035\088\003\227\005\149\028\234\087\139\128\223\012\212\096\119\245\171\069\192\111\006\106\176\187\250\213\034\224\055\003\053\216\093\253\106\017\240\155\129\026\236\174\126\181\008\248\205\064\013\118\087\191\090\004\252\102\160\006\187\171\095\045\002\126\051\080\131\221\213\175\022\001\191\025\168\193\238\234\087\139\128\223\012\212\096\119\245\171\069\192\111\006\106\176\187\250\213\034\224\055\003\053\216\093\253\106\017\240\155\129\026\236\174\126\181\008\248\205\064\013\118\087\191\090\004\252\102\160\006\187\171\095\045\002\126\051\080\131\221\213\175\022\001\191\025\168\193\238\234\087\139\128\223\012\148\096\013\140\255\250\015\074\009\214\192\080\253\216\149\095\045\002\161\213\007\096\145\226\039\020\081\064\037\025\037\116\038\154\153\010\178\135\250\177\043\191\090\004\194\139\015\224\079\082\214\044\110\144\081\066\234\016\058\142\244\191\098\087\223\079\225\017\074\102\015\224\043\009\089\197\022\025\037\116\166\170\249\051\009\095\005\062\174\245\203\063\255\159\177\063\051\039\086\015\128\083\183\094\156\144\016\209\003\106\145\081\066\167\078\115\234\254\229\002\106\049\246\055\127\181\216\114\192\018\179\098\162\129\017\007\045\029\178\149\089\127\139\107\014\088\045\166\034\048\226\160\189\135\172\246\151\236\057\096\087\177\064\085\096\196\065\107\135\236\238\023\090\007\072\184\124\216\085\197\037\116\006\070\028\084\118\011\135\250\091\007\188\235\186\238\025\009\073\116\077\113\011\186\003\035\161\143\072\248\133\226\145\254\217\001\183\198\253\000\111\238\007\120\115\243\007\252\001\228\034\053\079\092\177\146\020\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["menu-2"] = { fileName = "menu-2-b89a6760009c.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\000\219\073\068\065\084\120\156\237\214\177\013\132\048\016\068\209\165\002\150\142\040\225\168\148\043\129\142\088\042\224\126\064\102\206\018\001\026\131\246\075\163\141\095\100\119\246\240\018\160\046\001\234\018\160\046\001\234\222\011\216\247\125\052\179\153\057\083\022\108\234\186\110\177\147\106\128\149\227\172\133\002\192\192\045\170\001\130\211\179\022\218\000\056\183\168\006\024\205\236\203\212\136\141\125\000\044\118\210\095\192\083\074\128\186\004\168\075\128\186\247\002\142\135\108\102\206\148\005\155\046\063\100\000\086\142\179\022\010\000\003\183\168\006\008\078\207\090\104\003\224\220\162\026\096\180\252\011\221\095\002\212\037\064\093\002\212\189\023\112\060\100\051\115\166\044\216\116\249\033\003\176\114\156\181\080\000\024\184\069\053\064\112\122\214\066\027\000\231\022\213\000\163\229\095\232\254\018\160\046\001\234\018\160\046\001\234\030\015\248\001\253\195\066\049\126\201\062\006\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["minus"] = { fileName = "minus-c6ee9041f855.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\000\146\073\068\065\084\120\156\237\207\193\013\131\048\000\067\081\103\130\166\027\049\066\059\105\059\002\027\053\076\144\122\001\032\039\062\032\127\201\242\249\021\093\188\000\232\002\160\011\128\046\000\186\000\232\002\160\011\128\046\000\186\000\232\002\160\187\063\160\247\062\073\250\120\213\059\178\230\189\075\041\179\054\026\001\252\124\213\035\106\006\060\253\171\141\000\154\239\225\017\045\006\084\255\106\035\128\073\210\215\059\026\177\120\047\003\102\109\180\011\056\123\001\208\005\064\023\000\093\000\116\001\208\005\064\023\000\093\000\116\001\208\005\064\119\121\192\031\023\148\022\049\055\151\165\029\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["package"] = { fileName = "package-85bfab9054d0.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\074\073\068\065\084\120\156\237\152\081\110\227\084\020\134\255\011\018\130\167\241\014\234\029\076\087\064\189\132\172\128\026\030\016\188\048\158\087\094\154\190\240\090\087\066\066\072\072\164\172\160\075\112\118\048\221\065\186\131\244\009\132\004\158\239\196\181\149\196\199\201\077\199\205\104\164\126\210\175\127\116\125\255\115\207\073\199\117\220\160\079\156\151\001\062\054\047\003\012\081\215\245\005\086\032\163\012\033\092\226\163\019\208\168\208\248\004\187\066\169\054\089\072\122\203\032\183\248\104\004\052\010\052\158\073\178\079\061\211\110\042\073\151\033\132\074\035\240\193\003\208\120\170\166\241\092\135\049\083\051\200\066\031\192\147\007\160\241\004\123\131\010\148\032\143\107\100\216\062\143\191\209\028\253\192\032\247\248\193\004\116\048\052\127\142\149\040\065\030\115\148\211\212\066\192\254\084\205\039\126\134\060\254\069\223\179\255\006\063\136\128\162\161\145\076\205\013\122\138\060\238\080\065\035\149\028\200\023\216\047\232\043\228\241\014\217\141\094\041\146\168\001\056\056\149\244\039\202\228\243\128\172\241\153\028\034\242\219\084\146\190\013\143\063\193\093\236\028\128\131\019\236\002\021\200\195\026\047\077\028\182\196\055\136\200\255\131\140\047\145\071\137\046\131\083\187\101\112\000\014\255\003\251\014\013\237\185\065\083\138\047\228\064\190\109\060\065\030\171\188\026\166\146\206\145\071\141\126\229\156\159\240\030\001\185\208\192\127\216\103\104\155\057\178\198\043\057\144\155\096\118\159\164\242\153\163\094\158\092\038\214\229\223\232\255\179\255\115\188\071\064\046\020\172\049\143\074\205\143\181\210\026\108\207\212\252\119\201\228\115\143\010\114\183\120\143\125\121\114\001\235\225\046\026\020\172\177\093\204\196\032\200\184\064\185\124\086\247\009\231\079\229\192\049\169\118\231\087\144\015\088\015\119\209\160\112\141\237\099\223\077\120\141\166\156\189\196\055\160\124\130\189\065\005\074\208\078\168\225\246\234\046\026\028\176\061\192\028\157\161\024\108\111\206\153\011\057\080\250\028\043\081\130\060\044\127\134\058\168\021\176\030\238\162\193\033\053\214\065\062\176\148\169\057\248\053\242\176\175\006\063\179\213\246\244\120\204\095\161\083\228\113\135\010\242\021\123\123\231\099\061\220\069\131\252\096\001\046\229\146\126\071\095\032\143\074\107\015\034\246\167\218\253\032\123\064\214\248\076\143\144\169\177\014\174\117\231\175\227\046\026\228\119\022\224\242\009\102\067\124\141\134\190\026\252\134\140\031\145\135\053\094\154\040\191\196\059\168\095\099\029\092\223\056\191\197\093\052\200\071\021\096\091\042\110\084\013\063\136\134\184\065\083\202\046\228\064\221\026\235\096\095\192\122\184\139\006\249\168\002\045\108\207\068\067\218\186\249\028\230\104\074\185\074\059\160\094\141\117\176\063\096\061\220\069\131\124\084\129\109\136\077\176\018\157\160\117\238\081\065\153\091\124\047\212\169\177\014\114\001\235\225\046\026\228\163\010\012\065\252\040\121\119\209\032\031\085\096\008\226\071\201\187\139\006\249\168\002\067\016\063\074\222\093\052\200\071\021\024\130\248\081\242\238\162\065\062\170\192\016\196\143\146\119\023\013\242\081\005\134\032\126\148\188\187\104\144\143\042\048\004\241\163\228\221\069\131\252\070\001\088\168\249\139\193\168\191\199\183\033\054\193\236\011\095\170\053\136\007\172\135\187\104\080\104\137\189\066\219\084\226\069\038\140\244\036\109\097\123\166\230\197\038\083\159\007\226\009\222\099\176\040\005\115\053\079\084\111\008\099\166\102\144\133\028\200\215\088\007\251\220\179\216\150\170\105\060\151\143\125\225\179\039\248\076\014\110\209\022\138\039\216\084\205\155\147\199\018\149\232\154\003\150\120\007\217\026\235\224\250\198\089\092\078\048\171\091\160\004\121\092\163\041\209\037\238\178\081\116\008\014\075\213\124\226\103\200\195\014\176\079\233\006\095\065\166\198\058\184\022\176\021\092\058\199\074\148\032\143\057\202\137\044\180\135\128\162\225\224\076\205\193\175\145\199\059\244\150\131\043\246\214\252\187\131\181\246\141\238\010\157\034\143\059\100\031\068\165\072\014\026\160\133\070\114\053\131\188\066\030\149\250\055\099\165\254\090\203\003\178\198\103\058\144\039\013\096\048\068\130\021\143\026\026\100\031\214\120\105\162\249\037\126\048\079\030\160\133\065\082\113\163\105\228\055\178\088\002\026\005\006\201\068\067\026\190\209\091\230\200\026\175\052\002\001\141\010\131\076\176\018\157\160\117\238\081\065\227\183\248\104\004\244\044\048\200\076\210\055\200\248\139\198\115\061\003\207\054\192\177\120\025\224\099\243\201\015\240\030\215\095\221\064\038\166\237\164\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["palette"] = { fileName = "palette-3060ec4cc24e.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\171\073\068\065\084\120\156\237\152\129\081\227\072\016\069\127\071\128\136\096\069\004\043\034\056\043\130\243\070\112\118\004\246\070\112\034\002\124\017\172\137\192\016\193\202\017\096\034\064\068\112\118\004\190\055\037\201\246\088\146\037\027\221\082\091\197\171\250\245\001\117\247\116\075\195\088\096\250\205\249\028\224\163\249\028\160\100\187\221\070\216\159\104\160\156\000\069\200\145\041\151\099\133\030\205\108\137\191\027\067\023\067\211\161\164\191\209\064\082\168\243\121\068\255\048\076\170\011\049\116\054\052\030\096\019\148\168\031\082\073\051\006\121\194\207\226\236\001\104\126\036\233\030\185\033\250\230\017\141\205\108\141\119\226\172\001\104\222\109\151\068\245\108\080\170\188\137\076\136\070\050\001\121\161\164\080\249\208\067\052\144\244\005\213\145\041\031\034\085\007\012\181\066\003\001\230\238\250\072\085\222\080\194\130\115\157\001\053\035\108\138\254\066\117\140\173\067\077\067\173\176\216\015\108\036\031\119\199\093\227\051\252\098\168\029\074\154\075\250\003\029\051\182\150\033\090\007\096\129\068\249\073\115\136\107\126\064\241\021\094\011\121\067\108\130\034\020\160\084\210\157\053\108\013\226\019\085\215\089\163\216\078\172\115\114\000\138\142\036\253\064\135\188\032\215\252\026\175\133\188\033\182\064\117\196\214\060\196\072\213\245\214\232\198\026\214\107\028\128\098\001\246\138\156\151\108\080\216\084\172\132\220\084\245\091\194\177\052\179\129\026\032\119\164\234\016\238\179\098\138\087\056\053\064\034\255\145\186\230\007\020\090\225\039\033\119\139\053\177\166\198\053\222\008\233\137\252\181\029\183\228\085\214\174\029\128\002\161\242\187\127\200\119\010\204\240\086\200\223\098\077\108\168\019\224\039\161\068\038\255\168\125\048\179\145\142\104\026\096\046\255\120\123\051\179\080\029\033\063\213\133\091\168\132\026\003\073\063\081\073\237\147\051\084\129\228\087\044\212\158\177\029\029\103\196\012\177\009\026\040\039\085\113\202\020\215\022\168\142\216\246\049\019\052\080\078\170\034\095\005\196\100\242\159\194\055\174\063\226\059\012\121\144\020\097\207\168\100\067\082\128\239\032\102\136\045\080\029\177\209\068\017\051\069\017\186\066\075\148\028\092\091\160\058\098\035\070\064\220\012\155\160\146\007\059\218\070\134\060\072\074\228\255\002\061\145\052\196\119\016\147\234\029\091\164\107\062\113\003\249\219\104\105\197\181\146\186\001\082\249\197\199\086\221\062\091\172\137\218\189\122\008\233\157\242\009\139\176\103\084\178\226\218\045\190\163\203\000\177\021\143\180\132\152\045\214\196\134\248\000\111\132\244\206\249\132\122\177\092\243\122\246\190\113\016\255\138\133\218\115\099\197\091\101\009\049\169\252\033\015\089\218\209\099\062\166\107\062\113\161\142\142\115\174\025\182\195\251\198\065\210\022\219\065\124\093\204\016\091\160\058\098\059\122\098\199\116\205\175\137\123\225\090\132\239\168\107\174\117\000\007\097\067\108\138\034\116\133\150\040\033\060\085\007\186\228\019\179\192\134\168\228\193\058\156\066\153\252\179\247\198\142\182\208\175\128\062\166\216\061\058\228\027\189\060\226\059\234\006\072\229\239\207\216\014\238\202\255\013\235\007\216\004\037\242\121\161\143\008\247\232\050\192\216\142\142\209\190\097\205\000\251\138\034\052\069\161\170\220\210\199\010\247\048\228\065\177\041\118\143\074\158\072\028\226\023\065\189\080\249\007\099\168\253\107\195\185\140\173\225\038\026\242\096\193\008\123\070\037\107\146\175\241\179\041\106\253\068\001\186\132\055\052\098\253\084\013\024\170\192\194\153\252\095\228\177\053\220\129\038\168\225\154\126\069\206\207\101\131\102\172\153\168\133\166\001\230\242\095\167\051\138\221\224\157\161\070\162\124\235\116\193\053\188\042\148\137\127\205\176\094\166\014\024\170\192\226\161\242\187\119\200\157\117\184\035\037\212\112\249\161\246\060\160\132\026\153\122\196\080\045\052\144\200\191\131\107\020\091\205\073\080\007\249\091\236\144\107\114\215\120\175\156\026\032\192\050\229\159\146\037\107\116\099\045\141\020\185\255\162\029\228\052\174\245\030\078\022\165\145\145\170\255\033\088\161\216\218\135\112\215\175\080\201\092\249\223\213\238\231\189\113\114\000\007\141\036\242\183\146\195\053\017\219\137\237\068\222\092\254\065\224\072\201\137\241\222\048\212\074\067\051\107\052\163\161\059\188\002\057\001\150\201\127\010\014\247\020\102\120\047\024\106\165\104\102\134\142\135\112\100\202\079\151\007\220\131\188\008\155\043\127\077\040\089\090\241\190\223\007\134\058\067\067\137\170\219\169\100\141\082\113\134\163\076\156\237\052\186\034\103\200\215\011\084\178\180\143\026\192\065\067\035\229\079\227\010\093\194\019\003\012\241\094\056\123\000\007\067\004\216\020\053\061\141\083\196\118\226\221\230\092\046\026\160\132\065\066\177\255\149\191\101\126\065\109\124\167\249\025\222\027\239\026\224\016\134\137\176\129\246\127\002\006\232\043\114\060\161\180\239\230\029\189\013\240\081\124\014\240\209\252\246\003\252\007\240\251\007\079\184\111\186\138\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["photo"] = { fileName = "photo-3b649da0d95e.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\188\073\068\065\084\120\156\237\152\209\113\211\080\016\069\119\043\192\116\064\007\184\131\040\021\224\116\032\085\064\252\197\039\230\143\191\152\010\072\007\056\021\224\084\128\233\128\014\162\084\032\206\038\145\208\090\079\107\019\097\197\097\114\102\118\174\159\115\119\223\221\025\105\008\081\121\230\188\044\240\212\252\255\011\084\085\053\069\222\081\153\136\216\231\009\117\072\074\106\067\173\069\228\074\085\237\115\047\225\002\132\127\143\044\169\167\162\164\022\044\241\005\077\210\187\000\225\191\033\051\234\024\088\177\196\025\218\033\185\000\225\207\145\011\234\152\152\179\196\018\117\116\022\032\252\020\249\065\181\185\162\150\212\134\033\037\122\080\200\144\009\143\142\136\156\080\053\118\239\169\110\189\019\169\005\022\034\242\145\170\185\162\105\134\142\014\089\214\226\151\248\164\170\011\105\145\090\096\045\190\233\084\085\215\242\004\144\037\019\145\239\084\205\181\170\102\210\034\181\192\013\050\161\238\160\161\227\025\011\178\088\014\203\083\083\018\231\053\218\208\009\071\083\133\052\208\208\241\140\009\113\194\060\238\096\224\015\027\198\134\056\097\030\119\048\240\135\013\067\097\124\038\034\223\040\099\206\248\075\009\192\031\230\113\007\003\127\216\048\020\198\223\032\246\108\027\157\103\122\027\252\097\030\119\048\240\135\013\067\097\124\137\188\162\140\091\198\079\208\094\240\135\121\220\193\192\031\054\012\133\241\153\240\171\001\101\228\140\175\063\039\193\031\230\113\007\003\127\216\144\130\150\041\114\066\025\215\186\245\175\229\016\152\093\033\013\204\118\121\220\193\192\031\054\180\193\250\070\238\095\200\041\213\102\067\157\209\250\075\006\194\029\097\030\119\048\240\135\013\053\216\114\185\255\133\111\066\165\040\169\057\237\151\050\000\238\009\243\184\131\129\063\108\048\176\228\034\242\149\218\135\066\007\044\193\093\021\210\192\044\151\199\029\012\252\097\003\063\206\037\029\254\039\101\188\165\182\041\052\177\004\179\166\200\009\101\092\107\226\221\193\083\033\013\120\092\030\119\048\240\247\054\240\163\092\210\225\011\125\008\184\167\231\141\236\249\238\224\173\144\006\126\214\228\049\220\193\192\159\108\224\235\092\118\004\171\137\188\148\113\065\077\168\020\037\053\175\103\050\171\066\026\248\094\145\006\119\048\240\119\026\248\042\151\158\064\250\112\209\054\065\207\190\020\202\108\230\084\124\110\224\059\151\217\029\012\252\174\001\010\234\043\181\077\161\092\032\001\140\202\037\221\219\038\124\119\040\215\207\157\138\052\184\131\193\165\021\178\139\066\119\132\175\097\092\046\091\033\090\020\250\048\103\135\175\001\191\203\236\014\006\131\042\036\162\208\135\075\247\133\145\185\164\195\021\218\154\021\248\026\240\187\204\238\096\048\164\066\250\040\180\117\225\223\192\216\207\200\007\106\155\066\091\051\241\229\018\044\129\215\101\118\007\131\001\021\146\162\208\214\069\143\129\209\185\164\195\157\049\123\133\222\017\248\030\189\064\161\003\195\215\048\062\151\110\184\206\255\011\122\124\143\090\160\208\127\020\190\134\043\114\241\225\110\185\099\130\058\018\190\191\095\000\127\199\243\047\224\154\025\114\041\247\204\184\102\045\009\240\133\121\220\193\192\031\054\140\013\113\194\060\238\096\224\015\027\198\134\056\097\030\119\048\240\151\200\043\234\014\252\029\207\088\144\101\130\220\080\053\157\119\165\019\142\166\181\252\249\021\215\056\213\158\231\243\208\144\037\147\071\252\105\113\033\254\143\187\043\154\206\208\209\033\203\119\036\147\063\124\210\061\254\184\059\069\214\210\122\140\096\069\045\169\159\012\040\209\131\066\134\019\100\033\062\252\045\149\113\255\006\109\232\044\096\048\224\028\185\160\142\137\057\225\151\168\035\185\128\193\018\043\228\029\117\012\092\017\126\134\118\232\093\192\096\137\115\100\033\254\113\026\019\123\108\022\132\095\162\073\194\005\012\150\152\034\051\042\147\251\255\195\030\122\025\011\189\161\214\194\187\071\120\251\220\203\206\005\142\157\151\005\158\154\103\191\192\111\187\200\204\064\145\241\223\140\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["refresh"] = { fileName = "refresh-653eaf36a98f.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\157\073\068\065\084\120\156\237\152\129\077\219\064\024\133\223\077\016\051\065\221\009\072\038\168\059\065\147\009\154\078\064\152\160\116\002\194\006\097\002\178\001\102\002\204\004\152\009\184\076\144\126\215\195\212\216\103\199\096\075\009\082\062\233\211\067\071\243\255\247\148\016\165\049\250\228\028\011\236\155\099\129\125\115\044\080\176\221\110\035\226\039\186\076\228\073\228\177\152\149\188\051\198\228\026\128\222\005\184\120\034\127\241\185\222\199\218\073\145\107\242\195\024\012\242\114\177\027\116\204\088\148\170\004\191\159\018\191\113\140\125\200\240\188\058\191\043\109\005\158\137\008\029\150\005\039\164\059\119\103\238\226\011\028\146\037\059\206\201\119\209\086\096\075\188\194\112\195\081\196\143\183\056\198\016\015\184\198\012\045\015\073\005\060\046\150\255\123\072\036\077\113\132\033\082\249\103\219\146\157\232\092\000\038\120\139\017\086\185\198\021\139\083\117\128\209\137\252\051\248\003\171\100\248\221\116\044\097\048\008\075\182\068\153\092\082\172\183\108\048\097\089\070\190\027\086\204\197\075\007\071\088\038\099\230\132\220\137\193\032\012\175\022\168\242\128\083\022\229\234\001\107\098\249\151\221\041\150\089\049\251\023\217\138\193\032\012\110\043\112\141\011\022\088\114\016\088\151\017\213\018\223\205\142\151\165\193\032\012\108\042\240\100\140\137\053\048\172\139\197\075\007\071\088\144\139\191\061\246\089\050\136\193\032\012\108\042\080\197\013\159\177\036\085\079\088\057\037\110\176\204\047\099\204\074\013\012\081\192\097\089\114\066\246\134\181\075\226\012\011\050\102\079\200\032\109\005\044\049\194\046\108\088\018\145\189\097\111\044\233\017\203\076\152\159\145\053\218\010\036\242\239\014\187\074\108\112\202\130\084\003\193\238\140\056\197\130\063\198\152\011\005\104\044\176\079\040\176\036\206\176\224\206\024\147\040\192\161\022\024\019\247\088\096\041\112\066\214\056\200\002\014\074\228\146\190\160\099\067\129\136\172\113\200\005\230\242\031\051\044\046\040\176\038\107\052\022\120\025\240\027\035\060\103\192\074\007\072\091\129\103\194\093\222\145\083\224\043\121\112\024\012\066\001\075\140\176\096\066\137\140\060\040\218\010\164\146\190\097\193\021\005\022\228\065\209\086\224\066\254\111\160\032\163\192\132\028\004\230\039\242\159\123\034\108\195\226\140\221\169\002\180\021\024\019\247\088\230\171\233\249\249\191\128\249\207\068\132\093\176\236\061\033\107\052\022\112\176\036\215\255\247\098\199\021\131\022\100\111\152\109\137\017\118\130\189\193\187\006\015\011\088\178\032\046\177\204\140\089\107\178\023\204\078\212\237\179\214\063\216\025\188\107\240\176\128\037\017\145\097\249\089\176\056\097\094\174\129\097\223\035\017\043\000\251\012\081\035\120\088\134\161\137\252\183\017\101\050\230\077\200\065\096\071\068\092\226\092\013\176\047\120\215\224\097\021\022\172\228\191\062\044\147\225\140\185\185\122\192\236\088\254\221\104\140\141\176\039\120\215\224\097\021\150\068\068\170\183\159\209\029\022\207\153\189\210\007\096\238\152\184\197\008\203\060\225\023\124\133\029\134\168\017\060\012\193\050\183\036\085\189\132\099\141\075\118\220\145\059\097\086\034\255\140\206\085\231\001\231\170\188\133\051\219\016\053\130\135\077\176\056\034\214\248\013\067\088\092\099\042\255\159\144\092\192\227\220\191\143\112\140\115\073\177\194\184\203\039\060\206\242\152\045\063\191\194\153\033\106\004\015\119\193\236\037\113\134\067\114\133\023\220\211\146\110\135\203\017\058\054\156\071\100\141\015\021\112\176\032\017\047\027\060\197\062\060\224\130\011\166\042\241\050\127\141\142\105\245\247\005\031\046\080\192\162\041\049\087\248\139\218\054\174\113\213\116\177\174\024\028\004\138\196\226\245\043\255\058\047\028\161\227\014\045\102\104\209\093\220\101\111\012\126\106\142\005\246\205\177\192\190\249\244\005\254\002\077\166\085\064\005\086\119\133\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["search"] = { fileName = "search-69ef5818934b.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\075\073\068\065\084\120\156\237\152\219\081\219\080\020\069\247\169\032\074\003\137\092\065\156\010\002\127\249\139\168\000\187\130\208\001\166\003\168\000\185\002\156\175\124\098\042\192\084\128\072\003\136\010\200\186\035\009\095\097\025\235\069\176\039\172\153\053\123\134\177\207\185\219\150\053\198\166\029\231\189\192\091\243\255\022\120\124\124\012\136\111\024\097\168\165\142\068\075\103\120\101\102\041\217\059\134\141\224\224\161\164\099\028\169\025\177\164\019\051\075\212\035\181\011\112\240\128\112\007\063\194\046\076\036\157\081\036\037\059\083\171\064\126\248\075\028\098\031\044\112\223\122\040\177\177\000\135\031\018\238\240\001\062\231\014\103\185\041\007\090\144\197\115\002\140\114\063\227\115\082\220\183\252\057\109\049\092\011\007\009\136\091\116\233\115\135\019\150\199\170\001\115\070\226\241\090\045\146\226\192\058\188\019\134\149\176\052\032\046\113\136\062\191\112\212\116\105\062\047\150\244\003\125\022\184\111\013\231\021\188\084\224\148\248\137\062\083\051\027\169\003\204\141\037\029\162\207\137\153\077\212\130\202\002\044\009\149\093\058\062\083\235\120\248\002\230\207\136\031\232\051\176\022\183\216\117\005\098\149\095\165\059\028\178\032\037\059\195\252\128\088\224\103\044\152\090\139\023\200\176\068\062\252\030\125\198\086\243\003\091\023\246\140\036\157\163\207\071\246\164\100\109\170\010\068\196\005\022\220\153\089\168\087\128\093\137\202\239\194\001\187\102\100\109\012\075\048\052\086\249\242\057\099\232\017\217\059\236\058\037\126\098\193\212\026\094\070\085\005\230\202\190\164\021\236\155\217\092\175\000\187\246\148\221\170\011\174\204\108\079\013\168\042\112\075\132\090\050\176\022\119\135\058\176\107\072\092\099\193\130\093\095\201\218\024\150\096\232\035\241\004\003\087\030\211\039\172\235\180\111\229\193\204\235\052\176\041\172\235\180\111\229\193\204\075\084\190\051\012\236\223\093\066\055\236\114\127\171\077\085\129\185\118\252\067\028\107\199\111\163\017\113\129\005\009\067\007\100\239\176\235\150\008\181\228\128\093\051\178\054\134\037\024\026\016\247\232\051\182\093\249\042\225\096\120\172\242\101\148\072\250\218\116\248\058\152\031\016\215\024\106\201\212\026\094\062\014\195\021\088\016\106\245\235\244\140\005\007\100\103\152\127\065\068\232\051\176\022\119\187\202\002\014\150\076\148\253\010\225\019\179\100\076\182\134\185\191\137\239\232\115\098\125\254\067\227\096\081\064\204\037\125\065\159\025\142\173\225\229\148\207\059\199\008\125\254\224\151\166\243\010\214\022\112\228\075\019\073\031\208\039\017\255\164\179\116\074\110\132\057\135\196\068\082\168\106\198\214\242\038\097\248\034\044\031\018\115\173\150\112\036\202\222\017\231\003\135\088\144\197\115\220\227\163\220\080\155\025\091\139\018\134\027\225\064\001\049\023\111\053\246\129\187\108\062\225\115\198\214\176\068\173\002\142\188\196\017\030\099\023\078\240\020\035\060\199\231\140\173\065\009\195\070\080\036\084\118\061\031\098\019\166\232\062\055\137\114\152\053\082\199\018\134\173\096\121\064\236\041\123\037\067\101\191\222\021\151\216\013\166\152\040\251\124\204\057\080\074\174\192\156\145\058\148\048\124\115\186\148\216\138\002\142\182\037\182\166\128\163\077\137\173\042\224\104\090\098\235\010\056\094\040\113\064\137\025\249\196\086\022\112\172\041\145\082\224\035\249\196\214\022\112\084\148\120\160\064\064\062\177\213\005\028\148\136\136\088\025\017\005\230\242\216\250\002\155\120\047\240\214\236\124\129\191\019\030\101\064\172\151\201\214\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["settings"] = { fileName = "settings-53f2e6aaf98d.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\005\061\073\068\065\084\120\156\237\152\129\113\218\072\020\134\255\087\129\229\010\078\174\032\184\002\203\021\088\174\192\184\130\144\010\002\021\152\084\112\184\002\227\010\044\085\096\185\130\224\010\044\042\224\190\181\088\172\149\004\040\137\110\050\153\201\055\243\205\207\193\219\183\122\176\200\092\076\127\056\127\007\248\221\252\029\160\201\102\179\137\136\207\152\168\210\145\169\242\155\153\149\228\096\012\058\192\246\226\159\112\132\093\020\120\105\003\014\049\244\000\011\073\055\120\136\123\051\027\107\032\006\027\128\139\143\136\055\236\195\041\067\148\228\047\243\067\003\112\145\041\113\133\035\044\113\033\233\209\093\012\175\077\037\125\069\207\043\038\170\040\240\004\061\051\051\155\178\038\226\241\013\166\024\097\129\174\223\146\236\133\225\081\182\027\221\225\088\109\074\044\048\081\200\173\153\045\004\172\031\075\250\023\235\100\170\222\136\008\155\044\036\125\097\125\073\030\164\239\000\110\243\177\250\243\106\102\177\106\208\099\037\233\031\236\203\130\030\183\228\065\012\015\194\198\041\241\128\125\089\099\202\230\153\106\108\251\044\020\030\165\099\092\211\103\073\238\165\207\000\174\193\021\122\094\112\130\137\170\060\065\079\142\099\054\093\169\003\122\197\170\134\184\064\207\026\231\152\169\202\079\232\121\164\087\074\238\197\240\032\108\154\041\220\240\154\166\075\242\029\094\079\084\177\226\249\149\122\192\154\088\082\044\096\077\166\045\060\159\018\015\232\201\205\044\209\001\012\015\066\211\076\225\000\051\227\014\162\255\001\246\154\042\188\147\229\054\192\000\099\133\119\144\130\166\231\228\224\176\215\051\049\066\207\173\109\239\100\251\232\051\064\068\172\020\158\245\051\219\115\092\168\031\017\087\152\232\227\098\010\204\084\157\105\247\184\005\235\098\073\223\209\179\166\054\034\015\114\116\000\007\205\051\133\199\232\156\230\005\025\064\221\103\098\142\251\040\113\202\218\111\100\000\107\071\196\051\122\114\059\114\124\028\007\007\160\105\068\124\198\169\106\208\184\181\142\218\007\034\197\062\044\105\113\077\006\208\099\067\212\153\234\200\047\216\214\133\056\232\019\017\119\056\086\155\220\026\239\012\245\019\194\213\255\008\095\232\051\039\119\208\039\083\248\073\123\022\170\234\075\050\160\053\000\077\034\226\009\071\216\100\141\035\026\173\180\133\122\087\247\140\117\030\113\142\005\181\238\119\082\162\234\221\188\064\079\137\151\086\059\138\212\197\098\013\158\096\019\247\252\165\209\143\220\209\053\192\084\225\173\204\243\138\099\026\100\170\209\081\255\072\077\074\182\160\054\083\056\196\204\026\183\100\106\220\218\057\254\131\077\102\214\168\055\012\160\065\166\112\147\087\156\178\112\161\014\058\234\047\173\049\164\135\218\068\213\167\235\201\173\113\028\061\212\142\197\190\010\007\201\173\081\111\024\192\194\013\081\231\204\106\071\166\009\229\111\068\132\239\080\219\234\233\161\214\213\185\122\079\073\249\041\217\009\245\177\194\091\107\171\127\240\031\014\022\109\136\058\103\118\120\128\146\056\193\119\168\109\245\244\080\027\017\111\232\089\083\238\158\235\132\250\088\063\049\064\166\240\072\148\056\097\221\061\217\162\163\254\210\134\057\066\055\196\028\035\244\228\214\168\055\012\096\225\084\225\151\210\179\082\245\167\061\083\141\142\250\037\053\215\100\011\106\159\136\068\031\204\172\241\165\164\038\037\238\048\086\155\153\053\234\013\003\104\016\017\153\194\159\181\158\018\207\105\178\210\022\234\071\068\166\218\049\130\037\206\241\133\090\119\027\189\224\241\084\225\197\175\049\225\245\130\124\135\186\088\213\045\057\194\038\047\232\234\075\114\071\107\000\007\141\034\098\142\055\216\036\163\201\037\185\131\250\009\113\135\063\194\023\250\204\201\029\244\121\034\018\181\185\199\009\245\037\025\096\184\023\026\070\196\004\191\226\014\026\181\214\081\187\036\174\176\015\143\180\072\201\000\122\108\136\058\051\156\083\091\146\157\024\030\133\190\153\194\047\234\057\077\011\050\128\186\009\049\085\120\156\234\172\113\202\218\057\025\192\218\017\241\140\158\220\026\095\216\046\142\014\064\227\136\248\142\046\061\103\086\251\030\212\161\126\068\164\152\136\159\029\232\040\048\019\223\013\214\185\199\045\088\023\171\218\199\083\082\123\074\030\164\207\000\099\133\255\067\243\066\227\017\057\056\236\085\016\159\208\115\107\123\126\001\120\250\012\144\041\060\062\051\107\220\202\134\130\189\166\010\191\111\185\029\057\070\063\051\192\053\077\151\228\059\188\238\095\123\181\061\199\170\009\107\098\109\127\227\176\038\039\222\225\249\148\120\064\079\110\003\012\176\036\174\208\083\224\004\019\085\025\161\039\083\245\177\175\212\001\189\098\085\199\049\209\007\037\206\049\083\149\035\244\060\210\043\037\247\210\103\000\215\224\001\251\082\226\173\213\062\037\199\182\143\187\248\008\251\114\221\236\211\228\232\000\014\054\095\168\251\143\218\062\086\108\124\070\238\160\199\119\034\086\127\238\173\199\063\195\027\030\133\205\035\098\142\055\216\100\141\005\094\096\157\091\219\222\065\088\063\086\245\238\215\201\113\132\039\216\228\030\039\172\047\201\131\024\246\134\011\073\009\103\172\138\133\170\123\187\251\189\051\085\120\007\089\137\095\166\232\120\198\008\061\051\227\078\198\026\247\092\138\099\085\175\023\232\250\045\201\094\024\014\194\246\098\222\176\015\167\092\100\073\254\050\131\013\224\096\136\133\186\143\089\157\123\235\113\182\251\050\244\000\017\145\041\252\107\090\231\005\019\006\040\201\065\024\116\000\199\118\136\009\038\250\248\098\231\152\137\027\193\144\023\239\048\252\163\249\059\192\239\230\143\031\224\063\209\056\051\079\128\247\036\054\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["shield"] = { fileName = "shield-903b03ea69b4.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\168\073\068\065\084\120\156\237\152\141\109\211\092\020\134\223\051\001\102\130\058\019\096\038\032\076\240\245\155\000\103\002\194\004\077\038\032\076\080\051\001\097\002\220\009\154\078\128\051\065\221\009\202\115\229\184\228\250\175\118\234\186\066\234\035\061\122\021\201\247\220\115\026\219\087\141\233\031\231\117\128\151\230\117\128\054\238\239\239\099\073\095\209\177\048\179\045\057\058\163\015\064\227\001\225\026\143\229\147\072\250\194\032\057\057\026\163\014\064\243\017\113\137\046\155\216\225\194\204\092\142\194\040\003\208\120\040\233\002\099\245\035\145\180\054\179\076\079\228\073\003\208\248\007\034\086\097\019\055\232\120\135\077\036\066\006\185\034\079\194\176\023\135\102\029\161\164\115\156\075\010\176\141\239\184\068\199\006\063\097\027\057\166\146\182\152\009\250\014\101\088\131\102\099\021\015\098\128\067\217\227\146\006\182\228\003\212\060\039\054\120\134\067\201\209\189\000\018\085\048\172\193\102\183\068\128\067\216\227\170\105\147\099\168\029\139\235\052\124\144\156\218\111\073\015\067\015\054\008\037\253\198\062\220\225\022\083\138\039\026\000\251\196\042\110\195\115\124\131\125\152\089\229\193\111\026\192\021\252\129\085\174\208\145\099\042\164\216\142\124\050\236\025\017\115\021\006\232\248\128\085\254\103\207\045\249\128\161\007\197\086\042\094\137\037\107\051\091\233\005\232\211\075\211\000\169\252\233\107\083\079\005\189\196\042\014\198\146\043\051\155\235\136\166\001\110\137\000\075\102\086\185\239\166\130\094\034\226\026\075\106\015\114\211\000\247\196\003\044\168\093\051\037\180\211\217\143\247\193\193\245\157\011\166\134\118\058\251\241\062\056\184\190\115\193\212\208\078\103\063\222\007\007\215\119\046\152\026\218\233\236\199\251\224\224\250\156\120\131\037\051\123\185\135\056\148\127\168\222\209\075\064\062\208\052\064\042\255\053\186\176\129\167\236\088\208\075\172\019\094\163\043\249\135\199\055\022\045\201\201\161\151\013\241\025\075\214\214\227\032\155\075\250\133\037\059\022\189\039\039\135\094\174\137\008\075\062\154\089\170\035\154\006\008\136\091\060\230\045\011\115\114\050\250\246\081\027\192\193\226\029\241\014\075\214\086\249\234\158\027\122\088\201\191\149\111\232\033\034\061\218\006\088\018\095\177\036\099\241\140\156\012\122\184\037\002\044\089\088\195\203\196\176\006\139\221\194\076\254\235\116\097\013\005\158\003\246\143\229\191\125\238\048\100\255\156\244\104\028\192\065\145\149\252\175\048\163\192\140\124\118\216\251\055\017\234\047\107\107\185\133\013\027\161\072\040\255\016\113\172\173\165\208\088\176\239\074\254\031\206\049\179\150\195\180\117\000\007\197\018\213\127\077\120\079\177\029\057\058\236\023\017\215\120\204\119\051\139\213\194\099\003\004\068\038\255\089\200\084\012\145\147\163\113\216\235\026\067\253\101\143\081\215\094\134\157\080\120\046\255\096\115\036\020\093\144\163\193\062\151\068\044\159\143\086\057\184\170\024\062\010\197\055\196\103\060\102\180\033\168\223\212\252\055\234\047\201\078\012\031\133\013\002\034\149\127\184\057\082\021\255\051\231\228\096\014\117\127\097\132\199\220\224\188\079\221\094\003\056\014\155\165\170\015\177\195\133\013\124\176\169\023\017\151\232\242\152\222\205\059\122\015\224\096\211\128\072\085\031\194\177\082\241\181\231\100\043\135\026\023\184\196\042\131\154\119\012\026\192\113\104\032\085\243\016\153\138\065\126\086\155\056\172\251\015\087\146\066\213\025\220\188\195\112\048\135\102\018\021\013\181\145\168\248\217\209\113\142\177\218\249\137\241\208\230\029\039\013\080\194\032\115\021\141\158\225\041\236\209\053\158\234\068\012\159\004\067\004\196\018\047\112\008\107\220\208\124\078\158\140\225\040\048\072\168\226\086\089\226\025\054\177\199\013\110\105\060\211\008\024\142\014\195\068\068\172\066\071\034\164\233\029\057\042\207\050\192\148\188\014\240\210\252\243\003\252\001\065\115\119\064\129\177\062\093\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["shopping-bag-check"] = { fileName = "shopping-bag-check-a25c7e412c98.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\202\073\068\065\084\120\156\237\152\141\081\219\074\020\133\239\173\032\078\005\129\010\158\092\193\147\043\192\174\224\073\021\196\084\016\083\001\126\021\004\042\176\169\032\162\002\043\021\196\169\000\081\129\242\109\156\021\018\242\106\087\145\136\195\012\223\204\153\195\140\142\238\015\150\215\006\149\087\206\219\002\167\230\109\129\231\148\101\025\097\023\040\022\017\243\179\033\071\153\136\220\169\170\249\121\052\070\093\128\225\063\098\107\228\162\064\043\150\248\031\031\133\209\022\096\248\013\054\071\033\108\089\098\129\015\102\148\005\024\126\137\093\163\062\092\178\196\026\031\196\224\005\024\062\194\118\168\206\029\090\163\156\033\011\050\177\240\232\136\200\191\200\082\160\153\014\124\079\140\177\192\074\068\062\033\203\029\067\205\241\022\100\051\105\046\113\165\170\043\025\192\024\011\100\210\028\106\166\170\153\028\129\108\044\034\095\144\229\094\085\099\025\192\024\011\060\096\019\244\019\006\114\214\036\107\114\038\111\041\136\191\199\127\027\103\179\080\024\170\196\042\024\168\179\038\241\094\121\031\131\110\054\048\079\175\129\136\247\202\251\008\186\153\158\230\165\255\132\034\020\203\203\146\009\167\023\186\082\078\048\188\019\239\002\012\031\097\095\208\004\253\073\010\052\083\207\049\219\185\000\195\159\137\200\055\116\074\206\085\117\047\014\124\011\108\176\057\058\037\183\170\154\136\003\231\002\012\031\097\059\084\231\146\098\107\188\130\092\137\085\112\221\089\211\064\188\051\207\229\037\118\141\234\076\137\229\120\139\198\205\117\040\020\203\225\217\183\124\165\072\132\055\032\087\098\021\100\156\053\013\196\189\121\034\057\246\015\178\204\212\241\225\216\186\217\066\145\088\154\011\220\235\145\079\077\114\037\086\065\198\089\211\064\220\155\039\146\073\224\167\123\235\102\011\069\034\108\135\044\123\138\156\227\013\200\149\088\005\025\197\156\016\247\230\137\124\195\206\228\137\041\177\028\111\161\200\009\133\074\172\130\034\173\060\145\002\123\135\012\143\068\038\184\147\144\060\025\111\095\139\243\130\129\058\123\017\249\128\044\083\106\229\120\005\153\088\248\003\005\025\230\092\207\164\003\095\158\235\017\182\067\150\239\170\122\038\014\020\057\161\088\038\205\103\113\065\177\045\254\098\208\115\142\109\144\229\094\143\188\247\044\190\005\086\114\248\010\097\185\210\129\223\223\125\244\237\233\091\096\137\093\035\203\173\118\124\168\140\001\061\111\068\228\063\100\185\164\231\026\063\138\111\129\088\002\142\210\049\161\231\022\187\064\150\041\061\115\252\040\190\005\038\216\003\170\160\088\231\061\067\161\103\132\109\209\007\116\171\158\087\220\059\012\005\075\172\206\123\138\022\248\095\065\200\002\153\052\079\162\153\062\059\250\078\073\200\002\055\210\227\077\245\167\009\089\096\037\061\142\181\177\161\255\028\251\140\012\011\122\103\082\035\100\001\083\096\131\044\247\250\194\039\145\133\222\137\060\013\111\040\232\221\248\047\070\200\002\017\182\067\150\061\069\206\241\023\133\190\137\052\135\055\060\210\123\130\087\040\242\066\177\018\171\160\072\208\125\191\011\237\018\105\015\111\088\208\122\139\087\004\013\066\193\189\028\206\101\203\148\066\057\222\027\106\197\242\244\072\166\250\108\032\174\039\114\124\248\084\085\111\228\025\161\011\152\038\023\200\114\073\177\053\222\027\106\061\096\019\100\073\245\215\096\092\075\164\199\240\134\208\005\018\105\022\222\203\225\085\040\240\094\080\203\220\243\014\213\073\145\161\222\195\146\170\099\120\131\162\032\142\052\206\209\074\014\167\082\129\007\065\157\057\182\065\033\164\218\049\188\161\207\002\137\028\255\013\117\081\160\005\067\100\082\035\176\086\170\158\225\013\193\011\024\104\188\198\062\162\062\180\206\110\003\181\018\113\047\145\106\192\240\134\094\011\024\104\188\196\086\210\124\156\186\120\100\152\009\222\130\090\137\180\151\072\053\112\120\067\239\005\012\052\054\003\045\081\044\034\103\210\060\098\235\060\162\057\003\101\226\128\090\115\236\070\014\036\100\183\120\048\138\094\053\111\011\156\154\087\191\192\015\020\164\157\064\072\226\127\096\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["slice"] = { fileName = "slice-fe31bc16eb9e.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\095\073\068\065\084\120\156\237\150\225\113\218\064\016\133\119\043\176\082\065\156\014\082\002\037\064\005\209\085\016\082\065\092\066\082\065\232\192\148\224\018\112\007\166\002\067\005\228\219\001\097\089\232\078\090\073\032\123\070\223\204\155\247\195\123\187\239\121\052\030\171\124\114\166\002\099\051\021\024\155\169\192\080\028\014\135\057\246\015\025\065\085\215\120\035\031\162\000\225\115\121\011\095\016\084\117\037\013\140\094\032\018\190\032\104\067\137\081\011\052\132\047\008\154\040\049\090\129\150\225\011\130\070\074\140\082\032\017\062\032\163\246\103\090\083\066\209\077\073\133\215\083\192\196\204\130\153\119\127\157\110\090\032\017\044\232\041\124\065\100\118\199\220\023\252\204\205\010\068\002\025\065\043\225\141\200\252\158\217\012\063\115\147\002\145\048\070\208\246\225\141\005\243\107\252\204\213\011\036\194\004\245\133\015\090\051\127\213\002\222\048\222\121\227\106\005\188\097\188\243\005\087\041\224\013\227\157\047\051\120\001\111\024\239\124\149\065\011\120\195\120\231\235\024\172\128\055\140\119\062\198\032\005\188\097\188\243\041\122\023\240\134\097\126\142\061\162\042\065\107\230\155\232\085\128\048\185\056\194\027\188\121\197\050\084\038\104\100\190\137\206\005\008\146\139\051\188\193\187\029\118\135\202\004\077\188\073\209\169\000\033\114\233\016\222\224\237\028\123\068\085\130\054\188\173\195\093\128\000\185\116\012\095\144\216\113\241\207\090\019\174\002\137\195\065\091\134\047\136\236\122\097\207\055\188\053\138\090\017\057\104\004\117\134\055\034\251\246\236\202\240\214\180\042\016\057\102\004\117\134\103\151\005\252\141\150\168\202\130\125\107\188\053\141\005\056\152\203\112\225\191\099\182\203\188\204\030\045\189\251\140\100\001\014\230\114\060\088\037\168\227\024\123\050\236\039\122\144\075\044\252\140\125\027\220\077\180\000\071\115\233\025\158\029\025\102\193\151\040\067\085\158\081\206\190\013\222\137\218\002\028\206\165\071\120\222\255\192\230\039\197\248\139\030\216\183\195\059\115\081\128\227\185\212\135\095\137\200\175\242\065\102\239\069\228\043\202\208\076\142\223\246\076\210\108\145\125\239\107\188\055\138\222\065\168\087\044\067\067\179\071\246\027\255\131\015\070\093\129\029\118\135\134\226\025\173\004\017\222\118\015\074\093\129\057\182\146\126\037\182\104\141\044\244\006\191\026\138\106\161\200\189\188\125\211\230\134\121\185\216\022\189\200\145\039\017\217\160\039\066\239\240\155\160\232\083\051\021\024\155\169\192\216\076\005\198\230\063\211\073\060\064\161\237\017\218\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["sparkles"] = { fileName = "sparkles-e4f0cc2116bb.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\023\073\068\065\084\120\156\237\152\129\109\226\064\016\069\103\043\096\233\032\084\016\211\129\083\065\076\007\119\021\228\058\056\168\032\233\032\233\000\082\193\209\001\166\131\116\192\186\130\220\027\025\164\021\246\218\139\023\004\145\120\210\211\151\162\155\221\249\137\029\078\049\242\195\185\023\184\054\247\002\215\230\094\224\092\124\127\127\231\034\178\068\101\102\140\089\075\004\183\084\096\071\088\084\028\005\198\100\047\055\081\128\229\051\098\131\062\019\099\204\151\244\112\245\002\044\255\032\034\175\088\160\207\010\023\198\152\146\012\146\092\128\005\114\025\240\236\122\115\022\187\112\024\060\247\028\005\118\132\069\037\250\217\061\154\235\035\120\110\082\001\150\208\005\116\017\159\049\151\057\178\019\102\245\223\140\048\134\138\051\045\217\032\181\064\046\034\255\208\231\201\004\126\220\062\251\217\021\246\149\168\176\008\157\153\090\096\046\034\127\209\103\097\140\153\075\036\156\241\032\034\111\248\140\062\159\056\231\172\146\012\146\090\096\069\052\046\230\210\130\140\134\115\050\098\131\062\019\115\201\095\163\129\075\015\076\185\188\036\163\225\060\071\140\080\169\152\183\100\047\041\005\054\068\134\109\148\044\048\037\163\225\188\092\234\119\066\041\152\095\075\004\131\010\112\217\027\241\130\093\044\204\009\239\194\080\078\046\192\242\175\196\031\244\217\162\242\136\062\115\074\044\200\139\097\048\010\022\207\136\119\212\244\169\240\240\181\018\071\232\163\095\251\109\078\124\039\098\009\022\096\097\075\060\098\046\245\130\005\182\049\061\044\199\076\046\205\207\133\003\043\044\113\045\252\196\152\113\100\050\141\002\251\037\150\104\177\011\253\206\055\094\182\253\252\010\071\216\133\195\217\241\252\169\180\021\216\017\022\187\216\162\046\255\037\045\112\070\070\124\072\253\019\236\194\113\198\152\028\076\091\001\071\140\176\139\018\245\187\247\037\045\112\070\070\188\163\102\023\021\103\088\114\048\109\005\114\073\120\004\246\243\075\180\216\069\133\197\241\252\169\052\010\028\096\017\093\032\195\092\234\124\198\054\158\204\126\009\102\114\009\191\196\159\088\226\090\072\102\028\153\076\176\192\049\044\151\017\031\210\124\174\029\078\209\162\046\175\233\179\197\095\044\092\146\103\039\186\192\001\138\204\165\249\063\208\195\114\025\250\044\204\133\063\141\079\046\160\080\226\141\120\193\046\022\230\194\203\043\131\010\040\148\040\137\071\108\099\203\242\025\025\013\231\229\082\191\252\202\140\249\181\068\144\082\064\023\220\096\027\083\022\040\201\104\056\111\071\088\084\028\243\099\178\151\193\005\020\046\093\017\207\232\243\201\229\005\025\013\231\100\196\006\125\038\038\240\057\227\147\090\096\046\205\023\122\097\078\120\246\057\227\065\174\245\119\033\046\207\165\254\213\233\243\100\034\158\223\253\236\018\045\118\225\112\022\058\051\181\128\037\118\232\051\230\050\071\118\194\172\206\089\140\033\248\078\036\021\080\088\196\017\035\084\042\046\178\100\047\071\115\125\004\207\061\071\129\092\234\231\085\041\184\104\045\017\120\115\125\037\042\012\158\155\092\032\021\138\060\200\181\254\046\116\046\040\145\017\027\244\153\152\075\255\026\061\039\148\112\196\008\149\224\051\127\204\045\021\200\165\126\039\148\224\051\127\204\205\020\024\202\189\192\181\185\023\184\054\063\190\192\127\051\217\062\064\101\189\041\251\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["star"] = { fileName = "star-a76c0b5223b1.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\063\073\068\065\084\120\156\237\151\129\113\155\088\020\069\239\171\032\164\130\069\021\132\173\192\168\130\077\042\176\083\129\149\010\012\021\088\238\000\042\088\187\002\073\021\172\082\129\072\005\033\021\104\207\023\096\131\004\002\073\104\050\158\201\153\057\185\051\209\231\189\255\062\024\203\166\119\206\159\001\186\216\110\183\119\146\030\209\241\205\204\018\093\129\171\012\192\230\061\098\131\046\029\057\078\204\204\229\168\092\107\128\072\210\003\214\137\205\044\210\200\140\062\000\155\247\136\013\186\172\147\227\196\070\190\011\215\024\032\210\225\233\087\196\054\242\093\024\117\000\054\239\017\027\116\217\070\206\000\031\201\209\024\123\128\072\205\211\255\133\142\015\088\241\213\070\124\035\141\054\000\155\119\167\190\065\151\021\049\058\030\176\034\099\128\009\057\010\134\163\192\000\145\154\027\117\167\239\171\032\211\149\238\130\225\197\176\121\119\234\027\116\089\017\091\249\003\203\231\145\154\195\141\118\023\012\047\166\101\131\187\211\103\147\057\233\062\247\136\076\087\184\011\099\013\176\033\124\189\017\091\121\250\021\172\137\212\028\050\099\205\132\188\008\195\179\097\083\055\068\040\041\210\027\141\211\175\096\173\175\226\049\171\019\073\122\097\237\154\060\139\222\001\104\028\016\238\214\135\042\158\241\000\125\021\182\017\219\222\233\087\080\043\145\116\139\109\100\042\092\099\142\075\113\024\212\090\147\157\024\238\160\184\071\184\226\190\250\055\217\069\235\233\087\208\195\215\225\093\024\066\166\194\181\147\250\041\185\195\112\007\197\019\021\003\092\066\108\029\167\095\065\159\057\113\143\151\240\068\159\025\217\024\096\075\156\202\015\204\196\169\056\041\154\104\000\180\186\083\113\151\157\190\164\191\240\036\232\101\132\118\255\056\040\154\168\253\014\252\192\076\108\016\115\092\138\228\250\053\057\026\244\015\008\015\067\021\025\160\175\246\225\082\051\187\019\024\238\160\128\071\044\037\125\194\058\107\156\090\199\115\125\045\202\253\044\048\192\058\223\049\172\246\243\058\128\163\188\104\169\223\060\068\185\143\182\205\191\224\093\125\031\141\001\028\229\197\207\120\131\117\214\056\181\218\197\215\128\254\001\177\064\015\235\164\086\062\054\117\014\006\168\160\080\162\195\159\137\076\210\023\010\173\201\209\161\103\064\044\208\195\058\169\181\108\222\209\057\128\131\130\137\014\135\200\113\106\035\015\065\175\128\088\160\135\117\082\235\216\188\227\232\000\014\010\039\186\242\016\244\008\136\005\122\088\039\181\035\155\119\244\014\224\160\065\162\043\013\065\237\128\088\160\135\117\082\235\217\188\099\208\000\014\026\037\058\028\034\163\201\132\060\027\234\110\008\095\077\082\027\176\121\135\225\096\104\150\104\111\008\026\157\084\099\031\106\110\137\058\169\013\220\188\227\164\230\244\010\085\220\238\138\239\052\011\200\179\161\102\166\230\111\219\169\153\045\053\144\083\007\152\017\143\088\241\066\179\207\228\217\080\115\169\230\239\156\175\054\240\059\149\227\212\001\230\196\061\086\196\214\243\237\179\015\106\070\106\254\165\022\219\009\053\079\029\096\169\230\105\125\161\217\051\121\054\212\252\076\252\139\021\043\051\011\053\144\083\007\248\073\120\088\049\049\179\076\045\176\214\173\187\069\071\106\029\095\065\088\023\016\255\097\069\198\218\009\057\008\195\065\208\200\035\126\226\043\052\106\189\158\181\015\196\012\061\116\228\056\103\121\076\030\192\250\045\241\010\235\140\024\196\224\133\244\008\213\124\003\173\108\239\086\179\230\150\136\036\249\106\039\019\159\115\093\074\190\194\117\107\226\019\086\076\109\224\155\200\112\016\052\153\017\143\088\145\090\249\190\230\179\190\141\239\147\137\245\092\159\146\238\250\103\226\031\172\248\198\103\115\178\023\195\065\208\036\209\219\051\237\136\113\169\098\168\000\219\248\133\142\015\216\198\082\069\157\080\205\055\209\019\003\204\200\094\012\007\193\000\075\053\223\064\153\036\095\237\184\141\207\075\029\051\124\192\046\114\244\176\098\101\123\143\103\023\134\131\096\128\045\049\132\020\221\227\145\169\006\151\251\226\255\213\188\139\093\228\092\255\145\236\197\176\151\178\249\006\143\145\226\193\198\247\041\107\069\234\031\228\035\181\114\242\040\134\189\208\052\084\243\013\084\103\133\119\052\203\116\002\212\012\136\057\222\096\027\083\027\240\038\050\236\133\102\161\014\007\088\097\052\164\201\049\202\218\145\014\007\249\155\218\107\242\040\134\131\160\209\156\184\199\021\094\188\241\125\168\031\138\186\042\006\121\162\254\140\236\197\240\093\243\103\128\223\205\187\031\224\127\001\223\178\064\160\135\200\216\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["time-duration-45"] = { fileName = "time-duration-45-620fd0dd2ee1.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\004\169\073\068\065\084\120\156\237\151\141\113\218\088\020\133\207\173\192\074\005\193\021\004\087\176\162\130\144\010\130\043\008\174\032\080\193\226\010\022\087\096\182\002\139\010\076\042\136\082\129\229\010\216\239\073\060\173\036\120\066\194\120\156\204\248\155\057\115\198\143\251\243\046\122\146\140\233\015\231\125\128\183\230\125\128\016\219\237\054\150\116\143\034\180\065\025\114\172\208\218\204\054\248\139\121\205\001\158\176\008\133\072\037\037\146\230\102\150\234\068\078\026\128\205\185\141\125\067\142\091\054\144\225\053\136\113\107\023\168\011\051\005\234\028\227\212\001\030\176\088\005\009\141\071\120\013\098\098\021\199\165\235\016\025\186\161\214\082\061\048\212\027\054\183\197\074\104\218\090\135\240\129\164\129\010\141\081\172\240\096\051\202\205\241\078\024\234\013\027\090\096\223\144\227\150\134\083\188\023\212\152\136\205\074\250\136\154\044\085\092\141\012\111\229\164\001\028\108\096\140\137\038\043\236\100\168\051\147\052\069\023\168\202\146\218\215\120\043\134\222\028\134\024\098\137\246\135\152\155\217\076\045\252\022\003\056\024\034\194\018\073\159\080\149\107\107\185\177\131\003\236\010\222\163\088\210\130\034\055\248\171\178\235\153\170\126\037\050\116\105\129\251\161\109\128\153\164\239\200\051\050\179\068\175\012\125\135\088\162\250\016\115\011\028\165\062\003\124\161\200\010\127\117\014\244\118\092\218\129\055\118\219\000\017\182\066\127\161\059\051\155\008\088\143\085\028\045\135\027\042\017\116\088\143\208\033\050\084\198\123\200\075\085\127\196\222\217\110\015\085\130\003\132\160\240\019\022\033\071\070\209\015\120\215\245\016\101\188\135\188\137\164\127\144\039\037\230\018\175\097\168\023\020\222\098\037\020\205\107\176\220\105\061\192\051\225\123\067\146\154\097\023\200\115\069\220\006\047\201\155\244\129\162\181\013\081\048\175\193\114\167\245\003\060\163\049\225\137\026\144\186\194\062\035\207\013\113\011\188\036\111\210\007\138\214\054\068\193\188\006\203\189\214\187\064\234\068\245\099\180\054\179\088\021\058\023\243\080\116\139\149\080\048\175\193\114\175\245\046\144\026\075\122\064\158\181\029\027\096\151\116\143\028\095\072\072\084\129\207\183\216\081\200\203\107\019\030\138\207\208\006\205\173\209\195\067\234\016\123\068\158\013\177\087\120\073\222\164\010\073\079\088\132\028\025\009\031\240\018\062\079\084\060\090\091\033\047\175\077\252\022\059\198\200\194\067\212\242\137\203\235\122\106\127\056\136\111\077\224\227\049\118\143\090\033\045\207\035\062\195\046\080\027\107\107\028\013\015\249\173\251\169\253\225\032\062\085\253\005\114\105\141\055\032\049\099\108\138\134\232\224\230\200\201\107\019\027\171\120\033\030\140\219\177\119\165\029\228\014\177\071\228\249\065\156\091\043\201\155\084\033\041\081\253\136\140\044\112\121\171\144\183\197\074\200\217\171\093\133\240\163\241\132\196\058\225\038\078\084\031\224\218\090\254\157\245\144\183\197\074\200\217\171\093\133\240\163\241\132\076\212\247\049\074\210\020\251\027\121\254\037\105\140\183\066\222\022\043\033\039\175\205\114\172\226\158\137\080\136\103\194\247\062\039\119\133\125\070\158\027\226\022\120\073\222\164\010\073\067\236\017\121\014\158\207\038\228\133\006\120\194\034\212\198\218\026\223\172\227\064\238\021\113\027\188\036\111\210\132\196\084\245\027\249\218\142\028\035\114\050\236\002\057\158\137\143\240\230\122\136\145\053\238\051\242\038\170\031\159\095\102\054\080\003\067\123\144\188\148\244\021\121\082\146\047\241\032\228\196\042\158\054\142\049\241\137\160\178\126\104\136\053\154\249\216\042\228\253\196\006\250\159\091\226\166\120\013\067\123\144\060\144\228\010\084\153\091\224\087\209\185\161\255\076\103\248\065\051\083\189\072\134\070\214\056\131\231\134\190\067\236\001\069\200\051\183\192\151\215\054\128\043\144\170\126\233\051\116\105\129\031\216\047\101\215\243\039\114\238\121\070\131\080\207\224\000\014\010\078\084\191\145\028\027\052\178\064\193\083\161\087\132\061\160\033\170\114\109\045\015\144\214\001\028\020\158\169\126\148\028\025\026\217\153\142\019\061\134\216\003\138\080\149\185\005\142\142\231\232\000\014\026\044\085\127\042\057\050\180\160\193\028\063\025\106\127\199\166\040\066\085\238\236\192\143\248\038\134\142\066\019\087\124\129\190\162\038\169\138\071\225\029\222\025\106\186\090\051\073\003\237\115\135\166\212\204\240\086\012\117\134\166\051\237\031\039\143\107\150\168\120\230\167\226\230\099\003\027\220\229\013\049\247\048\024\136\119\004\138\181\255\141\123\230\118\228\216\084\049\212\011\054\051\081\113\053\220\134\206\137\123\218\184\111\125\169\030\244\030\192\193\016\017\054\069\161\171\209\151\057\090\176\249\012\239\133\161\147\097\144\129\138\065\198\232\035\234\195\047\180\066\110\227\169\078\196\208\089\096\152\033\022\171\024\198\017\161\079\200\241\003\101\200\177\066\009\155\222\224\047\230\108\003\188\021\239\003\188\053\127\252\000\255\001\061\028\021\079\089\232\155\132\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["time-duration-60"] = { fileName = "time-duration-60-ba5f3e273ca3.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\005\009\073\068\065\084\120\156\237\152\141\113\211\074\020\133\207\173\032\162\002\228\010\080\042\120\114\005\248\085\128\093\001\166\002\228\010\048\021\224\084\064\168\032\114\005\152\010\226\084\128\092\129\249\054\242\058\090\253\057\114\204\048\204\240\205\156\057\147\221\123\247\238\149\214\139\141\233\047\231\095\003\127\154\127\013\120\246\251\125\130\189\069\169\074\034\148\032\199\006\021\200\113\139\214\102\182\193\095\204\139\026\096\211\177\164\143\040\149\020\107\024\091\073\185\164\133\153\109\117\038\134\006\195\198\035\236\061\202\116\025\050\073\159\105\164\192\007\049\184\001\054\063\149\244\009\069\232\146\020\232\003\077\172\052\128\065\013\176\121\119\092\050\181\179\067\185\202\051\190\021\098\051\091\001\121\177\164\088\165\038\040\149\116\133\218\200\200\091\224\207\194\208\073\216\064\132\125\066\083\053\121\064\174\232\074\003\096\205\169\200\147\244\026\213\089\169\124\027\005\222\139\161\147\080\236\011\054\085\136\123\226\110\227\075\252\108\088\059\147\052\071\087\168\202\138\181\103\120\047\134\122\057\020\248\136\170\184\205\167\020\216\224\047\134\026\009\150\171\217\196\194\204\050\245\208\219\000\011\079\037\125\065\085\126\032\183\249\002\191\024\212\138\176\092\210\027\084\101\102\061\199\179\179\129\195\130\247\200\185\103\135\098\022\044\240\139\115\168\185\085\248\038\010\052\178\142\154\125\013\100\010\143\142\219\124\202\066\027\252\183\065\221\004\203\021\054\177\176\142\163\212\218\000\139\196\042\159\126\021\119\043\044\241\223\014\245\051\133\015\207\049\178\195\181\092\165\171\129\149\164\119\200\243\096\102\177\106\016\055\193\222\163\004\069\168\074\129\254\039\047\087\005\114\082\149\155\075\144\099\131\022\214\140\219\042\188\098\111\204\108\170\026\134\026\144\124\143\197\122\098\102\181\015\018\049\019\236\043\234\163\032\239\021\254\008\057\153\202\205\183\177\176\202\049\033\118\170\240\002\217\050\063\194\003\012\005\144\152\096\223\145\103\071\098\132\007\016\151\075\250\015\245\113\204\037\062\149\116\135\250\024\091\229\077\144\083\096\087\200\115\205\252\006\063\210\214\064\166\240\041\125\035\105\130\007\016\183\199\250\216\161\009\185\185\128\240\092\167\027\094\155\089\170\003\228\220\098\111\145\231\003\243\075\252\072\091\003\185\194\066\051\171\029\031\007\113\123\236\008\049\141\181\170\016\254\019\139\144\231\026\185\191\239\144\167\096\153\087\248\035\228\076\021\030\163\181\085\026\116\052\138\146\148\043\108\096\108\135\167\088\133\184\061\118\132\152\198\090\085\008\111\141\103\184\117\220\193\084\170\176\193\181\061\163\129\123\044\214\019\035\107\185\190\136\219\099\093\228\042\063\148\185\014\016\030\196\051\103\088\231\184\131\169\004\251\142\060\027\166\175\241\035\199\096\015\073\157\011\086\033\044\136\235\096\108\135\038\008\015\226\025\127\092\151\225\214\113\015\211\189\243\193\031\014\226\123\019\060\132\005\113\029\172\237\240\202\009\015\226\025\127\092\151\225\214\113\015\211\189\243\193\031\014\226\183\010\255\001\025\217\240\035\228\041\200\125\133\055\226\025\127\172\205\112\235\184\131\169\250\017\250\193\180\027\059\114\012\246\144\148\235\005\031\098\134\047\050\238\096\042\213\025\031\226\092\097\003\051\027\112\141\050\220\053\094\096\087\200\051\070\142\059\228\217\017\030\225\143\144\051\213\025\215\232\028\251\132\060\223\072\154\224\001\196\237\177\083\236\200\141\112\023\159\043\124\048\109\172\173\178\065\114\110\177\183\200\243\129\249\037\126\164\173\129\004\251\142\060\199\115\092\133\184\092\003\054\068\124\170\240\105\183\049\182\202\113\037\231\039\022\033\207\053\243\027\252\072\163\001\007\137\091\133\031\228\153\213\142\017\049\019\236\043\234\099\108\225\134\050\133\095\083\170\044\172\255\203\220\131\153\197\170\097\168\001\201\043\133\095\167\183\036\143\240\000\226\092\019\115\148\160\043\228\089\163\140\156\092\053\200\073\197\156\202\028\199\006\053\098\137\187\199\098\061\241\153\152\057\030\096\168\001\201\177\154\063\104\022\086\121\066\191\019\234\103\106\190\169\145\181\092\231\173\013\056\090\022\041\208\216\106\103\240\210\080\055\193\238\080\132\060\011\235\120\120\125\013\184\005\182\010\143\070\129\070\214\241\003\251\165\028\106\222\035\231\158\029\138\187\106\118\054\224\096\193\169\194\015\146\099\131\198\214\177\224\185\080\043\194\238\080\130\170\204\172\118\129\084\233\109\192\193\194\153\194\163\228\040\208\216\046\116\156\168\145\096\119\040\066\085\022\214\113\116\060\039\027\112\080\096\165\240\086\114\020\104\073\129\005\126\054\172\253\017\155\163\008\085\185\177\150\031\241\117\012\157\132\034\110\241\037\122\135\234\108\085\094\131\055\248\179\097\077\183\086\038\041\086\147\027\052\103\205\002\239\197\208\179\161\104\166\230\113\242\184\098\185\158\254\123\125\199\006\054\184\203\075\048\119\025\196\226\119\050\074\213\124\226\158\133\157\056\054\085\012\013\130\205\076\085\190\013\183\161\075\226\110\027\247\212\087\026\192\224\006\028\052\017\097\115\212\245\054\134\178\064\075\054\095\224\131\048\116\054\052\018\171\108\100\130\094\163\033\060\160\091\228\054\190\213\153\024\186\008\052\147\096\169\202\102\028\017\122\131\028\063\080\129\028\183\040\103\211\027\252\197\092\172\129\063\197\191\006\254\052\127\125\003\191\000\179\007\072\079\022\019\150\193\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["tractor"] = { fileName = "tractor-20497704b9d2.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\196\073\068\065\084\120\156\237\151\205\113\219\086\020\133\207\173\064\100\007\086\005\166\215\089\004\092\101\075\085\096\168\002\071\021\152\218\101\023\165\130\208\051\217\147\217\037\043\129\021\152\174\192\238\064\096\005\240\247\072\061\024\015\255\000\061\166\237\225\055\115\230\104\240\112\238\125\023\124\160\036\211\015\206\101\128\115\115\025\224\220\092\006\056\055\063\255\000\089\150\069\146\214\104\130\134\144\162\059\051\091\169\001\106\047\176\055\104\134\038\200\145\162\027\114\137\122\208\103\128\039\108\130\198\144\178\145\041\094\129\186\011\108\141\234\104\204\149\233\051\064\134\157\194\173\213\124\010\148\077\036\253\138\234\216\147\153\224\157\124\139\001\018\054\051\199\003\040\219\084\119\143\022\100\018\245\192\080\043\244\009\026\081\184\053\195\237\047\036\125\068\069\174\205\236\147\010\112\095\134\229\176\222\090\183\137\206\016\125\006\055\034\146\040\060\030\127\017\251\029\207\225\158\012\203\097\189\179\110\029\157\033\250\012\110\068\036\150\244\055\242\164\196\166\120\014\247\100\088\014\235\157\117\235\232\012\209\103\084\035\098\041\118\133\060\183\086\120\153\089\031\085\183\076\103\136\062\163\026\017\123\192\222\032\079\066\116\142\031\096\125\084\221\050\157\033\250\140\106\068\236\133\090\094\102\214\051\044\135\235\189\234\150\233\012\209\103\116\035\162\137\194\151\121\040\137\164\123\107\249\074\237\220\012\155\200\176\028\138\117\102\060\068\099\133\047\243\088\230\214\048\068\231\102\216\068\134\021\073\116\252\219\197\177\067\137\112\026\252\139\087\032\158\098\087\232\020\182\102\022\169\134\049\003\052\177\067\183\102\230\060\135\120\044\233\001\157\050\068\074\221\041\094\161\117\000\154\191\197\150\026\198\146\102\247\248\073\208\059\195\114\168\105\088\133\218\139\014\242\075\073\111\209\024\238\232\231\158\250\104\232\159\097\057\212\171\221\107\237\069\178\051\236\061\042\243\063\250\003\237\144\099\134\098\073\175\081\153\087\244\220\225\163\096\015\025\150\067\173\218\189\214\094\036\235\054\063\067\158\061\090\080\035\081\013\220\031\073\218\160\043\228\217\113\255\043\124\020\212\028\055\000\185\005\182\070\069\230\214\176\121\015\185\072\210\035\042\114\067\110\131\015\134\122\025\150\067\157\202\094\029\149\139\228\150\010\207\254\059\051\139\213\003\178\043\133\199\233\222\204\150\026\001\181\050\044\135\058\149\189\058\042\023\201\037\010\127\123\206\173\240\244\089\143\244\229\019\114\079\056\209\051\207\107\143\200\179\181\134\239\239\058\200\191\198\098\029\143\239\004\229\080\167\178\087\071\229\034\069\158\176\098\120\074\054\197\015\148\214\083\214\166\248\001\214\220\117\183\238\009\214\155\120\206\173\081\164\102\130\125\120\234\006\112\055\093\033\079\016\044\173\239\089\155\224\007\088\115\063\063\033\079\176\222\004\185\071\044\082\059\009\181\230\120\128\161\000\138\037\106\063\066\177\142\191\089\029\049\107\027\252\000\107\145\006\030\033\050\177\250\255\189\116\107\133\255\041\028\117\003\044\053\254\037\254\015\251\013\157\194\059\180\212\145\127\208\047\200\179\181\210\003\049\020\192\038\022\216\026\021\153\091\225\083\168\131\092\164\240\233\143\229\218\190\252\207\048\195\222\035\079\229\157\170\012\224\032\184\195\094\034\079\138\110\008\039\170\129\251\035\029\135\158\160\083\185\182\230\001\246\172\077\240\156\166\001\102\088\049\232\089\233\168\015\200\241\018\197\058\234\107\177\065\247\040\069\127\162\005\242\108\173\235\008\121\024\098\169\240\093\024\194\029\141\030\240\078\232\019\235\107\190\196\069\040\190\212\240\033\122\111\222\067\159\068\225\055\095\029\091\043\061\125\071\235\000\014\138\207\176\149\142\199\165\013\119\172\098\154\236\240\065\208\099\130\109\080\211\016\091\180\160\118\138\007\024\234\005\077\022\216\012\069\058\186\099\135\018\225\020\223\224\039\065\143\088\060\004\133\245\087\212\094\169\129\222\003\124\175\092\006\056\055\151\001\206\205\101\128\115\243\195\015\240\025\194\118\159\064\238\161\207\120\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["user"] = { fileName = "user-953460c6338e.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\002\205\073\068\065\084\120\156\237\152\129\077\227\064\016\069\103\042\192\169\228\156\010\206\169\000\083\193\133\018\168\000\167\003\058\032\169\128\080\193\153\010\048\149\224\084\144\123\035\107\079\113\004\100\119\214\058\046\082\158\244\245\037\180\251\119\062\089\019\025\149\051\231\082\224\187\185\020\056\102\191\223\095\099\037\170\100\112\163\067\173\224\170\250\140\079\198\100\005\024\188\196\030\145\249\087\116\232\086\085\205\179\153\164\000\195\223\099\141\164\209\080\098\133\103\161\040\011\134\111\068\196\010\120\184\163\196\003\238\038\171\000\195\151\216\043\058\102\131\214\050\092\023\163\068\075\017\249\133\142\153\083\162\195\093\040\114\067\001\027\190\068\129\029\170\025\168\149\015\096\125\037\034\091\116\133\002\029\235\231\184\011\119\001\134\169\177\039\116\200\066\063\025\062\192\190\074\068\126\163\067\110\216\183\197\147\201\041\208\200\248\238\111\084\117\041\017\176\119\045\227\235\180\082\213\070\028\228\020\104\069\228\039\010\044\244\196\111\063\192\222\074\198\159\194\139\170\086\226\032\167\192\059\086\160\192\140\033\122\252\036\236\045\048\219\031\232\217\059\195\147\201\041\208\099\087\040\144\083\096\199\094\251\089\050\057\005\090\057\243\043\212\200\153\063\196\053\246\132\014\089\232\137\079\129\125\149\140\127\251\198\013\251\182\120\050\238\002\006\195\116\216\015\020\232\145\013\211\202\007\176\190\146\161\116\129\002\111\172\047\113\023\185\005\236\224\087\116\204\090\006\189\033\227\007\090\202\160\099\230\020\232\112\023\089\005\012\074\052\050\126\022\082\184\099\248\007\220\077\118\001\195\089\034\123\120\099\146\002\006\037\074\108\045\195\117\249\010\187\086\075\134\239\240\108\038\043\016\160\072\141\149\168\146\193\141\014\181\130\051\248\022\159\140\201\011\252\107\046\005\190\155\075\001\030\218\107\172\068\149\012\094\160\175\232\081\135\090\193\121\168\159\113\055\238\002\012\094\098\143\200\060\135\014\221\170\243\207\170\171\000\195\223\099\141\076\075\067\137\021\158\132\162\036\024\190\145\244\111\221\088\146\191\157\147\010\048\124\137\189\162\099\054\104\045\092\007\006\232\241\079\033\163\192\074\180\148\241\059\065\096\078\070\135\071\161\040\026\014\183\225\075\020\216\161\154\003\091\113\064\094\037\153\255\039\138\046\192\097\053\246\132\014\089\168\115\248\000\185\149\100\188\224\164\020\104\100\124\247\055\026\249\010\121\010\178\215\050\190\078\043\141\124\197\076\041\208\138\243\037\254\020\100\087\050\254\020\094\052\242\037\063\165\192\059\086\160\192\140\067\122\060\027\178\011\204\242\003\061\217\051\252\036\041\005\246\216\095\056\032\122\111\012\196\187\242\163\022\025\228\187\014\136\133\120\087\126\212\034\131\124\215\001\177\016\239\202\143\090\100\144\239\058\032\022\226\093\249\081\139\012\242\123\236\010\025\059\242\011\124\050\188\249\041\005\042\025\190\053\141\154\003\090\153\016\111\126\116\129\255\149\075\129\239\230\236\011\252\001\097\172\047\064\108\020\179\083\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["users"] = { fileName = "users-3851fa9c7c13.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\003\242\073\068\065\084\120\156\237\152\141\081\219\064\016\133\119\043\176\168\032\116\128\168\032\114\005\049\021\196\174\000\092\065\228\010\098\042\136\092\001\078\005\040\021\160\084\016\058\064\084\224\124\059\202\057\058\235\239\100\051\067\152\240\205\188\121\035\230\237\222\173\117\194\008\149\055\206\251\000\175\205\255\059\192\110\183\251\132\197\040\145\202\141\002\229\130\171\234\119\188\019\234\207\069\228\043\042\209\070\085\115\057\130\209\003\176\112\140\125\067\230\125\020\104\161\170\230\013\232\243\011\059\151\191\088\110\165\170\091\060\024\069\193\176\232\023\044\149\113\164\108\106\133\123\208\171\196\038\232\144\133\170\102\018\136\162\032\088\048\021\017\027\224\024\150\108\106\141\239\161\159\093\095\163\054\214\228\151\248\032\065\003\176\088\140\061\160\067\054\040\147\234\246\027\049\154\139\200\103\116\200\037\155\042\240\061\127\250\222\160\025\154\160\058\083\013\120\046\020\013\194\066\015\088\140\028\207\104\214\181\000\249\068\068\182\104\130\028\005\249\075\188\001\249\008\203\069\228\002\057\114\242\083\188\023\069\189\208\124\134\221\161\058\083\237\216\188\131\186\068\068\238\081\157\043\234\182\120\003\242\017\246\040\254\208\011\029\120\030\066\006\072\197\063\251\027\085\157\075\000\212\102\226\031\167\149\170\166\210\001\249\084\070\174\021\050\064\046\034\031\145\099\170\003\159\190\131\218\068\252\187\240\067\085\019\233\096\108\222\008\025\224\009\179\219\235\056\163\105\137\015\066\109\132\089\189\163\164\246\012\239\132\154\029\230\024\204\135\012\080\098\019\228\056\101\128\103\106\237\103\157\080\083\031\096\048\031\050\064\046\111\252\008\165\050\242\193\114\080\155\201\063\240\016\207\176\059\084\103\170\003\119\129\186\068\252\079\211\184\162\110\139\055\032\031\097\191\144\185\099\161\167\254\026\053\104\094\096\023\200\081\034\219\076\046\045\144\079\164\026\058\066\142\159\228\099\188\001\249\008\187\071\049\114\116\230\235\132\014\096\141\030\208\033\153\084\250\137\140\011\052\151\074\135\092\178\161\002\223\067\223\115\169\142\204\012\069\168\206\084\059\062\160\058\065\003\024\044\150\074\181\216\049\044\217\204\026\223\067\063\187\190\070\109\220\146\191\193\007\009\030\192\096\209\084\198\015\177\100\051\107\220\131\094\079\088\132\014\089\232\192\185\175\051\106\000\131\133\099\044\147\234\184\244\097\199\106\206\102\010\188\001\125\030\069\228\003\114\088\062\037\191\197\131\025\061\128\131\013\204\176\024\037\082\185\081\160\092\240\161\141\080\031\099\169\084\172\201\231\114\004\071\015\240\175\240\062\192\107\243\255\012\192\067\247\009\179\007\047\145\202\035\212\071\137\010\148\011\206\067\250\029\239\132\254\017\246\021\025\183\228\011\124\144\193\001\104\028\099\223\144\249\041\020\104\161\029\027\099\157\123\044\145\191\228\082\013\178\197\059\233\029\128\166\095\176\084\094\022\251\093\191\194\061\088\107\135\181\177\208\158\047\054\069\173\208\047\149\241\223\186\161\044\217\212\026\223\195\122\118\125\141\218\088\104\199\016\173\003\208\044\198\030\208\033\027\148\009\199\129\134\037\222\009\061\034\044\070\115\241\223\009\028\151\244\040\240\061\212\036\210\157\159\106\203\151\157\162\006\052\178\205\199\200\241\140\102\109\013\066\160\095\034\227\254\079\020\099\153\248\127\174\228\228\167\184\135\034\015\138\103\216\029\170\051\213\035\055\239\160\111\034\213\223\252\117\174\232\187\197\027\144\143\176\071\241\135\110\228\219\006\072\197\063\251\027\029\120\173\011\133\222\153\248\199\099\165\227\094\049\111\201\223\224\123\218\006\200\229\200\151\248\033\232\157\136\127\023\126\104\207\075\123\072\190\109\128\039\044\066\142\051\138\074\252\100\232\029\097\214\223\081\210\251\012\111\037\036\223\054\192\014\219\067\065\035\115\010\180\031\213\159\120\111\222\187\048\200\247\022\156\010\237\071\245\039\222\155\247\046\012\242\189\005\167\066\251\081\253\137\247\230\189\011\131\124\111\193\169\208\126\084\127\226\189\121\239\194\032\095\098\019\100\060\147\143\240\023\099\108\255\161\124\219\000\137\084\223\154\198\140\130\092\094\144\177\253\135\242\141\001\222\026\239\003\188\054\111\126\128\223\233\037\227\064\028\241\119\004\000\000\000\000\073\069\078\068\174\066\096\130" },
    ["x"] = { fileName = "x-4e83a59aa354.png", data = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\048\000\000\000\048\008\006\000\000\000\087\002\249\135\000\000\001\155\073\068\065\084\120\156\237\152\209\109\002\049\016\068\119\042\072\210\001\165\080\194\165\131\115\007\233\040\116\192\149\064\043\084\000\029\144\089\037\086\032\156\238\118\237\085\028\020\063\105\181\031\216\227\121\018\063\000\121\112\186\064\107\186\064\107\186\064\107\186\064\107\254\143\192\229\114\217\138\200\158\163\036\000\019\119\024\204\031\184\222\057\202\043\243\015\098\192\035\112\226\122\230\100\018\128\157\004\192\236\081\190\203\043\103\102\191\112\175\226\017\056\115\061\113\174\073\168\148\096\238\040\183\229\149\035\128\141\024\000\199\004\031\026\184\246\156\159\036\020\074\048\115\148\251\242\138\126\133\038\238\085\204\002\202\194\131\009\078\137\168\044\151\128\018\241\112\068\070\198\045\160\212\020\168\185\059\071\145\128\082\082\164\228\206\026\197\002\138\167\144\231\172\135\042\001\197\082\204\114\166\148\106\001\101\169\032\071\153\253\012\149\229\021\112\066\088\144\152\035\033\160\188\018\038\160\024\037\018\130\202\043\161\002\202\138\068\066\096\121\165\011\092\179\082\062\147\016\040\017\038\096\044\159\073\008\146\008\017\088\040\159\056\202\236\103\008\144\000\167\138\165\242\248\042\104\057\083\074\149\128\167\152\231\172\135\098\129\146\066\037\119\214\040\018\168\041\082\115\119\014\183\064\068\129\136\140\140\075\032\242\225\168\044\179\000\031\028\184\030\247\071\061\031\059\113\061\115\174\073\040\044\159\097\238\040\247\018\191\242\191\080\066\101\249\012\179\071\185\149\056\002\216\136\001\112\076\240\145\173\136\076\156\051\231\141\015\076\220\097\048\127\224\218\201\103\254\200\252\131\024\048\011\252\085\186\064\107\186\064\107\186\064\107\186\064\107\030\094\224\003\192\228\244\049\064\061\096\108\000\000\000\000\073\069\078\068\174\066\096\130" },
} }
end

__modules["core.Instance"] = function(require)
-- Propósito: Reserva la instancia pública y sus valores iniciales.
return function(context)
    local genv = (getgenv and getgenv()) or _G
    if genv.NextUI and genv.NextUI.Destroy then
        local stopped, result = pcall(genv.NextUI.Destroy, genv.NextUI)
        if not stopped or result == false then
            error("Previous NextUI instance could not be closed", 0)
        end
    end

    local NextUI = {
        Version = context.metadata.version,
        ApiVersion = context.metadata.apiVersion,
        Flags = {},
        Options = {},
        ThemeName = "Rose",
        ThemeOrder = table.clone(context.ThemeOrder),
        ToggleKeys = { Enum.KeyCode.Insert, Enum.KeyCode.RightShift },
        ConfigFolder = "NextUI",
        DataFolder = nil,
        Windows = {},
        _conns = {},
        _glass = {},
        _glassLayers = {},
        _binds = {},
        _paints = {},
        _drops = {},
        _configLists = {},
        _tips = {},
        _index = {},
        _scrollers = {},
        TipLength = 16,
        ButtonTipLength = 22,
        TitleCase = true,
        TextScale = 1.15,
        ThemeSweep = true,
        BlurMode = "Parts",
        BlurSize = 16,
        _wipes = {},
    }

    NextUI.Theme = context.T
    context.NextUI = NextUI
    context.genv = genv
end
end

__modules["core.Lifecycle"] = function(require)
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
end

__modules["core.Metadata"] = function(require)
-- Propósito: Centraliza la versión, contrato y presentación de la biblioteca.
return function(context)
    context.metadata = { version = "1.3.5-valhalla.47", apiVersion = 4 }
    context.INTRO_ICON = false
    context.INTRO_TITLE = "Next Development"
    context.INTRO_SUBTITLE = "UI by diser.me/nextui/"
end
end

__modules["core.Primitives"] = function(require)
-- Propósito: Compone las familias de herramientas compartidas de UI.
return function(context)
    require("rendering.Instances")(context)
    require("text.Metrics")(context)
    require("rendering.Badges")(context)
    require("assets.ImageLoader")(context)
    require("input.Connections")(context)
    require("input.Pointer")(context)
    require("rendering.Tooltips")(context)
    require("core.Callbacks")(context)
    require("rendering.Feedback")(context)
    require("input.Keybinds")(context)
end
end

__modules["core.Registry"] = function(require)
-- Propósito: Retira referencias a instancias visuales destruidas.
return function(context)
    local NextUI = context.NextUI
    function NextUI:_IsAlive(inst)
        -- Nota: gethui puede alojar una GUI viva fuera del DataModel; Destroy deja sus instancias sin padre.
        return inst ~= nil and inst.Parent ~= nil
    end
    function NextUI:_Prune()
        local function keep(list, get)
            local w = 0
            for i = 1, #list do
                local e = list[i]
                local inst = get(e)
                if self:_IsAlive(inst) then
                    w = w + 1
                    list[w] = e
                end
            end
            for i = #list, w + 1, -1 do
                list[i] = nil
            end
        end
        keep(self._binds, function(e)
            return e[1]
        end)
        keep(self._glass, function(e)
            return e[1]
        end)
        keep(self._glassLayers, function(e)
            return e[1]
        end)
        keep(self._tips, function(e)
            return e.label
        end)
        keep(self._index, function(e)
            return e.frame
        end)
        keep(self._scrollers, function(e)
            return e.holder
        end)
        local ps, pw = self._paints, 0
        for i = 1, #ps do
            local p = ps[i]
            if not p[2] or self:_IsAlive(p[2]) then
                pw = pw + 1
                ps[pw] = p
            end
        end
        for i = #ps, pw + 1, -1 do
            ps[i] = nil
        end
        local connections, count = self._conns, 0
        for _, connection in ipairs(connections) do
            if connection.Connected then
                count += 1
                connections[count] = connection
            end
        end
        for index = #connections, count + 1, -1 do
            connections[index] = nil
        end
    end
end
end

__modules["core.Services"] = function(require)
-- Propósito: Obtiene los servicios Roblox usados por la biblioteca.
return function()
    local UIS = game:GetService("UserInputService")
    local TS = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local CoreGui = game:GetService("CoreGui")
    local HttpService = game:GetService("HttpService")
    local RunService = game:GetService("RunService")
    local TextService = game:GetService("TextService")
    local ContentProvider = game:GetService("ContentProvider")

    return {
        UIS = UIS,
        TS = TS,
        Players = Players,
        CoreGui = CoreGui,
        HttpService = HttpService,
        RunService = RunService,
        TextService = TextService,
        ContentProvider = ContentProvider,
    }
end
end

__modules["input.Connections"] = function(require)
-- Propósito: Registra conexiones para su liberación al cerrar.
return function(context)
    local NextUI = context.NextUI
    local function connect(signal, fn, owner)
        local c = signal:Connect(fn)
        table.insert(NextUI._conns, c)
        if owner then
            owner.Destroying:Connect(function()
                c:Disconnect()
            end)
        end
        return c
    end

    context.connect = connect
end
end

__modules["input.Keybinds"] = function(require)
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
end

__modules["input.Pointer"] = function(require)
-- Propósito: Interpreta puntero, toques y visibilidad interactiva.
return function(context)
    local function isPress(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    local function isMove(i)
        return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
    end

    local function inside(o, p)
        local a, s = o.AbsolutePosition, o.AbsoluteSize
        return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
    end

    local function hoverable(label, p, ignoreCovered)
        if not inside(label, p) then
            return false
        end
        local o = label.Parent
        while o do
            if o:IsA("GuiObject") then
                if not o.Visible or (not ignoreCovered and o:GetAttribute("Covered")) then
                    return false
                end
                if (o.ClipsDescendants or o:IsA("ScrollingFrame")) and not inside(o, p) then
                    return false
                end
            elseif o:IsA("ScreenGui") and not o.Enabled then
                return false
            end
            o = o.Parent
        end
        return true
    end

    context.isPress = isPress
    context.isMove = isMove
    context.inside = inside
    context.hoverable = hoverable
end
end

__modules["locales.en"] = function(require)
-- Propósito: Contiene los textos nativos de la biblioteca.
return {
    excluded = "Excluded",
    mainTab = "Main",
    iconUnavailable = "Could not load icon {name}: {details}",
    keybindListTitle = "Keybinds",
    keyNone = "None",
    keybindCapture = "Press a key...",
    mouseButton2 = "Mouse 2",
    mouseButton3 = "Mouse 3",
    searchPlaceholder = "Search...",
    favoritesSearchPlaceholder = "Search to add favorites...",
    keyModes = { Press = "Press", Toggle = "Toggle", Hold = "Hold" },
    themeTitle = "Theme",
    customThemesTitle = "Custom themes",
    settingsTitle = "Settings",
    glass = "Glass",
    glassBlur = "Glass blur",
    keybindList = "Keybind list",
    copyDiscordInvite = "Copy Discord invite",
    copied = "Copied",
    discordInviteCopied = "Discord invite copied to the clipboard.",
    notSupported = "Not supported",
    noSetclipboard = "Your executor does not provide setclipboard.",
    quitTitle = "Quit?",
    quitContent = "Do you want to close the UI?",
    dontAskAgain = "Don't ask again",
    quitButton = "Exit",
    cancelButton = "Cancel",
    themeNames = {
        Rose = "Rose",
        Crimson = "Crimson",
        Onyx = "Onyx",
        Dark = "Dark",
        Darker = "Darker",
        Light = "Light",
        Aqua = "Aqua",
        Lagoon = "Lagoon",
        Amethyst = "Amethyst",
        Emerald = "Emerald",
        Toxic = "Toxic",
        Noir = "Noir",
    },
    typeHere = "Type here",
    none = "None",
    noItems = "No items",
    noMatches = "No matches",
    noResults = "No results",
    noFavorites = "No favorites yet. Search above and click the star to add one.",
    dialog = "Dialog",
    ok = "OK",
    executor = "Executor",
    executorUnknown = "Not detected",
    fps = "FPS",
    ping = "Ping",
    options = "Options",
    color = "Color",
    collapseSidebar = "Collapse Sidebar",
    config = {
        title = "Config",
        description = "Saved configs in your workspace",
        newName = "New config name",
        nameHint = "Existing names get (1), (2) and so on",
        save = "Save config",
        saveHint = "Creates a new config from the name above",
        update = "Update config",
        updateHint = "Overwrites the selected config with your current settings",
        load = "Load config",
        delete = "Delete config",
        deleteTitle = "Delete config?",
        deleteButton = "Delete",
        cancel = "Cancel",
        noConfig = "No config",
        selectFirst = "Select a config first.",
        saved = "Config saved",
        saveFailed = "Could not save",
        noFileAccess = "Your executor has no file access.",
        updated = "Config updated",
        updateFailed = "Could not update",
        loaded = "Config loaded",
        notFound = "Not found",
        missing = "That config no longer exists.",
        deleted = "Deleted",
        deleteContent = '"{name}" will be removed from your workspace.',
    },
    rainbow = "Rainbow",
    selectPlaceholder = "Select...",
    favoritesTitle = "Favorites",
    searchNoResults = 'No results for "{query}"',
}
end

__modules["locales.es"] = function(require)
-- Propósito: Contiene los textos nativos de la biblioteca.
return {
    excluded = "Excluido",
    mainTab = "Principal",
    iconUnavailable = "No se pudo cargar el icono {name}: {details}",
    keybindListTitle = "Atajos de teclado",
    keyNone = "Ninguna",
    keybindCapture = "Presiona una tecla...",
    mouseButton2 = "Ratón 2",
    mouseButton3 = "Ratón 3",
    searchPlaceholder = "Buscar...",
    favoritesSearchPlaceholder = "Buscar para agregar favoritos...",
    keyModes = { Press = "Pulsar", Toggle = "Alternar", Hold = "Mantener" },
    themeTitle = "Tema",
    customThemesTitle = "Temas personalizados",
    settingsTitle = "Ajustes",
    glass = "Efecto vidrio",
    glassBlur = "Desenfoque del vidrio",
    keybindList = "Lista de teclas",
    copyDiscordInvite = "Copiar invitación de Discord",
    copied = "Copiado",
    discordInviteCopied = "Invitación de Discord copiada al portapapeles.",
    notSupported = "No compatible",
    noSetclipboard = "Tu ejecutor no ofrece setclipboard.",
    quitTitle = "¿Quieres cerrar la interfaz?",
    quitContent = "Se cerrará la interfaz.",
    dontAskAgain = "No volver a preguntar",
    quitButton = "Salir",
    cancelButton = "Cancelar",
    themeNames = {
        Rose = "Rosa",
        Crimson = "Carmesí",
        Onyx = "Ónix",
        Dark = "Oscuro",
        Darker = "Más oscuro",
        Light = "Claro",
        Aqua = "Aqua",
        Lagoon = "Laguna",
        Amethyst = "Amatista",
        Emerald = "Esmeralda",
        Toxic = "Tóxico",
        Noir = "Noir",
    },
    typeHere = "Escribe aquí",
    none = "Ninguno",
    noItems = "No hay elementos",
    noMatches = "No hay coincidencias",
    noResults = "Sin resultados",
    noFavorites = "Todavía no hay favoritos. Busca y pulsa la estrella para agregar uno.",
    dialog = "Diálogo",
    ok = "Aceptar",
    executor = "Ejecutor",
    executorUnknown = "No detectado",
    fps = "FPS",
    ping = "Ping",
    options = "Opciones",
    color = "Color",
    collapseSidebar = "Contraer barra lateral",
    config = {
        title = "Configuración",
        description = "Configuraciones guardadas en tu espacio de trabajo",
        newName = "Nombre de la nueva configuración",
        nameHint = "Los nombres existentes reciben (1), (2), etc.",
        save = "Guardar configuración",
        saveHint = "Crea una configuración con el nombre indicado",
        update = "Actualizar configuración",
        updateHint = "Reemplaza la configuración seleccionada con tus ajustes actuales",
        load = "Cargar configuración",
        delete = "Eliminar configuración",
        deleteTitle = "¿Eliminar configuración?",
        deleteButton = "Eliminar",
        cancel = "Cancelar",
        noConfig = "Ninguna configuración",
        selectFirst = "Selecciona una configuración primero.",
        saved = "Configuración guardada",
        saveFailed = "No se pudo guardar",
        noFileAccess = "Tu ejecutor no tiene acceso a archivos.",
        updated = "Configuración actualizada",
        updateFailed = "No se pudo actualizar",
        loaded = "Configuración cargada",
        notFound = "No encontrada",
        missing = "Esa configuración ya no existe.",
        deleted = "Eliminada",
        deleteContent = 'Se eliminará "{name}" de tu espacio de trabajo.',
    },
    rainbow = "Arcoíris",
    selectPlaceholder = "Selecciona...",
    favoritesTitle = "Favoritos",
    searchNoResults = 'Sin resultados para "{query}"',
}
end

__modules["localization.Bindings"] = function(require)
-- Propósito: Enlaza textos y metadatos al idioma y libera sus observadores.
return function(context)
    local nextUI = context.NextUI
    local bindings = {}
    local sequence = 0

    function nextUI:BindLocalization(owner, callback)
        assert(owner and type(callback) == "function", "Expected an owner and callback")
        assert(not self._destroyed and not self._destroying, "NextUI instance is closing")
        sequence = sequence + 1
        local entry = { callback = callback, order = sequence }
        local connection
        local function disconnect()
            bindings[entry] = nil
            if connection then
                connection:Disconnect()
                connection = nil
            end
        end
        entry.disconnect = disconnect
        bindings[entry] = true
        connection = owner.Destroying:Connect(disconnect)
        local ok, message = pcall(callback)
        if not ok then
            disconnect()
            error(message, 2)
        end
        return disconnect
    end

    nextUI:On("LocalizationChanged", function()
        local snapshot = {}
        for entry in pairs(bindings) do
            table.insert(snapshot, entry)
        end
        table.sort(snapshot, function(a, b)
            return a.order < b.order
        end)
        for _, entry in ipairs(snapshot) do
            if bindings[entry] then
                local ok, message = pcall(entry.callback)
                if not ok then
                    warn("[NextUI][Localization] " .. tostring(message))
                end
            end
        end
    end)
    nextUI:On("Destroying", function()
        for entry in pairs(table.clone(bindings)) do
            entry.disconnect()
        end
    end)

    function nextUI:Message(key, fallback, values)
        assert(type(key) == "string" and key ~= "", "Message requires a key")
        return { __nextUIText = true, key = key, fallback = fallback, values = values }
    end

    function nextUI:ResolveText(value)
        if type(value) == "table" and value.__nextUIText then
            return self:Translate(value.key, value.values, value.fallback)
        end
        return tostring(value == nil and "" or value)
    end

    context.bindText = function(owner, property, message)
        nextUI:BindLocalization(owner, function()
            owner[property] = nextUI:ResolveText(message)
        end)
    end

    context.optionText = function(options, field, fallback)
        if options[field .. "Key"] then
            local original = options._localizationFallbacks and options._localizationFallbacks[field]
            local text = original and original.value or options[field]
            if original and original.value == nil then
                text = nil
            end
            return nextUI:Message(options[field .. "Key"], text or fallback, options[field .. "Values"])
        end
        return options[field] or fallback
    end

    context.localizeOptions = function(options)
        if type(options) ~= "table" or options.__nextUIText then
            return options
        end
        local result = table.clone(options)
        result._localizationFallbacks = table.clone(options._localizationFallbacks or {})
        for _, field in ipairs({ "Title", "Name", "Description", "Placeholder", "ListeningText", "SubTitle", "Content" }) do
            if options[field .. "Key"] then
                if not result._localizationFallbacks[field] then
                    result._localizationFallbacks[field] = { value = options[field] }
                end
                result[field] = nextUI:ResolveText(context.optionText(options, field))
            end
        end
        return result
    end

    context.bindOption = function(owner, options, field, setter)
        if options[field .. "Key"] then
            -- Nota: Conserva el respaldo original, no la traducción calculada al construir.
            local message = context.optionText(options, field)
            return nextUI:BindLocalization(owner, function()
                setter(nextUI:ResolveText(message))
            end)
        end
        return nil
    end
end
end

__modules["localization.Localizer"] = function(require)
-- Propósito: Conecta y protege el traductor inyectado.
return function(context)
    local NextUI = context.NextUI
    local catalogs = { es = require("locales.es"), en = require("locales.en") }
    local provider, disconnectProvider, unregisterCatalogs
    local function detach()
        local disconnect, unregister = disconnectProvider, unregisterCatalogs
        provider, disconnectProvider, unregisterCatalogs = nil, nil, nil
        for _, dispose in ipairs({ disconnect, unregister }) do
            local ok, message = pcall(dispose)
            if not ok then
                warn("[NextUI][Localization] " .. tostring(message))
            end
        end
    end
    NextUI:On("Destroying", detach)

    function NextUI:SetLocalization(value)
        assert(type(value) == "table", "Localization provider must be a table")
        for _, method in ipairs({ "registerNamespace", "translate", "getLanguage", "subscribe" }) do
            assert(type(value[method]) == "function", "Localization provider requires " .. method)
        end
        if value == provider then
            return
        end
        local unregister = value:registerNamespace("ui", catalogs)
        assert(type(unregister) == "function", "Namespace registration must return a disposer")
        local ok, disconnect = pcall(value.subscribe, value, function()
            self:RefreshLocalization()
        end)
        if not ok or type(disconnect) ~= "function" then
            unregister()
            error(ok and "Subscription must return a disposer" or disconnect, 2)
        end
        detach()
        provider, disconnectProvider, unregisterCatalogs = value, disconnect, unregister
        self._localizer = nil
        self:RefreshLocalization()
    end
    -- Nota: Hook de localización; traduce etiquetas visibles sin cambiar los IDs internos.
    function NextUI:SetLocalizer(localizer)
        detach()
        self._localizer = type(localizer) == "function" and localizer or nil
        self:RefreshLocalization()
    end

    function NextUI:RefreshLocalization()
        if self._refreshingLocalization then
            return false
        end
        self._refreshingLocalization = true
        self:_Emit("LocalizationChanged")
        self._refreshingLocalization = false
        return true
    end

    function NextUI:Translate(key, values, fallback)
        if provider then
            local ok, text = pcall(provider.translate, provider, key, values, fallback)
            if ok and type(text) == "string" and text ~= "" and text ~= key then
                return text
            end
        end
        if key:sub(1, 3) == "ui." then
            return self:Localize(key:sub(4), fallback, values)
        end
        return tostring(fallback or key)
    end

    function NextUI:Localize(key, fallback, values)
        local defaultText = tostring(fallback == nil and key or fallback)
        if provider then
            local ok, text = pcall(provider.translate, provider, "ui." .. key, values, fallback)
            if ok and type(text) == "string" and text ~= "" and text ~= "ui." .. key then
                return text
            end
        end
        if type(self._localizer) ~= "function" then
            if fallback == nil then
                local value = catalogs.en
                for part in key:gmatch("[^%.]+") do
                    value = type(value) == "table" and value[part] or nil
                end
                defaultText = type(value) == "string" and value or defaultText
            end
            return (
                defaultText:gsub("{([%w_]+)}", function(name)
                    if type(values) == "table" and values[name] ~= nil then
                        return tostring(values[name])
                    end
                    return "{" .. name .. "}"
                end)
            )
        end
        local ok, translated = pcall(self._localizer, key, defaultText, values)
        if ok and type(translated) == "string" and translated ~= "" then
            return translated
        end
        return defaultText
    end
end
end

__modules["localization.SearchText"] = function(require)
-- Propósito: Compara búsquedas español/inglés sin alterar los offsets UTF-8 usados al resaltar.
return function(text)
    return (
        tostring(text):lower():gsub(utf8.charpattern, function(character)
            local codepoint = utf8.codepoint(character)
            if codepoint >= 0xC0 and codepoint <= 0xDE and codepoint ~= 0xD7 then
                return utf8.char(codepoint + 0x20)
            end
            return character
        end)
    )
end
end

__modules["nextui"] = function(require)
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
end

__modules["notifications.NextNotify"] = function(require)
--[[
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

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local env = (getgenv and getgenv()) or _G

if env.__DiserNotify then
    pcall(function()
        env.__DiserNotify:Destroy()
    end)
end

local Notify = {}
local iconResolver
function Notify:SetIconResolver(resolver)
    assert(resolver == nil or type(resolver) == "function", "Invalid icon resolver")
    iconResolver = resolver
end
Notify.Version = "1.4.1"

local Config = {
    Side = "Left",
    Width = 300,
    MinHeight = 58,
    Spacing = 8,
    OffsetX = 16,
    OffsetY = 16,
    MaxVisible = 6,
    Duration = 3,
    BorderThickness = 2,
    CornerRadius = 8,
    SlideTime = 0.35,
    PauseOnHover = true,
    Stack = true,
    Queue = false,
    SwipeToDismiss = true,
    Fan = false,
    FanPeek = 12,
    FanVisible = 3,
    RightClickDismiss = true,
    Theme = "Dark",
    Background = Color3.fromRGB(24, 24, 28),
    BackgroundTransparency = 0,
    StrokeColor = Color3.new(1, 1, 1),
    StrokeTransparency = 0.9,
    GlyphColor = Color3.fromRGB(20, 20, 24),
    TitleColor = Color3.fromRGB(255, 255, 255),
    TextColor = Color3.fromRGB(160, 160, 172),
    TitleFont = Enum.Font.GothamMedium,
    TextFont = Enum.Font.Gotham,
}

Notify.Config = Config

local Types = {
    Info = Color3.fromRGB(88, 152, 255),
    Success = Color3.fromRGB(74, 200, 130),
    Warning = Color3.fromRGB(240, 176, 64),
    Error = Color3.fromRGB(240, 86, 96),
}

local THEME_KEYS = {
    "Background",
    "BackgroundTransparency",
    "StrokeColor",
    "StrokeTransparency",
    "GlyphColor",
    "TitleColor",
    "TextColor",
}

local THEME_KEY_SET = {}
for _, key in ipairs(THEME_KEYS) do
    THEME_KEY_SET[key] = true
end

local Themes = {
    Dark = {
        Background = Color3.fromRGB(24, 24, 28),
        BackgroundTransparency = 0,
        StrokeColor = Color3.new(1, 1, 1),
        StrokeTransparency = 0.9,
        GlyphColor = Color3.fromRGB(20, 20, 24),
        TitleColor = Color3.fromRGB(255, 255, 255),
        TextColor = Color3.fromRGB(160, 160, 172),
    },
    Light = {
        Background = Color3.fromRGB(250, 250, 252),
        BackgroundTransparency = 0,
        StrokeColor = Color3.new(0, 0, 0),
        StrokeTransparency = 0.88,
        GlyphColor = Color3.new(1, 1, 1),
        TitleColor = Color3.fromRGB(24, 24, 30),
        TextColor = Color3.fromRGB(90, 90, 104),
    },
    Glass = {
        Background = Color3.fromRGB(20, 22, 30),
        BackgroundTransparency = 0.35,
        StrokeColor = Color3.new(1, 1, 1),
        StrokeTransparency = 0.8,
        GlyphColor = Color3.fromRGB(20, 20, 24),
        TitleColor = Color3.fromRGB(255, 255, 255),
        TextColor = Color3.fromRGB(190, 195, 210),
    },
    Midnight = {
        Background = Color3.fromRGB(10, 12, 24),
        BackgroundTransparency = 0,
        StrokeColor = Color3.fromRGB(88, 152, 255),
        StrokeTransparency = 0.75,
        GlyphColor = Color3.fromRGB(20, 20, 24),
        TitleColor = Color3.fromRGB(235, 240, 255),
        TextColor = Color3.fromRGB(130, 140, 170),
    },
}

local function getStyle(name)
    local theme = name and Themes[name]
    local style = {}
    for _, key in ipairs(THEME_KEYS) do
        local value
        if theme then
            value = theme[key]
            if value == nil then
                value = Themes.Dark[key]
            end
        else
            value = Config[key]
        end
        style[key] = value
    end
    return style
end

local function create(class, props, children)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    for _, child in ipairs(children or {}) do
        child.Parent = inst
    end
    return inst
end

local function corner(radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function mountGui(gui)
    local candidates = {
        function()
            return gethui and gethui()
        end,
        function()
            return game:GetService("CoreGui")
        end,
        function()
            return Players.LocalPlayer:WaitForChild("PlayerGui")
        end,
    }
    for _, getParent in ipairs(candidates) do
        local ok = pcall(function()
            local parent = getParent()
            if parent then
                gui.Parent = parent
            end
        end)
        if ok and gui.Parent then
            return true
        end
    end
    return false
end

local function measureText(text, size, font, width)
    if text == nil or text == "" then
        return 0
    end
    local ok, result = pcall(function()
        return TextService:GetTextSize(text, size, font, Vector2.new(width, 10000))
    end)
    if ok and result then
        return result.Y
    end
    local charsPerLine = math.max(1, math.floor(width / (size * 0.5)))
    return math.ceil(#text / charsPerLine) * (size + 2)
end

-- Nota: Los pictogramas proceden del catálogo inyectado, sin glifos geométricos alternativos.
local function buildGlyph(parent, kind, color, animate)
    local source = iconResolver and iconResolver(kind)
    if not source then
        return
    end
    local glyph = create("ImageLabel", {
        Name = "Glyph",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        Image = source,
        ImageColor3 = color,
        ImageTransparency = animate and 1 or 0,
        ZIndex = 3,
        Parent = parent,
    })
    if animate then
        TweenService
            :Create(
                glyph,
                TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { ImageTransparency = 0 }
            )
            :Play()
    end
end

local function ripple(icon, color, delay)
    task.delay(delay, function()
        if not icon.Parent then
            return
        end
        local disk = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(32, 32),
            BackgroundColor3 = color,
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            ZIndex = 1,
            Parent = icon,
        }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        TweenService:Create(
            disk,
            TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1 }
        ):Play()
        Debris:AddItem(disk, 0.8)
    end)
end

local function shake(icon, baseX)
    task.delay(0.35, function()
        for _, dx in ipairs({ -4, 4, -3, 2, 0 }) do
            if not icon.Parent then
                return
            end
            TweenService:Create(
                icon,
                TweenInfo.new(0.06, Enum.EasingStyle.Sine),
                { Position = UDim2.fromOffset(baseX + dx, icon.Position.Y.Offset) }
            ):Play()
            task.wait(0.06)
        end
    end)
end

local function playIcon(icon, kind, color)
    ripple(icon, color, 0.15)
    ripple(icon, color, 0.75)
    if kind == "Error" then
        shake(icon, 14)
    end
end

local function normalizeButtons(list)
    local result = {}
    if type(list) ~= "table" then
        return result
    end
    for _, item in ipairs(list) do
        if #result >= 3 then
            break
        end
        if type(item) == "string" then
            table.insert(result, { Text = item })
        elseif type(item) == "table" then
            table.insert(result, item)
        end
    end
    return result
end

local gui = create("ScreenGui", {
    Name = "N" .. tostring(math.random(100000, 999999)),
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

pcall(function()
    if syn and syn.protect_gui then
        syn.protect_gui(gui)
    end
end)

mountGui(gui)

local holders = {}

local POSITIONS = {
    left = { name = "Left", h = "Left", v = "Middle" },
    top = { name = "Top", h = "Center", v = "Top" },
    right = { name = "Right", h = "Right", v = "Middle" },
    bottom = { name = "Bottom", h = "Center", v = "Bottom" },
    bottomright = { name = "Bottom Right", h = "Right", v = "Bottom" },
    bottomleft = { name = "Bottom Left", h = "Left", v = "Bottom" },
    topleft = { name = "Top Left", h = "Left", v = "Top" },
    topright = { name = "Top Right", h = "Right", v = "Top" },
}

local function resolvePosition(side)
    local key = string.lower((tostring(side):gsub("[%s_%-]", "")))
    return POSITIONS[key]
end

local function layoutHolder(entry, pos)
    local holder, layout = entry.frame, entry.layout
    local ox, oy = Config.OffsetX, Config.OffsetY

    local ax, px
    if pos.h == "Right" then
        ax, px = 1, UDim.new(1, -ox)
    elseif pos.h == "Center" then
        ax, px = 0.5, UDim.new(0.5, 0)
    else
        ax, px = 0, UDim.new(0, ox)
    end

    local ay, py
    if pos.v == "Bottom" then
        ay, py = 1, UDim.new(1, -oy)
    elseif pos.v == "Top" then
        ay, py = 0, UDim.new(0, oy)
    else
        ay, py = 0.5, UDim.new(0.5, 0)
    end

    holder.AnchorPoint = Vector2.new(ax, ay)
    holder.Position = UDim2.new(px.Scale, px.Offset, py.Scale, py.Offset)
    holder.Size = UDim2.fromOffset(Config.Width, 0)
    layout.HorizontalAlignment = pos.h == "Right" and Enum.HorizontalAlignment.Right
        or pos.h == "Center" and Enum.HorizontalAlignment.Center
        or Enum.HorizontalAlignment.Left
    layout.VerticalAlignment = pos.v == "Bottom" and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
end

local function getHolder(pos)
    local entry = holders[pos.name]
    if not entry then
        local frame = create("Frame", {
            Name = "Holder",
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = gui,
        }, {
            create("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 0),
            }),
        })
        entry = { frame = frame, layout = frame:FindFirstChildOfClass("UIListLayout") }
        holders[pos.name] = entry
        layoutHolder(entry, pos)
    end
    return entry.frame
end

local function applySide()
    for name, entry in pairs(holders) do
        layoutHolder(entry, resolvePosition(name) or POSITIONS.left)
    end
end

applySide()

local active = {}
local queue = {}
local counter = 0
local processQueue
local fanHover = {}

local function refreshFan(name)
    local list = {}
    for _, item in ipairs(active) do
        if item.PosName == name then
            table.insert(list, item)
        end
    end
    table.sort(list, function(a, b)
        return a.Order < b.Order
    end)
    local expanded = (fanHover[name] or 0) > 0
    for i, item in ipairs(list) do
        item.SetFan(#list - i, expanded)
    end
end

local function refreshAllFans()
    for name in pairs(holders) do
        refreshFan(name)
    end
end

function Notify:Send(opts, _fromQueue)
    if type(opts) == "string" then
        opts = { Title = opts }
    end
    opts = opts or {}

    local kind = Types[opts.Type] and opts.Type or "Info"
    local accent = opts.Color or Types[kind]
    local duration = tonumber(opts.Duration) or Config.Duration
    local persistent = duration <= 0 or duration == math.huge
    local title = tostring(opts.Title or kind)
    local content = opts.Content and tostring(opts.Content) or ""
    local pos = resolvePosition(opts.Position) or resolvePosition(Config.Side) or POSITIONS.left
    local style = getStyle(opts.Theme)

    local function makeKey(k, t, c, a)
        return table.concat({
            pos.name,
            k,
            t,
            c,
            tostring(opts.Theme or ""),
            tostring(opts.Icon or ""),
            tostring(a),
        }, "\31")
    end

    local key = makeKey(kind, title, content, accent)

    local newMergeable = Config.Stack
        and opts.Stack ~= false
        and typeof(opts.Callback) ~= "function"
        and not (type(opts.Buttons) == "table" and #opts.Buttons > 0)

    if newMergeable then
        for _, item in ipairs(active) do
            if item.Key == key and item.IsAlive() and item.CanMerge() then
                item.Bump()
                return item
            end
        end
    end

    local mustWait = #active >= Config.MaxVisible or (Config.Queue and not _fromQueue and #queue > 0)

    if mustWait then
        if Config.Queue then
            local entry = { opts = opts, cancelled = false }
            local proxy = {}
            entry.proxy = proxy
            proxy.Dismiss = function()
                if proxy.real then
                    proxy.real.Dismiss()
                else
                    entry.cancelled = true
                    local idx = table.find(queue, entry)
                    if idx then
                        table.remove(queue, idx)
                    end
                end
            end
            proxy.IsAlive = function()
                if proxy.real then
                    return proxy.real.IsAlive()
                end
                return not entry.cancelled
            end
            proxy.Update = function(new)
                if proxy.real then
                    proxy.real.Update(new)
                elseif type(new) == "table" then
                    for k, v in pairs(new) do
                        entry.opts[k] = v
                    end
                end
            end
            proxy.Bump = function() end
            proxy.CanMerge = function()
                return false
            end
            table.insert(queue, entry)
            return proxy
        end
        while #active >= Config.MaxVisible do
            local oldest = table.remove(active, 1)
            oldest.Dismiss()
        end
    end

    local handle = {}
    local closed = false
    local hovering = false
    local hoverCount = 0
    local fanCounted = false
    local dragging = false
    local elapsed = 0
    local conn
    local inputConns = {}

    local W = Config.Width
    local T = Config.BorderThickness
    local R = Config.CornerRadius
    local textX = 58
    local textWidth = W - textX - 14

    local curKind, curAccent = kind, accent
    local curTitle, curContent = title, content
    local curButtons = normalizeButtons(opts.Buttons)
    local hasCustomIcon = opts.Icon ~= nil and opts.Icon ~= ""

    local function hoverIn()
        hoverCount += 1
        hovering = true
    end

    local function hoverOut()
        hoverCount = math.max(0, hoverCount - 1)
        hovering = hoverCount > 0
    end

    local function computeLayout()
        local ch = measureText(curContent, 13, Config.TextFont, textWidth)
        local info = { ch = ch }
        if #curButtons > 0 then
            local textBottom = ch > 0 and 33 + ch or 31
            info.titleY = 13
            info.btnY = textBottom + 8
            info.H = info.btnY + 28 + 13
            info.iconY = (13 + textBottom) / 2
        else
            info.H = ch > 0 and math.max(Config.MinHeight, 46 + ch) or Config.MinHeight
            info.titleY = ch > 0 and 13 or math.floor((info.H - 18) / 2)
            info.iconY = info.H / 2
        end
        return info
    end

    local layoutInfo = computeLayout()
    local H = layoutInfo.H

    local swipeDir
    if pos.h == "Left" then
        swipeDir = Vector2.new(-1, 0)
    elseif pos.h == "Right" then
        swipeDir = Vector2.new(1, 0)
    else
        swipeDir = Vector2.new(0, pos.v == "Top" and -1 or 1)
    end

    local function offFor(height)
        if pos.h == "Left" then
            return UDim2.new(-1.3, 0, 0, 0)
        elseif pos.h == "Right" then
            return UDim2.new(1.3, 0, 0, 0)
        end
        local dist = height + Config.Spacing + 30
        return UDim2.fromOffset(0, pos.v == "Top" and -dist or dist)
    end

    local offPos = offFor(H)

    counter += 1
    handle.Order = counter
    handle.PosName = pos.name

    local wrapper = create("Frame", {
        Name = "Wrapper",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(W, 0),
        LayoutOrder = counter,
        Parent = getHolder(pos),
    })

    TweenService:Create(
        wrapper,
        TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Size = UDim2.fromOffset(W, H + Config.Spacing) }
    ):Play()

    local body = create("Frame", {
        Name = "Body",
        BackgroundColor3 = style.Background,
        BackgroundTransparency = style.BackgroundTransparency,
        BorderSizePixel = 0,
        Position = offPos,
        Size = UDim2.fromOffset(W, H),
        Parent = wrapper,
    }, {
        corner(R),
        create("UIStroke", {
            Color = style.StrokeColor,
            Transparency = style.StrokeTransparency,
            Thickness = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
    })

    local iconFrame = create("Frame", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromOffset(14, layoutInfo.iconY),
        Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = curAccent,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = body,
    }, {
        create("UICorner", { CornerRadius = UDim.new(1, 0) }),
    })

    if hasCustomIcon then
        local image = opts.Icon
        if type(image) == "number" then
            image = "rbxassetid://" .. tostring(image)
        end
        create("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1,
            Image = image,
            ImageColor3 = style.GlyphColor,
            ZIndex = 3,
            Parent = iconFrame,
        })
    else
        buildGlyph(iconFrame, curKind, style.GlyphColor, true)
    end

    playIcon(iconFrame, curKind, curAccent)

    local count = 1
    local badge = create("TextLabel", {
        Name = "Badge",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = style.TitleColor,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        Text = "x1",
        TextSize = 10,
        TextColor3 = style.GlyphColor,
        Visible = false,
        ZIndex = 6,
        Parent = iconFrame,
    }, {
        create("UICorner", { CornerRadius = UDim.new(1, 0) }),
        create("UIPadding", {
            PaddingLeft = UDim.new(0, 5),
            PaddingRight = UDim.new(0, 5),
        }),
    })

    local titleLabel = create("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textX, layoutInfo.titleY),
        Size = UDim2.fromOffset(textWidth, 18),
        Font = Config.TitleFont,
        Text = curTitle,
        TextSize = 14,
        TextColor3 = style.TitleColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 3,
        Parent = body,
    })

    local contentLabel = create("TextLabel", {
        Name = "Content",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textX, 33),
        Size = UDim2.fromOffset(textWidth, math.max(layoutInfo.ch, 1)),
        Font = Config.TextFont,
        Text = curContent,
        TextSize = 13,
        TextColor3 = style.TextColor,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Visible = layoutInfo.ch > 0,
        ZIndex = 3,
        Parent = body,
    })

    local buttonRow = create("Frame", {
        Name = "Buttons",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(textX, layoutInfo.btnY or 0),
        Size = UDim2.fromOffset(textWidth, 28),
        Visible = #curButtons > 0,
        ZIndex = 9,
        Parent = body,
    }, {
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
        }),
    })

    local hardEdge = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.4999, 0),
        NumberSequenceKeypoint.new(0.5, 1),
        NumberSequenceKeypoint.new(1, 1),
    })

    local strokes = {}

    local function makeHalf(isRight)
        local clip = create("Frame", {
            Name = isRight and "RightHalf" or "LeftHalf",
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Position = UDim2.new(isRight and 0.5 or 0, 0, 0, 0),
            Size = UDim2.new(0.5, 0, 1, 0),
            Visible = false,
            ZIndex = 4,
            Parent = body,
        })
        local ring = create("Frame", {
            Name = "Ring",
            BackgroundTransparency = 1,
            Position = UDim2.new(isRight and -1 or 0, T, 0, T),
            Size = UDim2.new(2, -2 * T, 1, -2 * T),
            ZIndex = 4,
            Parent = clip,
        }, { corner(math.max(R - T, 0)) })
        local stroke = create("UIStroke", {
            Color = curAccent,
            Thickness = T,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Parent = ring,
        })
        table.insert(strokes, stroke)
        local gradient = create("UIGradient", {
            Transparency = hardEdge,
            Rotation = isRight and 0 or 180,
            Parent = stroke,
        })
        return clip, gradient
    end

    local rightClip, rightGradient = makeHalf(true)
    local leftClip, leftGradient = makeHalf(false)

    local function setProgress(alpha)
        local angle = math.clamp(alpha, 0, 1) * 360
        rightGradient.Rotation = math.clamp(angle, 0, 180)
        leftGradient.Rotation = math.clamp(angle, 180, 360)
        rightClip.Visible = angle > 0
        leftClip.Visible = angle > 180
    end

    setProgress(0)

    local hit = create("TextButton", {
        Name = "Hit",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 8,
        Parent = body,
    })

    local hoveredButtons = {}

    local function buildButtons()
        for _, child in ipairs(buttonRow:GetChildren()) do
            if child:IsA("TextButton") then
                if hoveredButtons[child] then
                    hoveredButtons[child] = nil
                    hoverOut()
                end
                child:Destroy()
            end
        end
        for i, def in ipairs(curButtons) do
            local primary = def.Primary == true
            local idleTransparency = primary and 0 or 0.9
            local hoverTransparency = primary and 0.15 or 0.8
            local button = create("TextButton", {
                Name = "Button" .. i,
                LayoutOrder = i,
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromOffset(0, 28),
                BackgroundColor3 = primary and curAccent or style.TitleColor,
                BackgroundTransparency = idleTransparency,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Font = Config.TitleFont,
                Text = tostring(def.Text or def.Title or "Button"),
                TextSize = 13,
                TextColor3 = primary and style.GlyphColor or style.TitleColor,
                ZIndex = 10,
                Parent = buttonRow,
            }, {
                corner(6),
                create("UIPadding", {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                }),
            })
            button.MouseEnter:Connect(function()
                if not hoveredButtons[button] then
                    hoveredButtons[button] = true
                    hoverIn()
                end
                button.BackgroundTransparency = hoverTransparency
            end)
            button.MouseLeave:Connect(function()
                if hoveredButtons[button] then
                    hoveredButtons[button] = nil
                    hoverOut()
                end
                button.BackgroundTransparency = idleTransparency
            end)
            button.MouseButton1Click:Connect(function()
                if closed then
                    return
                end
                if typeof(def.Callback) == "function" then
                    task.spawn(def.Callback, handle)
                end
                if def.Close ~= false then
                    handle.Dismiss()
                end
            end)
        end
    end

    buildButtons()

    local fanDepth = 0
    local fanExpanded = true
    local fanned = false
    local fanHidden = false

    local function setFanHidden(hidden)
        if fanHidden == hidden then
            return
        end
        fanHidden = hidden
        iconFrame.Visible = not hidden
        titleLabel.Visible = not hidden
        contentLabel.Visible = not hidden and layoutInfo.ch > 0
        buttonRow.Visible = not hidden and #curButtons > 0
    end

    local function fanApply(force)
        local collapsed = Config.Fan == true and not fanExpanded and fanDepth > 0
        local wasFanned = fanned
        fanned = collapsed
        local wrapHeight = H + Config.Spacing
        local bodyWidth = W
        local bodyHeight = H
        local bodyX = 0
        if collapsed then
            wrapHeight = fanDepth <= Config.FanVisible and Config.FanPeek or 0
            bodyWidth = math.floor(W * math.max(0.5, 1 - 0.06 * fanDepth))
            bodyHeight = math.min(H, 40)
            bodyX = math.floor((W - bodyWidth) / 2)
        end
        local goal = { Size = UDim2.fromOffset(bodyWidth, bodyHeight) }
        if collapsed or wasFanned then
            goal.Position = UDim2.fromOffset(bodyX, 0)
        end
        local info = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        TweenService:Create(wrapper, info, { Size = UDim2.fromOffset(W, wrapHeight) }):Play()
        if collapsed or wasFanned or force then
            TweenService:Create(body, info, goal):Play()
        end
        setFanHidden(collapsed)
    end

    local function applyLayout()
        layoutInfo = computeLayout()
        H = layoutInfo.H
        offPos = offFor(H)
        iconFrame.Position = UDim2.fromOffset(14, layoutInfo.iconY)
        titleLabel.Text = curTitle
        titleLabel.Position = UDim2.fromOffset(textX, layoutInfo.titleY)
        contentLabel.Text = curContent
        contentLabel.Visible = layoutInfo.ch > 0 and not fanHidden
        contentLabel.Size = UDim2.fromOffset(textWidth, math.max(layoutInfo.ch, 1))
        buttonRow.Visible = #curButtons > 0 and not fanHidden
        buttonRow.Position = UDim2.fromOffset(textX, layoutInfo.btnY or 0)
        fanApply(true)
    end

    if opts.Sound then
        pcall(function()
            local id = opts.Sound
            if type(id) == "number" then
                id = "rbxassetid://" .. tostring(id)
            end
            local sound = create("Sound", {
                SoundId = tostring(id),
                Volume = tonumber(opts.Volume) or 0.5,
                Parent = gui,
            })
            sound:Play()
            Debris:AddItem(sound, 6)
        end)
    end

    local function dismiss()
        if closed then
            return
        end
        closed = true
        if conn then
            conn:Disconnect()
        end
        for _, c in ipairs(inputConns) do
            c:Disconnect()
        end
        local idx = table.find(active, handle)
        if idx then
            table.remove(active, idx)
        end
        if fanCounted then
            fanCounted = false
            fanHover[pos.name] = math.max(0, (fanHover[pos.name] or 0) - 1)
        end
        refreshFan(pos.name)
        if typeof(opts.OnClose) == "function" then
            task.spawn(opts.OnClose)
        end
        TweenService:Create(
            body,
            TweenInfo.new(Config.SlideTime, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
            { Position = offPos }
        ):Play()
        task.delay(Config.SlideTime, function()
            if not wrapper.Parent then
                return
            end
            local shrink = TweenService:Create(
                wrapper,
                TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Size = UDim2.fromOffset(W, 0) }
            )
            shrink:Play()
            shrink.Completed:Wait()
            wrapper:Destroy()
        end)
        task.defer(processQueue)
    end

    handle.Dismiss = dismiss
    handle.SetFan = function(depth, expanded)
        fanDepth = depth
        fanExpanded = expanded
        fanApply(false)
    end
    handle.IsAlive = function()
        return not closed
    end
    handle.Key = key
    handle.CanMerge = function()
        return not closed and opts.Stack ~= false and typeof(opts.Callback) ~= "function" and #curButtons == 0
    end
    handle.Bump = function()
        if closed then
            return
        end
        count += 1
        badge.Text = "x" .. count
        badge.Visible = true
        badge.TextSize = 14
        TweenService
            :Create(badge, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextSize = 10 })
            :Play()
        elapsed = 0
        setProgress(0)
    end
    handle.Update = function(new)
        if closed or type(new) ~= "table" then
            return
        end

        local retype = false
        if new.Type ~= nil and Types[new.Type] then
            curKind = new.Type
            curAccent = Types[curKind]
            retype = true
        end
        if new.Color ~= nil then
            curAccent = new.Color
            retype = true
        end
        if new.Title ~= nil then
            curTitle = tostring(new.Title)
        end
        if new.Content ~= nil then
            curContent = tostring(new.Content)
        end
        if new.Buttons ~= nil then
            curButtons = normalizeButtons(new.Buttons)
        end

        if retype then
            iconFrame.BackgroundColor3 = curAccent
            for _, stroke in ipairs(strokes) do
                stroke.Color = curAccent
            end
            if not hasCustomIcon then
                for _, child in ipairs(iconFrame:GetChildren()) do
                    if child:IsA("Frame") or child.Name == "Glyph" then
                        child:Destroy()
                    end
                end
                buildGlyph(iconFrame, curKind, style.GlyphColor, true)
            end
            playIcon(iconFrame, curKind, curAccent)
        end

        if retype or new.Buttons ~= nil then
            buildButtons()
        end

        if new.Duration ~= nil then
            duration = tonumber(new.Duration) or duration
            persistent = duration <= 0 or duration == math.huge
            elapsed = 0
            setProgress(0)
        end

        applyLayout()
        handle.Key = makeKey(curKind, curTitle, curContent, curAccent)
    end

    local function isPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end

    local startPos
    local totalMove = 0
    local pull = 0

    hit.InputBegan:Connect(function(input)
        if closed then
            return
        end
        if isPress(input) then
            dragging = true
            startPos = input.Position
            totalMove = 0
            pull = 0
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 and Config.RightClickDismiss then
            dismiss()
        end
    end)

    table.insert(
        inputConns,
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or closed then
                return
            end
            if
                input.UserInputType ~= Enum.UserInputType.MouseMovement
                and input.UserInputType ~= Enum.UserInputType.Touch
            then
                return
            end
            local delta = input.Position - startPos
            totalMove = math.max(totalMove, Vector2.new(delta.X, delta.Y).Magnitude)
            if Config.SwipeToDismiss then
                pull = math.max(0, delta.X * swipeDir.X + delta.Y * swipeDir.Y)
                body.Position = UDim2.fromOffset(swipeDir.X * pull, swipeDir.Y * pull)
            end
        end)
    )

    table.insert(
        inputConns,
        UserInputService.InputEnded:Connect(function(input)
            if not dragging or not isPress(input) then
                return
            end
            dragging = false
            if closed then
                return
            end
            local limit = (swipeDir.X ~= 0 and W or H) * 0.35
            if Config.SwipeToDismiss and pull >= limit then
                dismiss()
            elseif totalMove < 6 then
                if typeof(opts.Callback) == "function" then
                    task.spawn(opts.Callback, handle)
                end
                dismiss()
            else
                TweenService:Create(
                    body,
                    TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    { Position = UDim2.fromOffset(0, 0) }
                ):Play()
            end
        end)
    )

    local hitInside = false
    hit.MouseEnter:Connect(function()
        if not hitInside then
            hitInside = true
            hoverIn()
            if not fanCounted then
                fanCounted = true
                fanHover[pos.name] = (fanHover[pos.name] or 0) + 1
            end
            refreshFan(pos.name)
        end
    end)
    hit.MouseLeave:Connect(function()
        if hitInside then
            hitInside = false
            hoverOut()
            if fanCounted then
                fanCounted = false
                fanHover[pos.name] = math.max(0, (fanHover[pos.name] or 0) - 1)
            end
            task.delay(0.12, function()
                refreshFan(pos.name)
            end)
        end
    end)

    table.insert(active, handle)
    refreshFan(pos.name)

    TweenService:Create(
        body,
        TweenInfo.new(Config.SlideTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { Position = UDim2.fromOffset(0, 0) }
    ):Play()

    conn = RunService.Heartbeat:Connect(function(dt)
        if persistent or dragging or (hovering and Config.PauseOnHover) then
            return
        end
        elapsed += dt
        local alpha = math.clamp(elapsed / duration, 0, 1)
        setProgress(alpha)
        if alpha >= 1 then
            dismiss()
        end
    end)

    return handle
end

processQueue = function()
    while #queue > 0 and #active < Config.MaxVisible do
        local entry = table.remove(queue, 1)
        if not entry.cancelled then
            entry.proxy.real = Notify:Send(entry.opts, true)
        end
    end
end

local function shortcut(kind)
    return function(self, title, content, duration)
        return self:Send({
            Type = kind,
            Title = title,
            Content = content,
            Duration = duration,
        })
    end
end

Notify.Info = shortcut("Info")
Notify.Success = shortcut("Success")
Notify.Warning = shortcut("Warning")
Notify.Error = shortcut("Error")

function Notify:SetConfig(newConfig)
    if type(newConfig) ~= "table" then
        return
    end

    if newConfig.Theme ~= nil then
        Notify:SetTheme(newConfig.Theme)
    end

    local customColors = false
    for key, value in pairs(newConfig) do
        if key ~= "Theme" and Config[key] ~= nil then
            if key == "Side" then
                local pos = resolvePosition(value)
                if pos then
                    Config.Side = pos.name
                end
            else
                Config[key] = value
                if THEME_KEY_SET[key] then
                    customColors = true
                end
            end
        end
    end

    if customColors then
        Config.Theme = "Custom"
    end

    applySide()
    refreshAllFans()
end

function Notify:SetPosition(side)
    local pos = resolvePosition(side)
    if pos then
        Config.Side = pos.name
        applySide()
    end
end

function Notify:SetTheme(name)
    local theme = Themes[name]
    if not theme then
        return
    end
    Config.Theme = name
    for _, key in ipairs(THEME_KEYS) do
        local value = theme[key]
        if value == nil then
            value = Themes.Dark[key]
        end
        Config[key] = value
    end
end

function Notify:AddTheme(name, theme)
    if type(name) ~= "string" or type(theme) ~= "table" then
        return
    end
    local copy = {}
    for _, key in ipairs(THEME_KEYS) do
        copy[key] = theme[key]
    end
    Themes[name] = copy
end

function Notify:AddType(name, color)
    if type(name) == "string" and typeof(color) == "Color3" then
        Types[name] = color
    end
end

function Notify:ClearAll()
    for _, entry in ipairs(queue) do
        entry.cancelled = true
    end
    table.clear(queue)
    for i = #active, 1, -1 do
        local item = active[i]
        if item then
            item.Dismiss()
        end
    end
end

function Notify:Destroy()
    for _, entry in ipairs(queue) do
        entry.cancelled = true
    end
    table.clear(queue)
    for _, item in ipairs(table.clone(active)) do
        item.Dismiss()
    end
    table.clear(active)
    if gui then
        gui:Destroy()
        gui = nil
    end
    if env.__DiserNotify == self then
        env.__DiserNotify = nil
    end
end

env.__DiserNotify = Notify

return Notify
end

__modules["notifications.Notifications"] = function(require)
-- Propósito: Ofrece notificaciones y un interruptor general público.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC

    -- Nota: NextNotify se incluye como módulo local y no se descarga en ejecución.
    local Notify = require("notifications.NextNotify")
    local notificationIcons = {
        Info = "info-circle",
        Success = "circle-check",
        Warning = "alert-triangle",
        Error = "circle-x",
    }
    Notify:SetIconResolver(function(kind)
        return NextUI:GetIcon(notificationIcons[kind] or "info-circle")
    end)
    local function loadNotify()
        return Notify
    end

    function NextUI:Notify(o)
        if self.NotificationsEnabled == false or self._destroyed then
            return nil
        end
        local n = loadNotify()
        if not n then
            return
        end
        if type(o) == "table" then
            local over
            if o.Title then
                over = { Title = TC(o.Title) }
            end
            if o.SubContent then
                over = over or {}
                over.Content = (o.Content and (o.Content .. "\n") or "") .. o.SubContent
            end
            if over then
                o = setmetatable(over, { __index = o })
            end
        end
        return n:Send(o)
    end

    for _, name in ipairs({ "Info", "Success", "Warning", "Error" }) do
        NextUI[name] = function(self, title, content, duration)
            if self.NotificationsEnabled == false or self._destroyed then
                return nil
            end
            local n = loadNotify()
            if n then
                return n[name](n, TC(title), content, duration)
            end
            return nil
        end
    end

    task.spawn(loadNotify)

    function NextUI:SetNotificationsEnabled(enabled)
        self.NotificationsEnabled = enabled ~= false
    end

    context.Notify = Notify
end
end

__modules["overlays.ExecutorItem"] = function(require)
-- Propósito: Añade identidad y versión del ejecutor como elemento nativo del indicador.
return function(context)
    local nextUI = context.NextUI
    local executorText = require("runtime.ExecutorText")(context)
    return function(watermark)
        function watermark:AddExecutor(options)
            options = options or {}
            local item = self:Add(nil, function()
                return executorText(options)
            end)
            local function updateLabel()
                if not self._dead then
                    item:SetName(options.Name or nextUI:Localize("executor", "Executor"))
                    item._refresh()
                end
            end
            updateLabel()
            local disconnect = nextUI:On("LocalizationChanged", updateLabel)
            local remove = item.Remove
            local removed = false
            function item:Remove()
                if removed then
                    return
                end
                removed = true
                disconnect()
                remove(self)
            end
            return item
        end
    end
end
end

__modules["overlays.KeybindList"] = function(require)
-- Propósito: Administra la lista visible de atajos.
return function(context)
    local UIS = context.UIS
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    local keyName = context.keyName
    local bindMatch = context.bindMatch
    local watermarkGui = context.watermarkGui
    local placeWatermark = context.placeWatermark

    local KEYBIND_LIST_VISIBLE_FLAG = "nextui.keybindList.visible"

    function NextUI:CreateKeybindList(o)
        if type(o) ~= "table" then
            o = {}
        end
        if self.KeybindList and not self.KeybindList._dead then
            self.KeybindList:Destroy()
        end
        self._keybinds = self._keybinds or {}
        local kl = { Visible = o.Visible ~= false }
        local margin = o.Margin or 16
        local onlyActive = o.OnlyActive == true
        local key = o.Key or Enum.KeyCode.K

        local root = New("Frame", {
            Name = "KeybindList",
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.fromOffset(250, 0),
            BackgroundColor3 = "$Window",
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            Visible = kl.Visible,
            Parent = watermarkGui(),
        }, { Corner(8), Stroke("Border", 0.1), Pad(10, 8, 10, 10), List(4) })
        if o.Position then
            placeWatermark(root, o.Position, margin)
        else
            root.Position = UDim2.new(0, margin, 0.4, 0)
        end
        kl.Gui = root

        local title = Text(
            root,
            NextUI:Localize("keybindListTitle", "Keybinds"),
            { Size = UDim2.new(1, 0, 0, 18), Font = T.FontBold, TextSize = 13, LayoutOrder = 0 }
        )
        local disconnectLocalization = NextUI:On("LocalizationChanged", function()
            title.Text = NextUI:Localize("keybindListTitle", "Keybinds")
        end)
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            Parent = root,
        })

        local rows, counter = {}, 0
        local function rowFor(e)
            local r = rows[e]
            if r then
                return r
            end
            counter = counter + 1
            local fr = New(
                "Frame",
                { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = 10 + counter, Parent = root }
            )
            local dot = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(6, 6),
                BackgroundColor3 = T.Off,
                BorderSizePixel = 0,
                Parent = fr,
            }, { Corner(3) })
            local name = Text(fr, e.name, {
                Position = UDim2.fromOffset(14, 0),
                Size = UDim2.new(1, -120, 1, 0),
                TextSize = 12,
                TextColor3 = T.Sub,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local keyL = Text(fr, "", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, 110, 1, 0),
                TextSize = 11,
                TextColor3 = T.Sub,
                TextXAlignment = Enum.TextXAlignment.Right,
            })
            r = { frame = fr, dot = dot, name = name, key = keyL }
            rows[e] = r
            return r
        end

        local function update()
            local list = NextUI._keybinds
            for i = #list, 1, -1 do
                local e = list[i]
                if not NextUI:_IsAlive(e.frame) then
                    local r = rows[e]
                    if r then
                        r.frame:Destroy()
                        rows[e] = nil
                    end
                    table.remove(list, i)
                end
            end
            local shown = 0
            for _, e in ipairs(list) do
                local r = rowFor(e)
                local k = e.key()
                local on = e.state() and true or false
                local show = k ~= nil and (not onlyActive or on)
                r.frame.Visible = show
                if show then
                    shown = shown + 1
                    local mode = tostring(e.mode())
                    local txt = "[" .. keyName(k) .. "] " .. NextUI:Localize("keyModes." .. mode, mode)
                    if r.key.Text ~= txt then
                        r.key.Text = txt
                    end
                    local dc = on and T.Accent or T.Off
                    if r.dc ~= dc then
                        r.dc = dc
                        Tween(r.dot, { BackgroundColor3 = dc }, 0.12)
                    end
                    local nc = on and T.Text or T.Sub
                    if r.nc ~= nc then
                        r.nc = nc
                        Tween(r.name, { TextColor3 = nc }, 0.12)
                    end
                end
            end
            root.Visible = kl.Visible and (shown > 0 or not onlyActive)
        end

        local dragging, dragStart, startPos
        root.InputBegan:Connect(function(i)
            if isPress(i) then
                dragging, dragStart, startPos = true, i.Position, root.Position
            end
        end)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = i.Position - dragStart
                root.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = false
            end
        end)

        function kl:SetKey(k)
            key = k
        end
        function kl:GetKey()
            return key
        end
        function kl:SetVisible(v)
            kl.Visible = v and true or false
            NextUI:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, kl.Visible)
            update()
        end
        function kl:Toggle()
            kl:SetVisible(not kl.Visible)
        end
        function kl:Destroy()
            if kl._dead then
                return
            end
            kl._dead = true
            disconnectLocalization()
            root:Destroy()
            if NextUI.KeybindList == kl then
                NextUI.KeybindList = nil
            end
        end

        connect(UIS.InputBegan, function(i, gp)
            if gp or kl._dead or NextUI._listening or UIS:GetFocusedTextBox() then
                return
            end
            if bindMatch(i, key) then
                kl:Toggle()
            end
        end)

        task.spawn(function()
            while not kl._dead do
                update()
                task.wait(0.2)
            end
        end)

        self.KeybindList = kl
        self:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, kl.Visible)
        update()
        return kl
    end

    function NextUI:SetKeybindListVisible(visible)
        visible = visible and true or false
        local list = self.KeybindList
        if not list or list._dead then
            if not visible then
                self:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, false)
                return true
            end

            list = self:CreateKeybindList({ Visible = true })
        else
            list:SetVisible(visible)
        end

        self:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, visible)
        return true
    end

    NextUI:SetFlag(KEYBIND_LIST_VISIBLE_FLAG, false)
    NextUI.Options[KEYBIND_LIST_VISIBLE_FLAG] = {
        Set = function(_, visible)
            return NextUI:SetKeybindListVisible(visible)
        end,
        Get = function()
            local list = NextUI.KeybindList
            return list ~= nil and not list._dead and list.Visible or false
        end,
    }
end
end

__modules["overlays.Watermark"] = function(require)
-- Propósito: Construye el indicador y sus elementos genéricos.
return function(context)
    local installExecutorItem = require("overlays.ExecutorItem")(context)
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
        function wm:AddTime(options)
            local format = options and options.Format or "%H:%M:%S"
            return self:Add(options and options.Name or nil, function()
                return os.date(format)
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
        local builtin = { FPS = wm.AddFPS, Ping = wm.AddPing, Executor = wm.AddExecutor, Time = wm.AddTime }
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
end

__modules["persistence.Config"] = function(require)
-- Propósito: Exporta, aplica y guarda valores de controles.
return function(context)
    local HttpService = context.HttpService
    local NextUI = context.NextUI
    local Cache = context.Cache

    local function encode(value)
        if typeof(value) == "Color3" then
            return { __t = "Color3", r = value.R, g = value.G, b = value.B }
        end
        if typeof(value) == "EnumItem" then
            return { __t = "Enum", e = tostring(value.EnumType):gsub("^Enum%.", ""), n = value.Name }
        end
        if type(value) == "table" then
            local result = {}
            for key, item in pairs(value) do
                result[key] = encode(item)
            end
            return result
        end
        return value
    end

    local function readValue(option, fallback)
        if not option or type(option.Get) ~= "function" then
            return fallback
        end
        local values = table.pack(option:Get())
        if values.n > 1 then
            return { table.unpack(values, 1, values.n) }
        end
        return values[1]
    end

    local function decode(value)
        if type(value) ~= "table" then
            return value
        end
        if value.__t == "Nil" then
            return nil
        end
        if value.__t == "Color3" then
            return Color3.new(value.r, value.g, value.b)
        end
        if value.__t == "Enum" then
            local enumName = tostring(value.e):gsub("^Enum%.", "")
            return Enum[enumName][value.n]
        end
        local result = {}
        for key, item in pairs(value) do
            result[key] = decode(item)
        end
        return result
    end

    -- Nota: Estos valores se pueden persistir sin crear archivos desde la biblioteca.
    function NextUI:RegisterValue(flag, getter, setter)
        assert(
            type(flag) == "string" and type(getter) == "function" and type(setter) == "function",
            "Invalid registered value"
        )
        self.Options[flag] = {
            Get = getter,
            Set = function(_, value)
                local result = setter(value)
                if result == false then
                    return false
                end
                self:SetFlag(flag, getter())
                return true
            end,
        }
        self:SetFlag(flag, getter())
    end

    function NextUI:ExportConfig()
        local data = {}
        local keys = {}
        for key in pairs(self.Flags) do
            keys[key] = true
        end
        for key in pairs(self.Options) do
            keys[key] = true
        end
        for key in pairs(keys) do
            if type(key) == "string" and key:sub(1, 1) ~= "_" then
                local option = self.Options[key]
                local value = readValue(option, self.Flags[key])
                data[key] = value == nil and { __t = "Nil" } or encode(value)
            end
        end
        return data
    end

    function NextUI:ApplyConfig(data)
        if type(data) ~= "table" then
            return false, { "Expected a config table" }
        end
        if self._applyingConfig then
            return false, { "A config is already being applied" }
        end
        local keys, failures = {}, {}
        for key in pairs(data) do
            if type(key) ~= "string" then
                return false, { "Config keys must be strings" }
            end
            table.insert(keys, key)
        end
        table.sort(keys)
        self._applyingConfig = true
        self._configErrors = failures
        for _, key in ipairs(keys) do
            local option = self.Options[key]
            if option and type(option.Set) == "function" then
                self._configKey = key
                local ok, result = pcall(function()
                    local value = decode(data[key])
                    local current = readValue(option, self.Flags[key])
                    if current ~= nil and value ~= nil and typeof(current) ~= typeof(value) then
                        error("Value type does not match registered option", 0)
                    end
                    return option:Set(value)
                end)
                if not ok or result == false then
                    table.insert(failures, key .. ": " .. tostring(result))
                end
            end
        end
        self._configKey, self._configErrors, self._applyingConfig = nil, nil, false
        self:_Emit("ConfigApplied", #failures == 0, failures)
        return #failures == 0, failures
    end

    function NextUI:SetCacheFolder(folder)
        local normalized = tostring(folder or ""):gsub("\\", "/"):gsub("/+$", "")
        if normalized ~= "" then
            Cache.dir = normalized
        end
        return Cache.dir
    end

    function NextUI:SaveConfig(name)
        if not writefile then
            return false
        end
        local encoded, content = pcall(function()
            return HttpService:JSONEncode(self:ExportConfig())
        end)
        if not encoded then
            return false
        end
        pcall(function()
            if makefolder and not isfolder(self.ConfigFolder) then
                makefolder(self.ConfigFolder)
            end
        end)
        local ok = pcall(writefile, self.ConfigFolder .. "/" .. name .. ".json", content)
        if ok then
            self:RefreshConfigs(name)
        end
        return ok
    end

    function NextUI:UpdateConfig(name)
        return self:SaveConfig(name)
    end

    function NextUI:RefreshConfigs(select)
        local names = self:ListConfigs()
        for _, dd in ipairs(self._configLists) do
            pcall(function()
                local keep = select or dd:Get()
                dd:Refresh(names)
                for _, n in ipairs(names) do
                    if n == keep then
                        dd:Set(n, true)
                        break
                    end
                end
            end)
        end
    end

    function NextUI:UniqueConfigName(base)
        local existing = {}
        for _, n in ipairs(self:ListConfigs()) do
            existing[n:lower()] = true
        end
        if not existing[base:lower()] then
            return base
        end
        local i = 1
        while existing[(base .. " (" .. i .. ")"):lower()] do
            i = i + 1
        end
        return base .. " (" .. i .. ")"
    end

    function NextUI:CreateConfig(name)
        name = tostring(name or ""):match("^%s*(.-)%s*$")
        name = name:gsub("[^%w _%-]", "")
        if name == "" then
            name = "Config"
        end
        name = self:UniqueConfigName(name)
        if self:SaveConfig(name) then
            return name
        end
        return nil
    end

    function NextUI:ListConfigs()
        local names = {}
        if not (listfiles and isfolder) then
            return names
        end
        pcall(function()
            if isfolder(self.ConfigFolder) then
                for _, path in ipairs(listfiles(self.ConfigFolder)) do
                    local n = tostring(path):match("([^/\\]+)%.json$")
                    if n then
                        table.insert(names, n)
                    end
                end
            end
        end)
        table.sort(names)
        return names
    end

    function NextUI:DeleteConfig(name)
        if not (delfile and isfile) then
            return false
        end
        local path = self.ConfigFolder .. "/" .. name .. ".json"
        if not isfile(path) then
            return false
        end
        local ok = pcall(delfile, path)
        if ok then
            self:RefreshConfigs()
        end
        return ok
    end

    function NextUI:LoadConfig(name)
        if not (readfile and isfile) then
            return false
        end
        local path = self.ConfigFolder .. "/" .. name .. ".json"
        if not isfile(path) then
            return false
        end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(path))
        end)
        if not ok then
            return false
        end
        return self:ApplyConfig(data)
    end
end
end

__modules["persistence.Data"] = function(require)
-- Propósito: Administra favoritos y la preferencia de confirmación de cierre.
return function(context)
    local HttpService = context.HttpService
    local NextUI = context.NextUI

    function NextUI:ConfigureStorage(options)
        options = options or {}
        self.ConfigFolder = options.ConfigFolder or self.ConfigFolder
        self.DataFolder = options.DataFolder or self.DataFolder
        self.IconsFolder = options.IconsFolder or self.IconsFolder
        if options.CacheFolder then
            self:SetCacheFolder(options.CacheFolder)
        end
        self:LoadFavorites()
    end

    NextUI.Favorites = NextUI.Favorites or {}

    function NextUI:LoadFavorites()
        self.Favorites = {}
        if not (readfile and isfile) then
            return
        end
        pcall(function()
            local path = (self.DataFolder or self.ConfigFolder) .. "/favorites.json"
            if isfile(path) then
                local data = HttpService:JSONDecode(readfile(path))
                if type(data) == "table" then
                    for _, k in ipairs(data) do
                        self.Favorites[k] = true
                    end
                end
            end
        end)
    end

    function NextUI:SaveFavorites()
        if not writefile then
            return
        end
        local dataFolder = self.DataFolder or self.ConfigFolder
        local list = {}
        for k in pairs(self.Favorites) do
            table.insert(list, k)
        end
        table.sort(list)
        pcall(function()
            if makefolder and isfolder and not isfolder(dataFolder) then
                makefolder(dataFolder)
            end
        end)
        pcall(writefile, dataFolder .. "/favorites.json", HttpService:JSONEncode(list))
    end

    function NextUI:IsFavorite(key)
        return self.Favorites[key] == true
    end

    function NextUI:ToggleFavorite(key)
        if self.Favorites[key] then
            self.Favorites[key] = nil
        else
            self.Favorites[key] = true
        end
        self:SaveFavorites()
        return self.Favorites[key] == true
    end

    function NextUI:GetQuitSkip()
        if not (readfile and isfile) then
            return false
        end
        local path = (self.DataFolder or self.ConfigFolder) .. "/quit-confirm.json"
        local ok, res = pcall(function()
            if not isfile(path) then
                return false
            end
            return tostring(readfile(path)):match("^%s*(.-)%s*$") == "true"
        end)
        return ok and res == true
    end

    function NextUI:SetQuitSkip(v)
        if not writefile then
            return false
        end
        local dataFolder = self.DataFolder or self.ConfigFolder
        pcall(function()
            if makefolder and isfolder and not isfolder(dataFolder) then
                makefolder(dataFolder)
            end
        end)
        return (pcall(writefile, dataFolder .. "/quit-confirm.json", v and "true" or "false"))
    end
end
end

__modules["rendering.Badges"] = function(require)
-- Propósito: Construye y posiciona insignias reutilizables.
return function(context)
    local TC = context.TC
    local T = context.T
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local Text = context.Text
    local textWidth = context.textWidth
    local BadgeColors = {
        BETA = Color3.fromRGB(255, 184, 76),
        HOT = Color3.fromRGB(255, 92, 92),
        FIXED = Color3.fromRGB(96, 214, 140),
        SUCCESS = Color3.fromRGB(96, 214, 140),
    }

    local function Badge(parent, spec, solid)
        if not spec or spec == "" then
            return nil
        end
        local message = type(spec) == "table" and spec.__nextUIText and spec or nil
        local text, col = message and context.NextUI:ResolveText(message) or spec, nil
        if type(spec) == "table" and not message then
            text, col = spec.Text or spec.Title or "", spec.Color or BadgeColors[tostring(spec.Tone):upper()]
        end
        text = message and tostring(text) or TC(string.lower(tostring(text)))
        if text == "" then
            return nil
        end
        col = col or BadgeColors[text:upper()]
        local w = math.ceil(textWidth(text, fs(9), T.FontBold)) + 12
        w = w + w % 2
        local frame = New("Frame", {
            AnchorPoint = Vector2.new(0, 8 / 15),
            Size = UDim2.fromOffset(w, 15),
            BackgroundColor3 = solid and Color3.new(0, 0, 0) or (col or "$Accent"),
            BackgroundTransparency = solid and 0.35 or 0.86,
            Parent = parent,
        }, {
            Corner(4),
            New(
                "UIStroke",
                { Color = col or "$Accent", Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
            ),
        })
        local caption = Text(frame, text, {
            Position = UDim2.fromOffset(0, -1),
            Size = UDim2.fromScale(1, 1),
            Font = T.FontBold,
            TextSize = 9,
            TextColor3 = col or "$Accent",
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
        })
        if message then
            context.NextUI:BindLocalization(frame, function()
                caption.Text = context.NextUI:ResolveText(message)
                local width = math.ceil(textWidth(caption.Text, fs(9), T.FontBold)) + 12
                frame.Size = UDim2.fromOffset(width + width % 2, 15)
            end)
        end
        return frame, w
    end

    local function attachBadge(label, badge, x0, cy)
        if not badge then
            return
        end
        local function place()
            local tw = textWidth(label.Text, label.TextSize, label.Font)
            badge.Position = UDim2.fromOffset(x0 + math.min(tw, label.AbsoluteSize.X) + 6, cy)
        end
        local connections = {
            label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place),
            label:GetPropertyChangedSignal("Text"):Connect(place),
            badge:GetPropertyChangedSignal("Size"):Connect(place),
        }
        badge.Destroying:Connect(function()
            for _, connection in ipairs(connections) do
                connection:Disconnect()
            end
        end)
        place()
    end

    context.Badge = Badge
    context.badgeSignature = function(spec)
        if type(spec) == "table" and not spec.__nextUIText then
            return tostring(spec.Text or spec.Title or "") .. "|" .. tostring(spec.Color) .. "|" .. tostring(spec.Tone)
        end
        return spec and context.NextUI:ResolveText(spec) or ""
    end
    context.attachBadge = attachBadge
end
end

__modules["rendering.Feedback"] = function(require)
-- Propósito: Muestra la respuesta visual de un error de control.
return function(context)
    local Tween = context.Tween
    local ERROR_RED = Color3.fromRGB(255, 92, 92)
    local function flashError(frame, rest)
        if not frame or not frame.Parent then
            return
        end
        frame.BackgroundColor3 = ERROR_RED
        Tween(frame, { BackgroundColor3 = rest() }, 0.5)
    end

    context.flashError = flashError
end
end

__modules["rendering.InfoCard"] = function(require)
-- Propósito: Comparte la superficie y la insignia visual de las tarjetas de información.
local InfoCard = {}

function InfoCard.create(context, parent, name)
    return context.New("Frame", {
        Name = name,
        BackgroundColor3 = "$Element",
        BorderSizePixel = 0,
        Parent = parent,
    }, { context.Corner(6), context.Stroke("Border", 0.3) })
end

function InfoCard.icon(context, parent, name)
    local box = context.New("Frame", {
        Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = "$Hover",
        BorderSizePixel = 0,
        Parent = parent,
    }, { context.Corner(6) })
    context.Icon(box, name or "info-circle", 16, "Accent", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    return box
end

function InfoCard.caption(context, parent, text, name)
    return context.Text(parent, text, {
        Name = name or "CardCaption",
        TextSize = 11,
        TextColor3 = "$Sub",
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        RichText = false,
    })
end

function InfoCard.measure(context, label, width)
    local ok, bounds = pcall(function()
        return context.TextService:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(width, 100000))
    end)
    if ok then
        return math.max(label.TextSize, math.ceil(bounds.Y))
    end
    return math.max(1, math.ceil(context.textWidth(label.Text, label.TextSize, label.Font) / width)) * label.TextSize
end

function InfoCard.placeText(caption, value, width, height, captionHeight, valueHeight, textX)
    textX = textX or 52
    local y = (height - captionHeight - 4 - valueHeight) / 2
    caption.Position, caption.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, captionHeight)
    value.Position = UDim2.fromOffset(textX, y + captionHeight + 4)
    value.Size = UDim2.fromOffset(width, valueHeight)
end

return InfoCard
end

__modules["rendering.InfoGridLayout"] = function(require)
-- Propósito: Calcula la distribución responsive de una imagen y sus tarjetas de datos.
local InfoGridLayout = {}

function InfoGridLayout.compute(width, count, fieldHeight, showImage, maximumColumns, compact)
    width = math.max(1, width)
    showImage = showImage ~= false
    local gap, imageSize = 8, compact and 64 or 124
    local side = showImage and (compact or width >= 440)
    local gridX = side and imageSize + gap or 0
    local gridWidth = math.max(1, width - gridX)
    local columns = gridWidth >= 308 and (maximumColumns or 2) or 1
    if not showImage then
        columns = math.min(count, columns)
    end
    local height = math.max(compact and 64 or 58, fieldHeight or 58)
    local gridHeight = math.ceil(count / columns) * (height + gap) - gap
    local gridY = (not showImage or side) and 0 or imageSize + gap
    return {
        gap = gap,
        columns = columns,
        gridX = gridX,
        gridY = gridY,
        fieldWidth = (gridWidth - gap * (columns - 1)) / columns,
        fieldHeight = height,
        photoWidth = showImage and (side and imageSize or width) or 0,
        photoHeight = showImage and (side and math.max(imageSize, gridHeight) or imageSize) or 0,
        imageSize = showImage and math.min(compact and imageSize - 16 or imageSize, width) or 0,
        height = side and math.max(imageSize, gridHeight) or gridY + gridHeight,
    }
end

return InfoGridLayout
end

__modules["rendering.Instances"] = function(require)
-- Propósito: Construye instancias y primitivas visuales enlazadas al tema.
return function(context)
    local TS = context.TS
    local NextUI = context.NextUI
    local T = context.T
    local GLASS_KEYS = context.GLASS_KEYS
    local glassAlpha = context.glassAlpha
    local resolveIcon = context.resolveIcon
    local function fs(n)
        return math.floor(n * (NextUI.TextScale or 1) + 0.5)
    end

    local function New(class, props, kids)
        local o = Instance.new(class)
        local raw = props and props.RawSize
        for k, v in pairs(props or {}) do
            if k == "RawSize" or k == "GlassKey" then
            elseif type(v) == "table" and v.__nextUIText then
                context.bindText(o, k, v)
            elseif k == "TextSize" and type(v) == "number" and not raw then
                o[k] = fs(v)
            elseif type(v) == "string" and v:sub(1, 1) == "$" and k:find("Color") then
                local key = v:sub(2)
                o[k] = T[key]
                table.insert(NextUI._binds, { o, k, key })
            else
                o[k] = v
            end
        end
        for _, c in ipairs(kids or {}) do
            c.Parent = o
        end
        local bg = props and props.BackgroundColor3
        if type(bg) == "string" and bg:sub(1, 1) == "$" and o:IsA("GuiObject") and o.BackgroundTransparency < 1 then
            local key = props.GlassKey or bg:sub(2)
            if GLASS_KEYS[key] or key == "Popup" or key == "Hide" then
                local base = o.BackgroundTransparency
                table.insert(NextUI._glass, { o, base, key })
                if T.Glass then
                    o.BackgroundTransparency = glassAlpha(key, base)
                end
            end
        end
        return o
    end

    local function Corner(r)
        return New("UICorner", { CornerRadius = UDim.new(0, r <= 2 and r or math.floor(r * 1.5 + 0.5)) })
    end
    local function Stroke(key, t)
        return New(
            "UIStroke",
            { Color = "$" .. (key or "Border"), Transparency = t or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
        )
    end

    local function GlassLayer(parent, key, patches)
        local group = New("CanvasGroup", {
            Name = "GlassLayer",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 0,
            Visible = T.Glass ~= nil,
            GroupTransparency = T.Glass and T.Glass[key] or 1,
            Parent = parent,
        })
        New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = "$" .. key,
            GlassKey = "Solid",
            BorderSizePixel = 0,
            Parent = group,
        }, { Corner(8) })
        for _, p in ipairs(patches) do
            p.BackgroundColor3, p.GlassKey, p.BorderSizePixel, p.Parent = "$" .. key, "Solid", 0, group
            New("Frame", p)
        end
        table.insert(NextUI._glassLayers, { group, key })
        return group
    end

    local function List(pad)
        return New("UIListLayout", { Padding = UDim.new(0, pad or 0), SortOrder = Enum.SortOrder.LayoutOrder })
    end
    local function Pad(l, t, r, b)
        return New("UIPadding", {
            PaddingLeft = UDim.new(0, l),
            PaddingTop = UDim.new(0, t),
            PaddingRight = UDim.new(0, r),
            PaddingBottom = UDim.new(0, b),
        })
    end

    local function Tween(o, props, t)
        local tw = TS:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
        tw:Play()
        return tw
    end

    local function Text(parent, text, props)
        local p = {
            BackgroundTransparency = 1,
            Text = text,
            Font = T.Font,
            TextSize = 13,
            TextColor3 = "$Text",
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = parent,
        }
        for k, v in pairs(props or {}) do
            p[k] = v
        end
        return New("TextLabel", p)
    end

    local function Icon(parent, name, size, colorKey, props)
        local img = resolveIcon(name)
        local p = {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(size, size),
            Image = img or "",
            ImageColor3 = "$" .. (colorKey or "Text"),
            Visible = img ~= nil,
            Parent = parent,
        }
        for k, v in pairs(props or {}) do
            p[k] = v
        end
        return New("ImageLabel", p)
    end

    context.fs = fs
    context.New = New
    context.Corner = Corner
    context.Stroke = Stroke
    context.GlassLayer = GlassLayer
    context.List = List
    context.Pad = Pad
    context.Tween = Tween
    context.Text = Text
    context.Icon = Icon
end
end

__modules["rendering.ScrollGeometry"] = function(require)
-- Propósito: Comparte las medidas de contenido y desplazamiento de páginas y galerías.
local Geometry = { left = 20, right = 20, top = 18, bottom = 20, pageGap = 14, gap = 8, thumbWidth = 4, thumbInset = 3 }
function Geometry.cell(width, index, columns, left, right)
    left, right = left or 0, right or 0
    local available = math.floor(width - left - right)
    local base = math.floor((available - (columns - 1) * Geometry.gap) / columns)
    local column = (index - 1) % columns
    local size = column == columns - 1 and available - (columns - 1) * (base + Geometry.gap) or base
    return left + column * (base + Geometry.gap), math.max(1, size)
end
return Geometry
end

__modules["rendering.SelectionCard"] = function(require)
-- Propósito: Presenta una miniatura, etiqueta y borde de selección reutilizando superficies y carga nativas.
local InfoCard = require("rendering.InfoCard")
local createImageFallback = require("assets.ImageFallback")
local Card = {}
function Card.create(
    context,
    parent,
    placeholderIcon,
    caption,
    trailingInset,
    compact,
    tiles,
    imageAspectRatio,
    detailsPosition
)
    compact = compact and not tiles
    trailingInset = trailingInset or (caption and 32 or 10)
    local imageSize = compact and 32 or 48
    local textX = imageSize + 20
    local root = InfoCard.create(context, parent, "SelectionCard")
    root.Size = UDim2.fromScale(1, 1)
    local border = root:FindFirstChildOfClass("UIStroke")
    local photo = context.New("Frame", {
        Position = UDim2.new(0, 10, 0.5, -imageSize / 2),
        Size = UDim2.fromOffset(imageSize, imageSize),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = root,
    })
    local image = context.New("ImageLabel", {
        Name = "SelectionImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = "",
        BorderSizePixel = 0,
        ScaleType = imageAspectRatio and Enum.ScaleType.Crop or Enum.ScaleType.Fit,
        Parent = photo,
    })
    local fallback = context.Icon(photo, placeholderIcon or "photo", compact and 16 or 24, "Sub", {
        Name = "SelectionPlaceholder",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    if tiles then
        photo.AnchorPoint = Vector2.new(0.5, 0)
        photo.Position = UDim2.new(0.5, 0, 0, 10)
    end
    local loader = createImageFallback(context)(image, fallback)
    local label = context.Text(root, "", {
        Name = "SelectionLabel",
        Position = UDim2.fromOffset(textX, 0),
        Size = UDim2.new(1, -textX - trailingInset, 1, 0),
        TextSize = 13,
        TextWrapped = not compact,
        TextTruncate = (compact or tiles) and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
        RichText = false,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    if caption then
        caption.Parent = root
        if compact then
            caption.TextWrapped = false
            caption.TextTruncate = Enum.TextTruncate.AtEnd
        end
        caption.TextSize = math.floor(11 * (context.NextUI.TextScale or 1) + 0.5)
        caption.TextColor3 = context.T.Sub
        if tiles then
            caption.TextTruncate = Enum.TextTruncate.AtEnd
        end
    end
    local self, details = { Gui = root, Label = label, Border = border }, nil
    local badge, badgeSignature, badgeResize
    local function tileImage(width)
        local pictureWidth = imageAspectRatio and math.max(1, width - 20) or imageSize
        return pictureWidth,
            imageAspectRatio and math.max(1, math.floor(pictureWidth / imageAspectRatio + 0.5)) or imageSize
    end
    local function tileText(width)
        local valueHeight = math.min(label.TextSize * 2, InfoCard.measure(context, label, width))
        local captionHeight = caption
                and caption.Text ~= ""
                and math.min(caption.TextSize * 2, InfoCard.measure(context, caption, width))
            or 0
        return valueHeight, captionHeight
    end
    function self:MinimumHeight(width)
        if not tiles then
            return 0
        end
        local valueHeight, captionHeight = tileText(math.max(1, width - 20))
        local _, pictureHeight = tileImage(width)
        return math.max(136, pictureHeight + 30 + valueHeight + (captionHeight > 0 and captionHeight + 4 or 0))
    end
    function self:Layout()
        local badgeInset = badge and badge.Size.X.Offset + 8 or 0
        local width = math.max(
            1,
            root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - textX - trailingInset - badgeInset
        )
        local height = root.AbsoluteSize.Y / math.max(context.uiScaleOf(root), 0.01)
        if tiles then
            width = math.max(1, root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01) - 20)
            local pictureWidth, pictureHeight = tileImage(width + 20)
            photo.Size = UDim2.fromOffset(pictureWidth, pictureHeight)
            local valueHeight, captionHeight = tileText(width)
            local textHeight = valueHeight + (captionHeight > 0 and captionHeight + 4 or 0)
            local top = pictureHeight + 20 + math.max(0, (height - pictureHeight - 30 - textHeight) / 2)
            label.Position = UDim2.fromOffset(10, top)
            label.Size = UDim2.fromOffset(width, valueHeight)
            if caption then
                caption.Visible = captionHeight > 0
                caption.Position = UDim2.fromOffset(10, top + valueHeight + 4)
                caption.Size = UDim2.fromOffset(width, captionHeight)
            end
            return
        end
        local valueHeight = compact and label.TextSize or InfoCard.measure(context, label, width)
        if details and details.Text ~= "" then
            local captionHeight = caption and InfoCard.measure(context, caption, width) or 0
            local detailsHeight = InfoCard.measure(context, details, width)
            local y = (height - valueHeight - detailsHeight - 4 - (caption and captionHeight + 4 or 0)) / 2
            if caption then
                caption.Position, caption.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, captionHeight)
                y += captionHeight + 4
            end
            label.Position, label.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, valueHeight)
            details.Position, details.Size =
                UDim2.fromOffset(textX, y + valueHeight + 4), UDim2.fromOffset(width, detailsHeight)
        elseif caption and detailsPosition == "Below" then
            local captionHeight = compact and caption.TextSize or InfoCard.measure(context, caption, width)
            local y = (height - valueHeight - captionHeight - 4) / 2
            label.Position, label.Size = UDim2.fromOffset(textX, y), UDim2.fromOffset(width, valueHeight)
            caption.Position, caption.Size =
                UDim2.fromOffset(textX, y + valueHeight + 4), UDim2.fromOffset(width, captionHeight)
        elseif caption then
            InfoCard.placeText(
                caption,
                label,
                width,
                height,
                compact and caption.TextSize or InfoCard.measure(context, caption, width),
                valueHeight,
                textX
            )
        else
            label.Position = UDim2.fromOffset(textX, (height - valueHeight) / 2)
            label.Size = UDim2.fromOffset(width, valueHeight)
        end
    end
    local resize = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        self:Layout()
    end)
    self:Layout()
    function self:SetImage(source)
        return loader:Set(source)
    end
    function self:SetBadge(spec)
        local signature = context.badgeSignature(spec)
        if signature == badgeSignature then
            return
        end
        badgeSignature = signature
        if badgeResize then
            badgeResize:Disconnect()
            badgeResize = nil
        end
        if badge then
            badge:Destroy()
            badge = nil
        end
        if signature ~= "" then
            badge = context.Badge(root, spec)
            if badge then
                badge.Name, badge.AnchorPoint = "SelectionBadge", Vector2.new(1, 0)
                badge.Position, badge.ZIndex = UDim2.new(1, -trailingInset, 0, 10), 10
                for _, child in ipairs(badge:GetChildren()) do
                    if child:IsA("GuiObject") then
                        child.ZIndex = 11
                    end
                end
                badgeResize = badge:GetPropertyChangedSignal("Size"):Connect(function()
                    self:Layout()
                end)
            end
        end
        self:Layout()
    end
    function self:SetDetails(text)
        text = context.NextUI:ResolveText(text or "")
        if not details and text ~= "" then
            details = InfoCard.caption(context, root, "", "SelectionDetails")
        end
        if details then
            details.Text, details.Visible = text, text ~= ""
        end
        self:Layout()
    end
    local lastSelected, lastAccent, lastBorder
    function self:SetSelected(selected)
        selected = selected == true
        local desired = selected and context.T.Accent or context.T.Border
        if
            selected == lastSelected
            and lastAccent == context.T.Accent
            and lastBorder == context.T.Border
            and border.Color == desired
        then
            return
        end
        lastSelected, lastAccent, lastBorder = selected, context.T.Accent, context.T.Border
        context.Tween(
            border,
            { Color = selected and context.T.Accent or context.T.Border, Transparency = selected and 0 or 0.3 }
        )
    end
    local dimming
    function self:SetDimmed(dimmed)
        if not dimming and dimmed then
            dimming = context.New("Frame", {
                Name = "Dimmed",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Card",
                BackgroundTransparency = 0.45,
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 9,
                Parent = root,
            }, { context.Corner(6) })
        end
        if dimming then
            dimming.Visible = dimmed == true
        end
    end
    root.Destroying:Connect(function()
        resize:Disconnect()
        if badgeResize then
            badgeResize:Disconnect()
        end
        loader:Destroy()
    end)
    return self
end
return Card
end

__modules["rendering.ToggleCard"] = function(require)
-- Propósito: Distribuye título, icono e interruptor con el formato de las tarjetas de información.
local InfoCard = require("rendering.InfoCard")

return function(context, frame, label, switch, icon, badge, options)
    local iconBox = InfoCard.icon(context, frame, icon)
    local caption
    if options.CaptionKey or options.Caption then
        caption = InfoCard.caption(context, frame, context.optionText(options, "Caption"))
    end
    if badge then
        badge.Name = "CardBadge"
        badge.AnchorPoint = Vector2.new(0, 0)
    end
    label.TextWrapped = true
    label.TextYAlignment = caption and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
    local alive, busy = true, false
    local function layout()
        if not alive or busy then
            return
        end
        busy = true
        local width = math.max(
            1,
            frame.AbsoluteSize.X / math.max(context.uiScaleOf(frame), 0.01)
                - 52
                - switch.Size.X.Offset
                + switch.Position.X.Offset
                - 10
        )
        local titleHeight = InfoCard.measure(context, label, width)
        local captionHeight = caption and InfoCard.measure(context, caption, width) or 0
        local contentHeight = titleHeight + (caption and captionHeight + 4 or badge and 19 or 0)
        local height = math.max(58, contentHeight + 20)
        frame.Size = UDim2.new(1, 0, 0, height)
        local columnHeight = frame.Parent.AbsoluteSize.Y / math.max(context.uiScaleOf(frame), 0.01)
        frame.Position = UDim2.fromOffset(0, math.max(0, (columnHeight - height) / 2))
        iconBox.Position = UDim2.fromOffset(10, (height - 32) / 2)
        if caption then
            InfoCard.placeText(caption, label, width, height, captionHeight, titleHeight)
        else
            local top = (height - contentHeight) / 2
            label.Position, label.Size = UDim2.fromOffset(52, top), UDim2.fromOffset(width, titleHeight)
            if badge then
                badge.Position = UDim2.fromOffset(52, top + titleHeight + 4)
            end
        end
        switch.AnchorPoint = Vector2.new(1, 0.5)
        switch.Position = UDim2.new(switch.Position.X.Scale, switch.Position.X.Offset, 0.5, 0)
        busy = false
    end
    local resize = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    local text = label:GetPropertyChangedSignal("Text"):Connect(layout)
    local captionText = caption and caption:GetPropertyChangedSignal("Text"):Connect(layout)
    local column = frame.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    frame.Destroying:Connect(function()
        alive = false
        resize:Disconnect()
        text:Disconnect()
        if captionText then
            captionText:Disconnect()
        end
        column:Disconnect()
    end)
    layout()
end
end

__modules["rendering.Tooltips"] = function(require)
-- Propósito: Construye y actualiza ayudas de texto.
return function(context)
    local UIS = context.UIS
    local RunService = context.RunService
    local NextUI = context.NextUI
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Pad = context.Pad
    local Text = context.Text
    local connect = context.connect
    local hoverable = context.hoverable
    local function cutText(s, max)
        s = tostring(s or "")
        max = max or NextUI.TipLength or 16
        local len = utf8.len(s)
        if not len or len <= max then
            return s, false
        end
        return s:sub(1, utf8.offset(s, max + 1) - 1) .. "...", true
    end

    local function attachTip(label, full, noCut, max)
        local text = NextUI:ResolveText(full)
        label.Text = text
        if label.TextTruncate == Enum.TextTruncate.None then
            label.TextTruncate = Enum.TextTruncate.AtEnd
        end

        local entry = { label = label, text = text, cut = false }
        table.insert(NextUI._tips, entry)
        if type(full) == "table" and full.__nextUIText then
            NextUI:BindLocalization(label, function()
                entry.text = NextUI:ResolveText(full)
                label.Text = entry.text
            end)
        end
        return entry
    end

    local function setupTooltip(gui)
        local tip = New("Frame", {
            Name = "Tooltip",
            Visible = false,
            ZIndex = 1000,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = "$Element",
            GlassKey = "Popup",
            BorderSizePixel = 0,
            Parent = gui,
        }, { Corner(5), Stroke("Border", 0.1), Pad(8, 4, 8, 4) })
        local txt = Text(tip, "", {
            ZIndex = 1001,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            TextSize = 12,
            TextWrapped = false,
        })

        local function place(pos)
            local vp = gui.AbsoluteSize
            local s = tip.AbsoluteSize
            local x = math.floor(math.min(pos.X + 14, vp.X - s.X - 4) + 0.5)
            local y = math.floor(pos.Y + 18 + 0.5)
            if y + s.Y > vp.Y - 4 then
                y = math.floor(pos.Y - s.Y - 8 + 0.5)
            end
            tip.Position = UDim2.fromOffset(math.max(x, 4), math.max(y, 4))
        end

        local lastPos = Vector2.zero
        local function update(pos)
            lastPos = pos
            local found
            for i = #NextUI._tips, 1, -1 do
                local t = NextUI._tips[i]
                if not t.label.Parent then
                    table.remove(NextUI._tips, i)
                elseif
                    not found
                    and t.text ~= ""
                    and (not t.needVisible or t.label.Visible)
                    and hoverable(t.label, pos)
                    and (t.cut or not t.label.TextFits)
                then
                    found = t
                end
            end
            if found then
                if txt.Text ~= found.text then
                    txt.Text = found.text
                end
                tip.Visible = true
                place(pos)
            else
                tip.Visible = false
            end
        end

        connect(UIS.InputChanged, function(i)
            if i.UserInputType == Enum.UserInputType.MouseMovement then
                lastPos = Vector2.new(i.Position.X, i.Position.Y)
                local now = os.clock()
                if now - (NextUI._tipMove or 0) >= 0.03 then
                    NextUI._tipMove = now
                    update(lastPos)
                end
            end
        end)

        connect(RunService.RenderStepped, function()
            if tip.Visible then
                local now = os.clock()
                if now - (NextUI._tipLast or 0) >= 0.08 then
                    NextUI._tipLast = now
                    update(lastPos)
                end
            end
        end)
    end

    context.cutText = cutText
    context.attachTip = attachTip
    context.setupTooltip = setupTooltip
end
end

__modules["runtime.ExecutorInfo"] = function(require)
-- Propósito: Detecta y normaliza la identidad del ejecutor sin depender de una aplicación.
return function(context)
    local nextUI = context.NextUI
    local cached
    local function normalize(value, maxLength)
        if type(value) == "number" then
            value = tostring(value)
        end
        if type(value) ~= "string" then
            return nil
        end
        value = value:gsub("[%c<>]", ""):match("^%s*(.-)%s*$")
        local length = utf8.len(value)
        if value == "" or not length then
            return nil
        end
        if length > maxLength then
            value = value:sub(1, utf8.offset(value, maxLength + 1) - 1)
        end
        return value
    end
    local function resolve(name)
        return context.genv[name] or _G[name]
    end
    local function detect()
        for _, apiName in ipairs({ "identifyexecutor", "getexecutorname" }) do
            local identifier = resolve(apiName)
            if type(identifier) == "function" then
                local ok, name, version = pcall(identifier)
                if ok then
                    if type(name) == "table" then
                        version = name.Version or name.version or version
                        name = name.Name or name.name
                    end
                    name, version = normalize(name, 32), normalize(version, 20)
                    if name then
                        local getVersion = resolve("getexecutorversion")
                        if not version and type(getVersion) == "function" then
                            local versionOk, value = pcall(getVersion)
                            if versionOk then
                                version = normalize(value, 20)
                            end
                        end
                        return { name = name, version = version }
                    end
                end
            end
        end
        return {}
    end
    function nextUI:GetExecutorInfo(refresh)
        if not cached or refresh == true then
            cached = detect()
        end
        return table.clone(cached)
    end
end
end

__modules["runtime.ExecutorText"] = function(require)
-- Propósito: Formatea la identidad nativa del ejecutor para sus distintas superficies.
return function(context)
    local nextUI = context.NextUI
    return function(options)
        local info = nextUI:GetExecutorInfo()
        if not info.name then
            return options and options.UnknownText or nextUI:Localize("executorUnknown", "Not detected")
        end
        return info.name .. (info.version and (" · " .. info.version) or "")
    end
end
end

__modules["state.Flags"] = function(require)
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
end

__modules["state.Visibility"] = function(require)
-- Propósito: Combina visibilidad manual y condición de una flag sin modificar sus valores.
return function(context)
    local nextUI = context.NextUI
    local connect = context.connect
    local bindings = setmetatable({}, { __mode = "k" })
    function context.isControlVisible(frame)
        while frame do
            if bindings[frame] and not bindings[frame]() then
                return false
            end
            frame = frame.Parent
        end
        return true
    end
    context.bindVisibility = function(frame, rule, searchEntry, onChange)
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
            local changed = frame.Visible ~= visible
            frame.Visible = visible
            if searchEntry then
                searchEntry.visible = visible
            end
            if changed then
                if onChange then
                    onChange()
                end
                nextUI:_Emit("VisibilityChanged", frame)
            end
        end
        bindings[frame] = function()
            return manualVisible and (flag == nil or nextUI.Flags[flag] == expected)
        end
        connect(frame.Destroying, function()
            bindings[frame] = nil
        end)
        if flag then
            local disconnect = nextUI:On("FlagChanged", function(changed)
                if changed == flag then
                    update()
                end
            end)
            connect(frame.Destroying, disconnect)
        end
        update()
        return function(visible)
            manualVisible = visible and true or false
            update()
        end
    end
end
end

__modules["text.Metrics"] = function(require)
-- Propósito: Mide texto para calcular el tamaño de componentes.
return function(context)
    local TextService = context.TextService
    local function textWidth(s, size, font)
        local ok, v = pcall(function()
            return TextService:GetTextSize(tostring(s), size, font, Vector2.new(1000, 100)).X
        end)
        return ok and v or (#tostring(s) * size * 0.56)
    end

    context.textWidth = textWidth
end
end

__modules["text.TitleFormatter"] = function(require)
-- Propósito: Aplica la política de capitalización de los títulos.
return function(context)
    local NextUI = context.NextUI
    local TitleSmall = {
        a = true,
        an = true,
        the = true,
        ["and"] = true,
        but = true,
        ["or"] = true,
        nor = true,
        ["for"] = true,
        so = true,
        yet = true,
        as = true,
        at = true,
        by = true,
        ["in"] = true,
        of = true,
        off = true,
        on = true,
        per = true,
        to = true,
        up = true,
        via = true,
        vs = true,
        ["if"] = true,
    }
    local function TC(s)
        if type(s) == "table" and s.__nextUIText then
            return s
        end
        s = tostring(s == nil and "" or s)
        if NextUI.TitleCase == false then
            return s
        end
        local total = 0
        for _ in s:gmatch("%S+") do
            total = total + 1
        end
        local n, force = 0, true
        return (
            s:gsub("%S+", function(w)
                n = n + 1
                local must = force or n == total
                force = w:find("[:?!]$") ~= nil
                if w:find("://", 1, true) or w:find("@", 1, true) or w:find("%a%.%a") then
                    return w
                end
                local idx = 0
                local slash = w:find("/", 1, true) ~= nil
                return (
                    w:gsub("[^%-/]+", function(part)
                        idx = idx + 1
                        if part:find("%u") then
                            return part
                        end
                        local pre, c, rest = part:match("^(%p*)(%l)(.*)$")
                        if not pre then
                            return part
                        end
                        local core = part:lower():gsub("[^%a]", "")
                        if TitleSmall[core] and not (slash or (must and idx == 1)) then
                            return part
                        end
                        return pre .. c:upper() .. rest
                    end)
                )
            end)
        )
    end

    context.TC = TC
end
end

__modules["windows.Background"] = function(require)
-- Propósito: Presenta un fondo opcional adaptado al tema sin modificar su paleta.
return function(context)
    local New = context.New
    return function(scope)
        local options = scope.o.Background
        if type(options) ~= "table" or not options.Image then
            return
        end
        local image = New("ImageLabel", {
            Name = "BackgroundImage",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = context.imageSrc(options.Image),
            ImageColor3 = options.Tint or "$Accent",
            ImageTransparency = 1 - math.clamp(tonumber(options.Opacity) or 0.18, 0, 1),
            ScaleType = Enum.ScaleType.Crop,
            Active = false,
            ZIndex = 0,
            Parent = scope.content,
        })
        task.spawn(function()
            local loaded = context.loadIcon(image, options.Image)
            if not loaded and image.Parent then
                image.Visible = false
            end
        end)
        -- Nota: El color ya está enlazado mediante New; no se cambia ningún token del tema.
        scope.win.BackgroundImage = image
    end
end
end

__modules["windows.Dialog"] = function(require)
-- Propósito: Compone el diálogo modal de una ventana.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local Pad = context.Pad
    local List = context.List
    local Tween = context.Tween
    local Text = context.Text
    local Checkbox = context.Checkbox
    local safe = context.safe
    return function(win, main)
        function win:Dialog(d)
            d = context.localizeOptions(d)
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 50,
                Parent = main,
            })
            Tween(ov, { BackgroundTransparency = 0.4 }, 0.15)
            local card = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(340, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                Parent = ov,
            }, { Corner(6), Stroke("Border", 0), Pad(18, 16, 18, 16), List(10) })
            Text(
                card,
                TC(context.optionText(d, "Title", context.NextUI:Message("ui.dialog", "Dialog"))),
                { Size = UDim2.new(1, 0, 0, 22), Font = T.FontBold, TextSize = 16 }
            )
            Text(card, context.optionText(d, "Content", ""), {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextColor3 = "$Sub",
                TextYAlignment = Enum.TextYAlignment.Top,
            })
            local checked = false
            if d.Check then
                checked = d.Check.Value and true or false
                local crow = New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = card })
                local paintCheck = Checkbox({
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(18, 18),
                    BackgroundColor3 = "$Card",
                    Parent = crow,
                })
                Text(
                    crow,
                    TC(
                        context.optionText(
                            d.Check,
                            "Title",
                            context.NextUI:Message("ui.dontAskAgain", "Don't ask again")
                        )
                    ),
                    {
                        Position = UDim2.fromOffset(28, 0),
                        Size = UDim2.new(1, -28, 1, 0),
                        TextColor3 = "$Sub",
                    }
                )
                paintCheck(checked)
                New(
                    "TextButton",
                    { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = crow }
                ).MouseButton1Click:Connect(function()
                    checked = not checked
                    paintCheck(checked)
                end)
            end
            local btns = New("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Parent = card }, {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    Padding = UDim.new(0, 8),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })
            local function close()
                Tween(ov, { BackgroundTransparency = 1 }, 0.12)
                task.delay(0.12, function()
                    ov:Destroy()
                end)
            end
            for _, b in ipairs(d.Buttons or { { Title = context.NextUI:Message("ui.ok", "OK"), Primary = true } }) do
                local btn = New("TextButton", {
                    Size = UDim2.fromOffset(92, 32),
                    BackgroundColor3 = b.Primary and "$Accent" or "$Element",
                    AutoButtonColor = false,
                    Text = TC(context.optionText(b, "Title", context.NextUI:Message("ui.ok", "OK"))),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = b.Primary and "$OnAccent" or "$Text",
                    Parent = btns,
                }, { Corner(5), Stroke("Border", b.Primary and 1 or 0.3) })
                btn.MouseButton1Click:Connect(function()
                    close()
                    safe(b.Callback, checked)
                end)
            end
        end
    end
end
end

__modules["windows.ExtraWindow"] = function(require)
-- Propósito: Construye ventanas auxiliares y sus valores dinámicos.
return function(context)
    local UIS = context.UIS
    local Players = context.Players
    local CoreGui = context.CoreGui
    local RunService = context.RunService
    local C = context.C
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local resolveIcon = context.resolveIcon
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local GlassLayer = context.GlassLayer
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local isPress = context.isPress
    local isMove = context.isMove
    local safe = context.safe
    local uiScaleOf = context.uiScaleOf
    local Scroller = context.Scroller
    local Elements = context.Elements

    local function panelParent()
        return (gethui and gethui())
            or (pcall(function()
                return CoreGui.Name
            end) and CoreGui)
            or Players.LocalPlayer:WaitForChild("PlayerGui")
    end

    local function panelGui()
        local g = NextUI.PanelGui
        if g and g.Parent then
            return g
        end
        g = New("ScreenGui", {
            Name = "NextUIWindows",
            ResetOnSpawn = false,
            DisplayOrder = 2147483646,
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
        NextUI.PanelGui = g
        return g
    end

    local function panelText(c)
        if type(c) == "table" then
            local parts = {}
            for i, v in ipairs(c) do
                parts[i] = tostring(v)
            end
            return table.concat(parts, "\n")
        end
        return tostring(c == nil and "" or c)
    end

    local liveFps = 60
    local function startLive()
        local c = NextUI._liveConn
        if c and c.Connected then
            return
        end
        local acc, frames = 0, 0
        c = RunService.Heartbeat:Connect(function(dt)
            acc = acc + dt
            frames = frames + 1
            if acc >= 0.5 then
                liveFps = math.floor(frames / acc + 0.5)
                acc, frames = 0, 0
            end
        end)
        NextUI._liveConn = c
        table.insert(NextUI._conns, c)
    end

    local function liveValue(n)
        if n == "fps" then
            return tostring(liveFps)
        end
        if n == "ping" then
            local ok, v = pcall(function()
                return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            if ok and v then
                return math.floor(v + 0.5) .. " ms"
            end
            return "n/a"
        end
        if n == "players" then
            return tostring(#Players:GetPlayers())
        end
        if n == "maxplayers" then
            return tostring(Players.MaxPlayers)
        end
        if n == "time" then
            return os.date("%H:%M:%S")
        end
        if n == "date" then
            return os.date("%d.%m.%Y")
        end
        if n == "placeid" then
            return tostring(game.PlaceId)
        end
        return nil
    end

    local function fillLive(str, vars)
        return (
            str:gsub("{([%w_]+)}", function(name)
                local v = vars[name]
                if v == nil then
                    v = vars[name:lower()]
                end
                if v ~= nil then
                    if type(v) == "function" then
                        local ok, r = pcall(v)
                        v = ok and r or "?"
                    end
                    return tostring(v)
                end
                return liveValue(name:lower())
            end)
        )
    end

    local MarkupColors = {
        red = C(255, 92, 92),
        green = C(96, 214, 140),
        blue = C(96, 165, 255),
        yellow = C(255, 214, 92),
        orange = C(255, 160, 76),
        purple = C(176, 120, 255),
        pink = C(255, 120, 170),
        cyan = C(60, 220, 200),
        white = C(255, 255, 255),
        gray = C(150, 150, 150),
        grey = C(150, 150, 150),
    }

    local function markupColor(t)
        if t == "accent" then
            return T.Accent
        end
        if t == "sub" then
            return T.Sub
        end
        if t == "text" then
            return T.Text
        end
        if MarkupColors[t] then
            return MarkupColors[t]
        end
        local hx = t:match("^#(%x%x%x%x%x%x)$")
        if hx then
            local ok, col = pcall(Color3.fromHex, hx)
            if ok then
                return col
            end
        end
        return nil
    end

    local function colorHex(c)
        return string.format(
            "#%02X%02X%02X",
            math.floor(c.R * 255 + 0.5),
            math.floor(c.G * 255 + 0.5),
            math.floor(c.B * 255 + 0.5)
        )
    end

    local function applyMarkup(str, pass)
        if not pass then
            str = str:gsub("&", "&amp;")
            str = str:gsub("<", "&lt;")
            str = str:gsub(">", "&gt;")
        end
        local open = {}
        str = str:gsub("%[(/?)([%w#]*)%]", function(slash, tag)
            local t = tag:lower()
            if slash == "/" then
                local top = table.remove(open)
                if not top then
                    return ""
                end
                return "</" .. top .. ">"
            end
            local col = markupColor(t)
            if col then
                table.insert(open, "font")
                return '<font color="' .. colorHex(col) .. '">'
            end
            if t == "b" then
                table.insert(open, "b")
                return "<b>"
            end
            if t == "i" then
                table.insert(open, "i")
                return "<i>"
            end
            return nil
        end)
        for i = #open, 1, -1 do
            str = str .. "</" .. open[i] .. ">"
        end
        return str
    end

    function NextUI:AddWindow(o)
        if type(o) ~= "table" then
            o = { Title = o }
        end
        local gui = o.Overlay == true and self.Gui or panelGui()
        assert(gui and gui.Parent, "Overlay windows require a main window")
        self._panels = self._panels or {}
        self._panelZ = math.max(self._panelZ or 0, o.Overlay == true and 20 or 0) + 1
        startLive()

        local sz = typeof(o.Size) == "Vector2" and o.Size or nil
        local headerH = 40
        local w = math.max(tonumber(o.Width) or (sz and sz.X) or 300, 140)
        local h = math.max(tonumber(o.Height) or (sz and sz.Y) or 180, 90)
        local resizable = o.Resizable ~= false
        local autoHeight = o.AutoHeight == true and not resizable

        local minV = typeof(o.MinSize) == "Vector2" and o.MinSize or nil
        local maxV = typeof(o.MaxSize) == "Vector2" and o.MaxSize or nil
        local minW = math.max(tonumber(o.MinWidth) or (minV and minV.X) or w, 140)
        local minH = math.max(tonumber(o.MinHeight) or (minV and minV.Y) or h, 90)
        local maxW = math.max(tonumber(o.MaxWidth) or (maxV and maxV.X) or math.max(w * 2.2, 560), minW)
        local maxH = math.max(tonumber(o.MaxHeight) or (maxV and maxV.Y) or math.max(h * 2.6, 460), minH)
        w, h = math.max(w, minW), math.max(h, minH)
        if not resizable then
            minW, minH, maxW, maxH = 140, 90, math.huge, math.huge
        end

        local pos = o.Position
        if typeof(pos) == "Vector2" then
            pos = UDim2.fromOffset(pos.X, pos.Y)
        end
        if typeof(pos) ~= "UDim2" then
            local n = #self._panels % 6
            pos = UDim2.new(0.5, -w / 2 + n * 26, 0.5, -h / 2 + n * 26)
        end

        local main = New("Frame", {
            Name = "Window",
            Size = UDim2.fromOffset(w, h),
            Position = pos,
            BackgroundColor3 = "$Window",
            ZIndex = self._panelZ,
            Visible = false,
            Parent = gui,
        }, { Corner(8), Stroke("Border", 0.1) })
        local scale = New("UIScale", { Scale = 0.94, Parent = main })

        local header = New("Frame", {
            Name = "Header",
            Size = UDim2.new(1, 0, 0, headerH),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(header, "Side", {
            { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 8) },
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 8),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = header,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BorderSizePixel = 0,
            Parent = header,
        })

        local closable = o.Closable ~= false
        local titleX = 14
        if o.Icon then
            local ic = Icon(
                header,
                o.Icon,
                16,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
            )
            if ic.Visible then
                titleX = 38
            else
                ic:Destroy()
            end
        end
        local titleLabel = Text(header, TC(o.Title or "Window"), {
            Position = UDim2.fromOffset(titleX, 0),
            Size = UDim2.new(1, -(titleX + (closable and 44 or 14)), 1, 0),
            Font = T.FontBold,
            TextSize = 14,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })

        local body = New("ScrollingFrame", {
            Name = "Body",
            Position = UDim2.fromOffset(0, headerH),
            Size = UDim2.new(1, 0, 1, -headerH),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarImageColor3 = "$Sub",
            ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Parent = main,
        })
        Scroller(body)
        local stack = New("Frame", {
            Name = "Stack",
            Position = UDim2.fromOffset(14, 12),
            Size = UDim2.new(1, -28, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Parent = body,
        }, { List(8), Pad(0, 0, 0, 16) })

        local panel = { Gui = main, Visible = false }
        local own = {}
        local vars = {}
        local dyn = {}
        local rows = {}
        local rawPass = o.RichText == true

        if type(o.Variables) == "table" then
            for k, v in pairs(o.Variables) do
                vars[k] = v
            end
        end

        local function render(raw)
            return applyMarkup(fillLive(raw, vars), rawPass)
        end

        local function bind(inst, get)
            table.insert(dyn, { inst, get })
            inst.Text = render(get())
        end

        local function refresh()
            for i = #dyn, 1, -1 do
                local e = dyn[i]
                if not e[1].Parent then
                    table.remove(dyn, i)
                else
                    local t = render(e[2]())
                    if e[1].Text ~= t then
                        e[1].Text = t
                    end
                end
            end
        end

        local raw = panelText(o.Content)
        local label = Text(stack, "", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            LayoutOrder = -1000,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextSize = tonumber(o.TextSize) or 13,
            RichText = true,
            Visible = raw ~= "",
        })
        bind(label, function()
            return raw
        end)

        local build

        local function makeRow(parent, name, value)
            local f = New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = parent })
            local nameL = Text(f, TC(name), {
                Size = UDim2.new(0.5, -6, 1, 0),
                TextColor3 = "$Sub",
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local vraw = panelText(value)
            local valL = Text(f, "", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0.5, 0, 1, 0),
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Font = T.FontBold,
                TextSize = 12,
                RichText = true,
            })
            bind(valL, function()
                return vraw
            end)
            local row = {}
            function row:Set(v)
                vraw = panelText(v)
                refresh()
            end
            function row:Get()
                return vraw
            end
            function row:SetName(n)
                nameL.Text = TC(n)
            end
            function row:SetVisible(v)
                f.Visible = v and true or false
            end
            function row:Destroy()
                f:Destroy()
                for k, r in pairs(rows) do
                    if r == row then
                        rows[k] = nil
                    end
                end
            end
            rows[tostring(name)] = row
            return row
        end

        local function extras(obj, getParent)
            function obj:AddLabel(text)
                local lraw = panelText(text)
                local l = Text(getParent(), "", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextWrapped = true,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextColor3 = "$Sub",
                    TextSize = 12,
                    RichText = true,
                })
                bind(l, function()
                    return lraw
                end)
                return {
                    Set = function(_, t)
                        lraw = panelText(t)
                        refresh()
                    end,
                    Get = function()
                        return lraw
                    end,
                    SetVisible = function(_, v)
                        l.Visible = v and true or false
                    end,
                }
            end

            function obj:AddRow(name, value)
                return makeRow(getParent(), name, value)
            end

            function obj:AddSection(a, ic)
                local co = type(a) == "table" and a or { Title = a, Icon = ic }
                local sec = {}
                local hasTitle = co.Title ~= nil and co.Title ~= ""
                local collapsible = hasTitle and co.Collapsible == true
                local collapsed = false
                local card = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = "$Card",
                    Parent = getParent(),
                }, { Corner(6), Stroke("Border", 0), List(0) })
                local titleLabel, arrow, divider
                if hasTitle then
                    local head = New(
                        "Frame",
                        { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card }
                    )
                    local hasIcon = resolveIcon(co.Icon) ~= nil
                    local tx = hasIcon and 36 or 12
                    if hasIcon then
                        Icon(
                            head,
                            co.Icon,
                            16,
                            "Accent",
                            { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) }
                        )
                    end
                    titleLabel = Text(head, TC(co.Title), {
                        Position = UDim2.fromOffset(tx, 0),
                        Size = UDim2.new(1, -(tx + (collapsible and 36 or 12)), 1, 0),
                        Font = T.FontBold,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                    divider = New("Frame", {
                        Size = UDim2.new(1, 0, 0, 1),
                        BackgroundColor3 = "$Border",
                        BackgroundTransparency = 0.2,
                        BorderSizePixel = 0,
                        LayoutOrder = 2,
                        Parent = card,
                    })
                    if collapsible then
                        arrow = Icon(head, "chevron-down", 14, "Sub", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -12, 0.5, 0),
                            ZIndex = 2,
                        })
                        local hit = New("TextButton", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            Parent = head,
                        })
                        hit.MouseEnter:Connect(function()
                            Tween(arrow, { ImageColor3 = T.Text })
                        end)
                        hit.MouseLeave:Connect(function()
                            Tween(arrow, { ImageColor3 = T.Sub })
                        end)
                        hit.MouseButton1Click:Connect(function()
                            sec:SetCollapsed(not collapsed)
                        end)
                    end
                end
                local wrap = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundTransparency = 1,
                    ClipsDescendants = collapsible,
                    AutomaticSize = collapsible and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
                    LayoutOrder = 3,
                    Parent = card,
                })
                local sbody = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Parent = wrap,
                }, { List(6), Pad(12, 10, 12, 12) })
                local function bodyH()
                    return sbody.AbsoluteSize.Y / uiScaleOf(sbody)
                end
                if collapsible then
                    local function sync()
                        wrap.Size = UDim2.new(1, 0, 0, collapsed and 0 or bodyH())
                    end
                    sbody:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
                    function sec:SetCollapsed(v, instant)
                        v = v and true or false
                        local changed = v ~= collapsed
                        collapsed = v
                        local h = v and 0 or bodyH()
                        local rot = v and -90 or 0
                        if instant then
                            wrap.Size = UDim2.new(1, 0, 0, h)
                            arrow.Rotation = rot
                            divider.Visible = not v
                        else
                            if not v then
                                divider.Visible = true
                            end
                            Tween(wrap, { Size = UDim2.new(1, 0, 0, h) }, 0.2)
                            Tween(arrow, { Rotation = rot }, 0.2)
                            if v then
                                task.delay(0.2, function()
                                    if collapsed then
                                        divider.Visible = false
                                    end
                                end)
                            end
                            if changed then
                                safe(co.OnCollapse, v)
                            end
                        end
                    end
                    sec:SetCollapsed(co.Collapsed == true, true)
                    sync()
                else
                    function sec:SetCollapsed() end
                end
                function sec:Collapse()
                    self:SetCollapsed(true)
                end
                function sec:Expand()
                    self:SetCollapsed(false)
                end
                function sec:ToggleCollapsed()
                    self:SetCollapsed(not collapsed)
                end
                function sec:IsCollapsed()
                    return collapsed
                end
                function sec:SetTitle(t)
                    if titleLabel then
                        titleLabel.Text = TC(t)
                    end
                end
                function sec:SetVisible(v)
                    card.Visible = v and true or false
                end
                function sec:Destroy()
                    card:Destroy()
                end
                build(sec, function()
                    return sbody
                end)
                return sec
            end

            local baseTabs = obj.AddTabs
            function obj:AddTabs(a)
                local names, opts = {}, {}
                if type(a) == "table" then
                    if a.Tabs then
                        names = a.Tabs
                        for k, v in pairs(a) do
                            if k ~= "Tabs" then
                                opts[k] = v
                            end
                        end
                    elseif a[1] then
                        names = a
                    else
                        opts = a
                    end
                end
                local tabs = baseTabs(self, opts)
                local baseAdd = tabs.AddTab
                function tabs:AddTab(name)
                    local page = baseAdd(tabs, name)
                    extras(page, function()
                        return page.Frame
                    end)
                    return page
                end
                for _, n in ipairs(names) do
                    tabs:AddTab(n)
                end
                return tabs
            end
        end

        function build(obj, getParent)
            Elements(obj, getParent)
            extras(obj, getParent)
        end

        build(panel, function()
            return stack
        end)

        function panel:AddRow(name, value)
            return makeRow(stack, name, value)
        end

        function panel:SetRow(name, value)
            local r = rows[tostring(name)]
            if r then
                r:Set(value)
                return r
            end
            return self:AddRow(name, value)
        end
        function panel:GetRow(name)
            return rows[tostring(name)]
        end
        function panel:RemoveRow(name)
            local r = rows[tostring(name)]
            if r then
                r:Destroy()
            end
        end

        if type(o.Rows) == "table" then
            for _, r in ipairs(o.Rows) do
                if type(r) == "table" then
                    panel:AddRow(r[1] or r.Name, r[2] or r.Value)
                end
            end
        end

        function panel:SetVariable(name, v)
            vars[tostring(name)] = v
            refresh()
        end

        local function on(signal, fn)
            local c = signal:Connect(fn)
            table.insert(own, c)
            table.insert(NextUI._conns, c)
            return c
        end

        local function raise()
            NextUI._panelZ = (NextUI._panelZ or 0) + 1
            main.ZIndex = NextUI._panelZ
        end

        local function clamp()
            local vp = gui.AbsoluteSize
            local fit = o.FitViewport == true and not resizable
            local height = autoHeight
                    and math.max(
                        90,
                        headerH + 12 + math.floor(stack.AbsoluteSize.Y / math.max(uiScaleOf(stack), 0.01) + 0.5)
                    )
                or h
            if fit or autoHeight then
                local size = UDim2.fromOffset(
                    fit and math.min(w, math.max(1, vp.X - 24)) or w,
                    fit and math.min(height, math.max(1, vp.Y - 24)) or height
                )
                if main.Size ~= size then
                    main.Size = size
                end
            end
            local a, s2 = main.AbsolutePosition, main.AbsoluteSize
            local minX, minY = fit and 12 or 80 - s2.X, fit and 12 or 0
            local maxX = fit and math.max(minX, vp.X - s2.X - 12) or math.max(vp.X - 80, minX)
            local maxY = fit and math.max(minY, vp.Y - s2.Y - 12) or math.max(vp.Y - headerH, 0)
            local dx = math.clamp(a.X, minX, maxX) - a.X
            local dy = math.clamp(a.Y, minY, maxY) - a.Y
            if dx ~= 0 or dy ~= 0 then
                local p0 = main.Position
                main.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx, p0.Y.Scale, p0.Y.Offset + dy)
            end
        end

        if (o.FitViewport == true or autoHeight) and not resizable then
            on(gui:GetPropertyChangedSignal("AbsoluteSize"), clamp)
            on(scale:GetPropertyChangedSignal("Scale"), clamp)
            if autoHeight then
                on(stack:GetPropertyChangedSignal("AbsoluteSize"), clamp)
            end
            clamp()
        end
        local dragging, dragStart, startPos = false, nil, nil
        header.InputBegan:Connect(function(i)
            if isPress(i) then
                raise()
                if o.Draggable ~= false then
                    dragging, dragStart, startPos = true, i.Position, main.Position
                end
            end
        end)
        main.InputBegan:Connect(function(i)
            if isPress(i) then
                raise()
            end
        end)
        body.InputBegan:Connect(function(i)
            if isPress(i) then
                raise()
            end
        end)

        local resizing, rStart, rSize = false, nil, nil
        if resizable then
            local grip = New("TextButton", {
                AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, -3, 1, -3),
                Size = UDim2.fromOffset(18, 18),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 25,
                Parent = main,
            })
            local dots = {}
            for _, p in ipairs({ { 12, 4 }, { 8, 8 }, { 12, 8 }, { 4, 12 }, { 8, 12 }, { 12, 12 } }) do
                table.insert(
                    dots,
                    New("Frame", {
                        Position = UDim2.fromOffset(p[1], p[2]),
                        Size = UDim2.fromOffset(2, 2),
                        BackgroundColor3 = "$Sub",
                        BorderSizePixel = 0,
                        ZIndex = 26,
                        Parent = grip,
                    }, { Corner(1) })
                )
            end
            grip.InputBegan:Connect(function(i)
                if isPress(i) then
                    raise()
                    resizing, rStart, rSize = true, i.Position, Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
                end
            end)
        end

        on(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = i.Position - dragStart
                main.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                clamp()
            elseif resizing and isMove(i) then
                local d = i.Position - rStart
                local a, vp = main.AbsolutePosition, gui.AbsoluteSize
                local limW = math.max(math.min(maxW, vp.X - a.X), minW)
                local limH = math.max(math.min(maxH, vp.Y - a.Y), minH)
                main.Size =
                    UDim2.fromOffset(math.clamp(rSize.X + d.X, minW, limW), math.clamp(rSize.Y + d.Y, minH, limH))
            end
        end)
        on(UIS.InputEnded, function(i)
            if isPress(i) then
                dragging, resizing = false, false
            end
        end)

        function panel:SetTitle(t)
            titleLabel.Text = TC(t)
        end
        function panel:SetContent(c)
            raw = panelText(c)
            label.Visible = raw ~= ""
            refresh()
        end
        function panel:Append(c)
            local add = panelText(c)
            raw = raw == "" and add or (raw .. "\n" .. add)
            label.Visible = raw ~= ""
            refresh()
        end
        function panel:GetContent()
            return raw
        end
        function panel:SetLimits(minSize, maxSize)
            if typeof(minSize) == "Vector2" then
                minW, minH = math.max(minSize.X, 140), math.max(minSize.Y, 90)
            end
            if typeof(maxSize) == "Vector2" then
                maxW, maxH = math.max(maxSize.X, minW), math.max(maxSize.Y, minH)
            end
            maxW, maxH = math.max(maxW, minW), math.max(maxH, minH)
            self:SetSize(main.Size.X.Offset, main.Size.Y.Offset)
        end
        function panel:GetSize()
            return Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
        end
        function panel:SetSize(a, b)
            local nw, nh = a, b
            if typeof(a) == "Vector2" then
                nw, nh = a.X, a.Y
            end
            nw = math.clamp(tonumber(nw) or main.Size.X.Offset, minW, maxW)
            nh = math.clamp(tonumber(nh) or main.Size.Y.Offset, minH, maxH)
            w, h = nw, nh
            main.Size = UDim2.fromOffset(nw, nh)
            clamp()
        end
        function panel:SetPosition(p)
            if typeof(p) == "Vector2" then
                p = UDim2.fromOffset(p.X, p.Y)
            end
            if typeof(p) == "UDim2" then
                main.Position = p
                clamp()
            end
        end
        function panel:Toggle(state)
            if self._dead then
                return
            end
            if state == nil then
                state = not self.Visible
            end
            if state == self.Visible then
                return
            end
            self.Visible = state
            if state then
                raise()
                refresh()
                main.Visible = true
                scale.Scale = 0.94
                Tween(scale, { Scale = 1 }, 0.18)
            else
                dragging, resizing = false, false
                Tween(scale, { Scale = 0.94 }, 0.12)
                task.delay(0.12, function()
                    if not self.Visible and not self._dead then
                        main.Visible = false
                    end
                end)
            end
        end
        function panel:Show()
            self:Toggle(true)
        end
        function panel:Hide()
            self:Toggle(false)
        end
        function panel:Destroy()
            if self._dead then
                return
            end
            self._dead = true
            for _, c in ipairs(own) do
                pcall(function()
                    c:Disconnect()
                end)
            end
            for i, p in ipairs(NextUI._panels) do
                if p == self then
                    table.remove(NextUI._panels, i)
                    break
                end
            end
            main:Destroy()
        end

        if closable then
            local b = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local ic =
                Icon(b, "x", 16, "Sub", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
            b.MouseEnter:Connect(function()
                Tween(b, { BackgroundTransparency = 0 })
                Tween(ic, { ImageColor3 = T.Text })
            end)
            b.MouseLeave:Connect(function()
                Tween(b, { BackgroundTransparency = 1 })
                Tween(ic, { ImageColor3 = T.Sub })
            end)
            b.MouseButton1Click:Connect(function()
                safe(o.OnClose, panel)
                if o.DestroyOnClose then
                    panel:Destroy()
                else
                    panel:Hide()
                end
            end)
        end

        NextUI:_AddPaint(refresh, main)
        task.spawn(function()
            while not panel._dead and NextUI:_IsAlive(main) do
                task.wait(0.25)
                if panel.Visible then
                    refresh()
                end
            end
        end)

        table.insert(self._panels, panel)
        if o.Visible ~= false then
            panel:Toggle(true)
        end
        return panel
    end

    context.panelParent = panelParent
    context.startLive = startLive
    context.liveValue = liveValue
end
end

__modules["windows.FooterText"] = function(require)
-- Propósito: Alinea los textos del pie y presenta el ejecutor nativo sin solapamientos.
return function(context)
    local nextUI = context.NextUI
    local executorText = require("runtime.ExecutorText")(context)
    return function(scope)
        local options, footer, window = scope.o, scope.footer, scope.win
        local padding = math.max(0, tonumber(options.FooterPadding) or 0)
        local alignments = {
            Left = Enum.TextXAlignment.Left,
            Center = Enum.TextXAlignment.Center,
            Right = Enum.TextXAlignment.Right,
        }
        local subtitle = context.Text(footer, context.optionText(options, "SubTitle", ""), {
            Position = UDim2.fromOffset(padding, 1),
            Size = UDim2.new(1, -2 * padding, 1, -1),
            TextXAlignment = alignments[options.FooterAlignment] or Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            TextColor3 = "$Sub",
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
        })
        local executor, status, statusValue
        local function layout()
            local reserved = 0
            local width = footer.AbsoluteSize.X / math.max(context.uiScaleOf(footer), 0.01)
            local available = math.max(0, width - 2 * padding - (status and status.Visible and 24 or 12))
            if executor and executor.Visible then
                local desired = math.ceil(context.textWidth(executor.Text, context.fs(12), context.T.Font))
                local executorWidth = math.min(desired, available * (status and status.Visible and 0.35 or 0.5))
                executor.Size = UDim2.new(0, executorWidth, 1, -1)
                reserved = executorWidth + 12
            end
            if status and status.Visible then
                local desired = math.ceil(context.textWidth(status.Text, context.fs(12), context.T.Font))
                local statusWidth = math.min(desired, available * 0.35)
                status.Position = UDim2.new(1, -padding - reserved, 0, 1)
                status.Size = UDim2.new(0, statusWidth, 1, -1)
                reserved += statusWidth + 12
            end
            subtitle.Size = UDim2.new(1, -2 * padding - reserved, 1, -1)
        end
        local function refresh()
            if executor then
                executor.Text = nextUI:Localize("executor", "Executor") .. ": " .. executorText()
            end
            if status then
                status.Text = nextUI:ResolveText(statusValue or "")
                status.Visible = status.Text ~= ""
            end
            layout()
        end
        function window:SetFooterStatus(value)
            statusValue = value
            if value ~= nil and not status then
                status = context.Text(footer, "", {
                    Name = "FooterStatus",
                    AnchorPoint = Vector2.new(1, 0),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    TextColor3 = "$Sub",
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    RichText = false,
                })
            end
            refresh()
        end
        function window:SetFooterExecutorVisible(visible)
            if visible and not executor then
                executor = context.Text(footer, "", {
                    Name = "FooterExecutor",
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, -padding, 0, 1),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    TextColor3 = "$Sub",
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    RichText = false,
                })
            end
            if executor then
                executor.Visible = visible and true or false
            end
            refresh()
        end
        -- Nota: La primera fila de un píxel pertenece al divisor, no al área de texto.
        function window:SetSubTitle(title)
            subtitle.Text = context.TC(title or "")
            layout()
        end
        local connection = footer:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
        footer.Destroying:Connect(function()
            connection:Disconnect()
        end)
        nextUI:BindLocalization(footer, refresh)
        window:SetFooterExecutorVisible(options.FooterExecutor == true)
    end
end
end

__modules["windows.Frame"] = function(require)
-- Propósito: Compone cabecera, área de contenido y pie de la ventana.
return function(context)
    local installFooterText = require("windows.FooterText")(context)
    local NextUI = context.NextUI
    local T = context.T
    local IconAssets = context.IconAssets
    local New = context.New
    local Corner = context.Corner
    local GlassLayer = context.GlassLayer
    local Tween = context.Tween
    local connect = context.connect
    local uiScaleOf = context.uiScaleOf
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local o = scope.o
        local main = scope.main
        local tabW = scope.tabW
        local setCollapsed = scope.setCollapsed
        local header = New("Frame", {
            Position = UDim2.fromOffset(tabW + 1, 0),
            Size = UDim2.new(1, -(tabW + 1), 0, 60),
            BackgroundColor3 = "$Panel",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(header, "Panel", {
            { Size = UDim2.new(0, 12, 1, 0) },
            { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 12) },
        })
        New("Frame", {
            Size = UDim2.new(0, 12, 1, 0),
            BackgroundColor3 = "$Panel",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = header,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundColor3 = "$Panel",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = header,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = "$Border",
            BorderSizePixel = 0,
            Parent = header,
        })
        local searchW = o.Search ~= false and (o.SearchWidth or 180) or 0
        local titleX = o.Collapsible ~= false and 52 or 18
        local titleRightPadding = (o.ThemePicker ~= false and 106 or 74) + 10
        local currentSearchWidth = o.Search ~= false and 30 or 0
        local function headerWidth()
            return header.AbsoluteSize.X / math.max(uiScaleOf(main), 0.01)
        end
        scope.fitHeaderSearchWidth = function(width)
            return math.min(width, math.max(0, headerWidth() - titleX - titleRightPadding - 8))
        end
        local function titleSize(searchWidth)
            local inset = titleX + titleRightPadding + (searchWidth > 0 and searchWidth + 8 or 0)
            return UDim2.new(1, -math.min(headerWidth(), inset), 1, 0)
        end
        local headerTitle = Text(header, "", {
            Name = "PageTitle",
            Position = UDim2.fromOffset(titleX, 0),
            Size = titleSize(o.Search ~= false and 30 or 0),
            TextColor3 = "$Sub",
            TextSize = 15,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
        })
        scope.setHeaderTitle = function(title)
            headerTitle.Text = tostring(title or "")
        end
        scope.setHeaderSearchWidth = function(width)
            currentSearchWidth = width
            Tween(headerTitle, { Size = titleSize(width) }, 0.22)
        end
        connect(header:GetPropertyChangedSignal("AbsoluteSize"), function()
            headerTitle.Size = titleSize(currentSearchWidth)
        end)
        if o.Collapsible ~= false then
            local cbtn = New("TextButton", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 14, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local cname = IconAssets["layout-sidebar-left-collapse"] and "layout-sidebar-left-collapse"
            local cic
            if cname then
                cic = Icon(
                    cbtn,
                    cname,
                    16,
                    "Sub",
                    { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
                )
            else
                cic = Text(cbtn, "=", {
                    Size = UDim2.fromScale(1, 1),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    Font = T.FontBold,
                    TextSize = 18,
                    TextColor3 = "$Sub",
                })
            end
            local prop = cic:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
            cbtn.MouseEnter:Connect(function()
                Tween(cbtn, { BackgroundTransparency = 0 })
                Tween(cic, { [prop] = T.Text })
            end)
            cbtn.MouseLeave:Connect(function()
                Tween(cbtn, { BackgroundTransparency = 1 })
                Tween(cic, { [prop] = T.Sub })
            end)
            cbtn.MouseButton1Click:Connect(function()
                setCollapsed(not scope.isCollapsed())
            end)
            local collapseTip = { label = cbtn, text = "Collapse Sidebar", cut = true }
            table.insert(NextUI._tips, collapseTip)
            NextUI:BindLocalization(cbtn, function()
                collapseTip.text = NextUI:Localize("collapseSidebar", "Collapse Sidebar")
            end)
        end

        local content = New("Frame", {
            Position = UDim2.fromOffset(tabW + 1, 60),
            Size = UDim2.new(1, -(tabW + 1), 1, -84),
            BackgroundColor3 = "$Panel",
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = main,
        })

        local footer = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(footer, "Side", {
            { Size = UDim2.new(1, 0, 0, 12) },
        })
        New("Frame", {
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = footer,
        })
        New(
            "Frame",
            { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = "$Border", BorderSizePixel = 0, Parent = footer }
        )
        scope.footer = footer
        installFooterText(scope)

        New("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = "$Accent",
            BorderSizePixel = 0,
            ZIndex = 20,
            Active = false,
            Parent = main,
        }, {
            Corner(8),
            New("UIGradient", {
                Rotation = 45,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.4, 1),
                    NumberSequenceKeypoint.new(0.7, 0.95),
                    NumberSequenceKeypoint.new(1, 0.82),
                }),
            }),
        })
        scope.header = header
        scope.searchW = searchW
        scope.content = content
    end
end
end

__modules["windows.Gui"] = function(require)
-- Propósito: Crea la superficie principal y prepara sus ayudas.
return function(context)
    local NextUI = context.NextUI
    local Players = context.Players
    local CoreGui = context.CoreGui
    local New = context.New
    local setupTooltip = context.setupTooltip
    return function(scope)
        local parent = (gethui and gethui())
            or (pcall(function()
                return CoreGui.Name
            end) and CoreGui)
            or Players.LocalPlayer:WaitForChild("PlayerGui")
        local gui = New("ScreenGui", {
            Name = "NextUI",
            ResetOnSpawn = false,
            DisplayOrder = 2147483647,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            IgnoreGuiInset = true,
        })
        pcall(function()
            gui.OnTopOfCoreBlur = true
        end)
        if syn and syn.protect_gui then
            pcall(syn.protect_gui, gui)
        end
        gui.Parent = parent
        NextUI.Gui = gui
        task.spawn(function()
            while gui.Parent do
                task.wait(6)
                pcall(NextUI._Prune, NextUI)
            end
        end)
        setupTooltip(gui)

        scope.gui = gui
    end
end
end

__modules["windows.HeaderButtons"] = function(require)
-- Propósito: Construye los botones de temas, ocultación y cierre.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Tween = context.Tween
    local Icon = context.Icon
    return function(scope)
        local o = scope.o
        local win = scope.win
        local header = scope.header
        local openPicker = scope.openPicker
        local function control(iconName, x, cb)
            local b = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, x, 0.5, 0),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Parent = header,
            }, { Corner(6) })
            local ic = Icon(
                b,
                iconName,
                16,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
            )
            b.MouseEnter:Connect(function()
                Tween(b, { BackgroundTransparency = 0 })
                Tween(ic, { ImageColor3 = T.Text })
            end)
            b.MouseLeave:Connect(function()
                Tween(b, { BackgroundTransparency = 1 })
                Tween(ic, { ImageColor3 = T.Sub })
            end)
            b.MouseButton1Click:Connect(cb)
        end
        if o.ThemePicker ~= false then
            control("palette", -78, openPicker)
        end
        control("minus", -46, function()
            win:Toggle(false)
        end)
        control("x", -14, function()
            if NextUI:GetQuitSkip() then
                NextUI:Destroy()
                return
            end
            win:Dialog({
                Title = o.ExitDialog and o.ExitDialog.Title or NextUI:Message("ui.quitTitle", "Quit?"),
                Content = o.ExitDialog and o.ExitDialog.Content
                    or NextUI:Message("ui.quitContent", "Do you want to close the UI?"),
                Check = { Title = NextUI:Message("ui.dontAskAgain", "Don't ask again") },
                Buttons = {
                    {
                        Title = o.ExitDialog and o.ExitDialog.Confirm or NextUI:Message("ui.quitButton", "Quit"),
                        Primary = true,
                        Callback = function(skip)
                            if skip then
                                NextUI:SetQuitSkip(true)
                            end
                            NextUI:Destroy()
                        end,
                    },
                    { Title = o.ExitDialog and o.ExitDialog.Cancel or NextUI:Message("ui.cancelButton", "Cancel") },
                },
            })
        end)
    end
end
end

__modules["windows.Interaction"] = function(require)
-- Propósito: Administra el arrastre y redimensionamiento de la ventana.
return function(context)
    local UIS = context.UIS
    local T = context.T
    local uiScaleOf = context.uiScaleOf
    local New = context.New
    local Corner = context.Corner
    local Tween = context.Tween
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    return function(scope)
        local o = scope.o
        local size = scope.size
        local main = scope.main
        local maxFit = scope.maxFit
        local clampMain = scope.clampMain
        local snapMain = scope.snapMain
        local logo = scope.logo
        local header = scope.header
        if o.Resizable ~= false then
            local baseMin = o.MinSize
                or Vector2.new(math.max(520, math.floor(size.X * 0.72)), math.max(340, math.floor(size.Y * 0.72)))
            local grip = New("TextButton", {
                AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, -3, 1, -3),
                Size = UDim2.fromOffset(18, 18),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 25,
                Parent = main,
            })
            local dots = {}
            for _, p in ipairs({ { 12, 4 }, { 8, 8 }, { 12, 8 }, { 4, 12 }, { 8, 12 }, { 12, 12 } }) do
                table.insert(
                    dots,
                    New("Frame", {
                        Position = UDim2.fromOffset(p[1], p[2]),
                        Size = UDim2.fromOffset(2, 2),
                        BackgroundColor3 = "$Sub",
                        BorderSizePixel = 0,
                        ZIndex = 26,
                        Parent = grip,
                    }, { Corner(1) })
                )
            end
            local resizing, startMouse, startSize = false, Vector2.zero, size
            local function dotsColor(c)
                for _, d in ipairs(dots) do
                    Tween(d, { BackgroundColor3 = c })
                end
            end
            grip.MouseEnter:Connect(function()
                dotsColor(T.Accent)
            end)
            grip.MouseLeave:Connect(function()
                if not resizing then
                    dotsColor(T.Sub)
                end
            end)
            grip.InputBegan:Connect(function(i)
                if isPress(i) then
                    resizing = true
                    startMouse = Vector2.new(i.Position.X, i.Position.Y)
                    startSize = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
                end
            end)
            connect(UIS.InputChanged, function(i)
                if resizing and isMove(i) then
                    local d = (Vector2.new(i.Position.X, i.Position.Y) - startMouse) / uiScaleOf(main)
                    local maxSize = maxFit()
                    local minSize = Vector2.new(math.min(baseMin.X, maxSize.X), math.min(baseMin.Y, maxSize.Y))
                    main.Size = UDim2.fromOffset(
                        math.clamp(startSize.X + d.X, minSize.X, maxSize.X),
                        math.clamp(startSize.Y + d.Y, minSize.Y, maxSize.Y)
                    )
                end
            end)
            connect(UIS.InputEnded, function(i)
                if resizing and isPress(i) then
                    resizing = false
                    dotsColor(T.Sub)
                end
            end)
        end

        local dragging, dragStart, startPos
        local function dragZone(frame)
            frame.InputBegan:Connect(function(i)
                if isPress(i) then
                    dragging, dragStart, startPos = true, i.Position, main.Position
                end
            end)
        end
        dragZone(header)
        dragZone(logo)
        connect(UIS.InputChanged, function(i)
            if dragging and isMove(i) then
                local d = (i.Position - dragStart) / uiScaleOf(main)
                main.Position =
                    UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                clampMain()
            end
        end)
        connect(UIS.InputEnded, function(i)
            if dragging and isPress(i) then
                dragging = false
                snapMain()
            end
        end)
    end
end
end

__modules["windows.Intro"] = function(require)
-- Propósito: Presenta la introducción y abre la ventana al completarla.
return function(context)
    local TS = context.TS
    local NextUI = context.NextUI
    local T = context.T
    local IconAssets = context.IconAssets
    local INTRO_ICON = context.INTRO_ICON
    local INTRO_TITLE = context.INTRO_TITLE
    local INTRO_SUBTITLE = context.INTRO_SUBTITLE
    local New = context.New
    local Text = context.Text
    local textWidth = context.textWidth
    local loadIcon = context.loadIcon
    return function(scope)
        local gui = scope.gui
        local options = type(scope.o.Intro) == "table" and scope.o.Intro or {}
        local win = scope.win
        local IntroFallbackIcons = { "sparkles" }

        local function playIntro(gui)
            pcall(function()
                local edge, stageH = 12, 76
                local iconSize = 76
                local titleText = NextUI:ResolveText(options.Title or INTRO_TITLE)
                local subText = NextUI:ResolveText(options.SubTitle or INTRO_SUBTITLE)
                local iconSource = options.Icon
                if iconSource == nil then
                    iconSource = INTRO_ICON
                end
                local function fx(obj, props, t, style, dir)
                    TS
                        :Create(
                            obj,
                            TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
                            props
                        )
                        :Play()
                end

                local dim = New("Frame", {
                    Name = "Intro",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.fromRGB(8, 8, 10),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 600,
                    Parent = gui,
                })
                local icon = New("ImageLabel", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = UDim2.fromOffset(iconSize, iconSize),
                    BackgroundTransparency = 1,
                    ScaleType = Enum.ScaleType.Fit,
                    ImageTransparency = 1,
                    ImageColor3 = options.Tint or Color3.new(1, 1, 1),
                    ZIndex = 3,
                    Parent = dim,
                })

                local hasIcon = iconSource ~= false and loadIcon(icon, iconSource)
                if not hasIcon then
                    if iconSource ~= false then
                        warn("[NextUI] Intro icon could not be loaded: " .. tostring(iconSource))
                    end
                    for _, key in ipairs(IntroFallbackIcons) do
                        local id = IconAssets[key]
                        if type(id) == "string" then
                            icon.Image = id
                            icon.ImageColor3 = T.Accent
                            hasIcon = true
                            break
                        end
                    end
                end
                if not hasIcon then
                    icon:Destroy()
                    iconSize, edge = 0, 0
                end

                local fullW = math.ceil(math.max(textWidth(titleText, 30, T.FontBlack), textWidth(subText, 14, T.Font)))
                    + 6
                local totalW = iconSize + edge + fullW
                local startX = (totalW - iconSize) / 2
                local tx = iconSize + edge

                local stage = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(totalW, stageH),
                    BackgroundTransparency = 1,
                    Parent = dim,
                })
                local scale = New("UIScale", { Scale = 0.6 })
                if hasIcon then
                    scale.Parent = icon
                    icon.Position = UDim2.fromOffset(totalW / 2, stageH / 2)
                    icon.Parent = stage
                end
                local titleClip = New("Frame", {
                    Position = UDim2.fromOffset(startX + tx, 11),
                    Size = UDim2.fromOffset(0, 34),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    ZIndex = 2,
                    Parent = stage,
                })
                local titleLabel = Text(titleClip, titleText, {
                    Position = UDim2.fromOffset(-fullW, 0),
                    Size = UDim2.fromOffset(fullW, 34),
                    Font = T.FontBlack,
                    TextSize = 30,
                    RawSize = true,
                    TextColor3 = T.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                })
                local subClip = New("Frame", {
                    Position = UDim2.fromOffset(tx, 47),
                    Size = UDim2.fromOffset(fullW, 18),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    ZIndex = 2,
                    Parent = stage,
                })
                local subLabel = Text(subClip, subText, {
                    Position = UDim2.fromOffset(0, -18),
                    Size = UDim2.fromOffset(fullW, 18),
                    TextSize = 14,
                    RawSize = true,
                    TextColor3 = T.Accent,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextTransparency = 1,
                })

                task.wait(0.15)

                fx(dim, { BackgroundTransparency = 0.18 }, 0.6, Enum.EasingStyle.Quad)
                if hasIcon then
                    fx(icon, { ImageTransparency = 0 }, 0.6, Enum.EasingStyle.Quad)
                    fx(scale, { Scale = 1 }, 0.9, Enum.EasingStyle.Back)
                end
                task.wait(hasIcon and 1.7 or 0.4)
                if hasIcon then
                    fx(icon, { Position = UDim2.fromOffset(iconSize / 2, stageH / 2) }, 1.2)
                end
                fx(titleClip, { Position = UDim2.fromOffset(tx, 11), Size = UDim2.fromOffset(fullW, 34) }, 1.2)
                fx(titleLabel, { Position = UDim2.fromOffset(0, 0) }, 1.2)
                task.wait(0.9)
                fx(subLabel, { Position = UDim2.fromOffset(0, 0), TextTransparency = 0 }, 0.9)
                task.wait(2.4)
                fx(dim, { BackgroundTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
                if hasIcon then
                    fx(icon, { ImageTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
                end
                fx(titleLabel, { TextTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
                fx(subLabel, { TextTransparency = 1 }, 0.6, Enum.EasingStyle.Quad)
                task.wait(0.7)
            end)
            local left = gui.Parent and gui:FindFirstChild("Intro")
            if left then
                left:Destroy()
            end
        end
        task.spawn(function()
            if options.Enabled ~= false then
                playIntro(gui)
            end
            local waited = 0
            while not NextUI._iconsReady and waited < 10 do
                task.wait(0.1)
                waited = waited + 0.1
            end
            win._intro = nil
            if gui.Parent then
                if win.MobileButton then
                    win.MobileButton.Visible = true
                end
                local q = win._queued
                win._queued = nil
                win:Toggle(q == nil and true or q)
            end
        end)
    end
end
end

__modules["windows.MainWindow"] = function(require)
-- Propósito: Compone la ventana principal con sus componentes especializados.
return function(context)
    local NextUI = context.NextUI
    local installDialog = require("windows.Dialog")(context)
    local installGui = require("windows.Gui")(context)
    local installViewport = require("windows.Viewport")(context)
    local installSidebar = require("windows.Sidebar")(context)
    local installFrame = require("windows.Frame")(context)
    local installBackground = require("windows.Background")(context)
    local installStars = require("windows.Stars")(context)
    local installInteraction = require("windows.Interaction")(context)
    local installHost = require("windows.popups.Host")(context)
    local installThemePicker = require("windows.popups.ThemePicker")(context)
    local installStyleSettings = require("windows.popups.StyleSettings")(context)
    local installFavorites = require("windows.popups.Favorites")(context)
    local installHeaderButtons = require("windows.HeaderButtons")(context)
    local installVisibility = require("windows.Visibility")(context)
    local installSearch = require("windows.Search")(context)
    local installNavigation = require("windows.Navigation")(context)
    local installMobileButton = require("windows.MobileButton")(context)
    local installIntro = require("windows.Intro")(context)
    function NextUI:CreateWindow(o)
        o = context.localizeOptions(o or {})
        if o.ToggleKey then
            self.ToggleKeys = { o.ToggleKey }
        end
        if o.ToggleKeys then
            self.ToggleKeys = o.ToggleKeys
        end
        if type(o.Themes) == "table" then
            self:AddThemes(o.Themes)
        end
        if o.Theme then
            self._wantTheme = o.Theme
            self:SetTheme(o.Theme)
        end
        if o.Glass ~= nil then
            self:SetGlass(o.Glass)
        end
        local scope = { o = o }
        installGui(scope)
        installViewport(scope)
        local win =
            { Tabs = {}, Visible = false, Gui = scope.gui, _main = scope.main, _scale = scope.scale, _intro = true }
        scope.win = win
        scope.main.Visible = false
        table.insert(self.Windows, win)
        installSidebar(scope)
        installFrame(scope)
        installBackground(scope)
        installStars(scope)
        scope.setCollapsed(o.Collapsed == true or (o.Responsive ~= false and scope.startFit.X < 640), true)
        installInteraction(scope)
        installHost(scope)
        installThemePicker(scope)
        installStyleSettings(scope)
        installFavorites(scope)
        installHeaderButtons(scope)
        installVisibility(scope)
        installDialog(win, scope.main)
        installSearch(scope)
        installNavigation(scope)
        installMobileButton(scope)
        installIntro(scope)
        return win
    end
end
end

__modules["windows.MobileButton"] = function(require)
-- Propósito: Construye el acceso flotante táctil de la ventana.
return function(context)
    local UIS = context.UIS
    local T = context.T
    local fs = context.fs
    local New = context.New
    local Stroke = context.Stroke
    local Tween = context.Tween
    local Icon = context.Icon
    local connect = context.connect
    local isPress = context.isPress
    local isMove = context.isMove
    return function(scope)
        local o = scope.o
        local gui = scope.gui
        local win = scope.win
        do
            local mb = o.MobileButton
            local want = mb == true or type(mb) == "table"
            if mb == "Auto" then
                want = UIS.TouchEnabled and not UIS.KeyboardEnabled
            end
            if want then
                local cfg = type(mb) == "table" and mb or {}
                local bsize = cfg.Size or 48
                local half = bsize / 2
                local draggable = cfg.Draggable ~= false
                local mbtn = New("TextButton", {
                    Name = "MobileButton",
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = UDim2.fromOffset(bsize, bsize),
                    Position = cfg.Position or UDim2.new(1, -(half + 14), 0.35, 0),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.05,
                    Text = "",
                    AutoButtonColor = false,
                    Active = true,
                    Visible = false,
                    ZIndex = 100,
                    Parent = gui,
                }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), Stroke("Border", 0.3) })
                local mic = Icon(mbtn, cfg.Icon or "menu-2", math.floor(bsize * 0.5), "OnAccent", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    ZIndex = 101,
                })
                if not mic.Visible then
                    mic:Destroy()
                    mbtn.Text, mbtn.Font, mbtn.TextSize, mbtn.TextColor3 = "UI", T.FontBold, fs(14), T.OnAccent
                end
                win.MobileButton = mbtn

                local pressing, dragged, pressPos, startPos = false, false, nil, nil
                mbtn.InputBegan:Connect(function(i)
                    if not isPress(i) then
                        return
                    end
                    pressing, dragged = true, false
                    pressPos = i.Position
                    startPos = Vector2.new(mbtn.AbsolutePosition.X + half, mbtn.AbsolutePosition.Y + half)
                    Tween(mbtn, { BackgroundTransparency = 0.3 }, 0.08)
                end)
                connect(UIS.InputChanged, function(i)
                    if not (pressing and draggable and isMove(i)) then
                        return
                    end
                    local d = i.Position - pressPos
                    if dragged or d.Magnitude > 8 then
                        dragged = true
                        local s = gui.AbsoluteSize
                        mbtn.Position = UDim2.fromOffset(
                            math.clamp(startPos.X + d.X, half, math.max(half, s.X - half)),
                            math.clamp(startPos.Y + d.Y, half, math.max(half, s.Y - half))
                        )
                    end
                end)
                connect(UIS.InputEnded, function(i)
                    if not (pressing and isPress(i)) then
                        return
                    end
                    pressing = false
                    Tween(mbtn, { BackgroundTransparency = 0.05 }, 0.12)
                    if not dragged then
                        win:Toggle()
                    end
                end)
            end
        end
    end
end
end

__modules["windows.navigation.Categories"] = function(require)
-- Propósito: Construye categorías de navegación de la barra lateral.
return function(context)
    local TC = context.TC
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Pad = context.Pad
    local Text = context.Text
    return function(scope)
        local win = scope.win
        local collapseHooks = scope.collapseHooks
        local isCollapsed = scope.isCollapsed
        local side = scope.side
        local nextOrder = scope.nextOrder
        function win:AddCategory(name)
            local holder = New(
                "Frame",
                { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = side }
            )
            local lbl = Text(holder, TC(name), {
                Size = UDim2.fromScale(1, 1),
                Font = T.FontBold,
                TextSize = 12,
                TextColor3 = "$Sub",
                TextTransparency = 0.25,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            Pad(6, 0, 0, 0).Parent = lbl
            local line = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.6),
                Size = UDim2.fromOffset(18, 2),
                BackgroundColor3 = "$Border",
                BorderSizePixel = 0,
                Visible = false,
                Parent = holder,
            }, { Corner(1) })
            local function apply(c)
                lbl.Visible = not c
                line.Visible = c
            end
            table.insert(collapseHooks, apply)
            apply(isCollapsed())
        end
    end
end
end

__modules["windows.navigation.Sections"] = function(require)
-- Propósito: Construye tarjetas, secciones y su estado colapsable.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local resolveIcon = context.resolveIcon
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local Badge = context.Badge
    local attachBadge = context.attachBadge
    local safe = context.safe
    local Switch = context.Switch
    local Elements = context.Elements
    return function(scope)
        local tab = scope.tab
        local win = scope.win
        local full = scope.full
        local colL = scope.colL
        local colR = scope.colR
        local columnCards = scope.columnCards
        local layoutColumns = scope.layoutColumns
        local counter = 0
        local function createCard(co)
            co = context.localizeOptions(co)
            local contentSpacing = co.ContentSpacing == nil and 6 or co.ContentSpacing
            assert(
                type(contentSpacing) == "number" and contentSpacing >= 0 and contentSpacing < math.huge,
                "ContentSpacing must be a nonnegative finite number"
            )
            local target
            if co.Side == "Full" then
                target = full
                full.Visible = true
            elseif co.Side == "Left" then
                target = colL
            elseif co.Side == "Right" then
                target = colR
            else
                counter = counter + 1
                target = counter % 2 == 1 and colL or colR
            end
            local card = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                Parent = target,
            }, { Corner(6), Stroke("Border", 0), List(0) })
            if target ~= full then
                card.LayoutOrder = #columnCards + 1
                table.insert(columnCards, { card = card, column = target })
                layoutColumns()
            end
            local sec = { Gui = card }
            local setVisible = context.bindVisibility(card, co.VisibleWhen, nil, layoutColumns)
            function sec:SetVisible(visible)
                setVisible(visible)
            end
            layoutColumns()
            sec._ctx = {
                win = win,
                tab = tab,
                tabName = tab._ctx.tabName,
                section = co.Title,
                sectionId = co.TitleKey or co.Title,
                tabId = tab._ctx.tabId,
            }
            table.insert(tab._sectionContexts, sec._ctx)
            local header2, divider
            local secLabel
            local collapsible = (co.Title and co.Collapsible) and true or false
            local collapseKey = collapsible
                    and (co.CollapseFlag or ("section:" .. tostring(co.TitleKey and tab._ctx.tabId or tab._ctx.tabName) .. ":" .. tostring(
                        co.TitleKey or co.Title
                    )))
                or nil
            local arrow, setCollapsed
            if co.Title then
                header2 = New(
                    "Frame",
                    { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card }
                )
                local hasIcon = resolveIcon(co.Icon) ~= nil
                if hasIcon then
                    Icon(
                        header2,
                        co.Icon,
                        16,
                        "Accent",
                        { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
                    )
                end
                local secBadge, secBw = Badge(header2, co.Badge)
                secLabel = Text(header2, TC(co.Title), {
                    Position = UDim2.fromOffset(hasIcon and 40 or 14, 0),
                    Size = UDim2.new(
                        1,
                        -((hasIcon and 100 or 76) + (collapsible and 26 or 0) + (secBw and (secBw + 6) or 0)),
                        1,
                        0
                    ),
                    Font = T.FontBold,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                attachBadge(secLabel, secBadge, hasIcon and 40 or 14, 23)
                divider = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = "$Border",
                    BackgroundTransparency = 0.2,
                    BorderSizePixel = 0,
                    LayoutOrder = 2,
                    Parent = card,
                })
                if collapsible then
                    arrow = Icon(header2, "chevron-down", 14, "Sub", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, co.Toggle and -66 or -14, 0.5, 0),
                        ZIndex = 2,
                    })
                    local hit = New("TextButton", {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        Parent = header2,
                    })
                    hit.MouseEnter:Connect(function()
                        Tween(arrow, { ImageColor3 = T.Text })
                    end)
                    hit.MouseLeave:Connect(function()
                        Tween(arrow, { ImageColor3 = T.Sub })
                    end)
                    hit.MouseButton1Click:Connect(function()
                        setCollapsed(not NextUI.Flags[collapseKey])
                    end)
                end
            end
            local collapsed = false
            local wrap = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                BackgroundTransparency = 1,
                ClipsDescendants = collapsible,
                LayoutOrder = 3,
                Parent = card,
            })
            local body = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Parent = wrap,
            }, { List(contentSpacing), Pad(16, 12, 16, 14) })
            local function sync()
                wrap.Size = UDim2.new(1, 0, 0, collapsed and 0 or body.AbsoluteSize.Y)
            end
            body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
            sync()
            local overlay = New("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Card",
                BackgroundTransparency = 0.4,
                BorderSizePixel = 0,
                Active = true,
                Visible = false,
                ZIndex = 5,
                Parent = wrap,
            })
            sec.Body = body
            if collapsible then
                function setCollapsed(v, instant)
                    v = v and true or false
                    local changed = v ~= collapsed
                    collapsed = v
                    NextUI:SetFlag(collapseKey, v)
                    local h = v and 0 or body.AbsoluteSize.Y
                    local rot = v and -90 or 0
                    if instant then
                        wrap.Size = UDim2.new(1, 0, 0, h)
                        arrow.Rotation = rot
                        divider.Visible = not v
                    else
                        if not v then
                            divider.Visible = true
                        end
                        Tween(wrap, { Size = UDim2.new(1, 0, 0, h) }, 0.2)
                        Tween(arrow, { Rotation = rot }, 0.2)
                        if v then
                            task.delay(0.2, function()
                                if collapsed then
                                    divider.Visible = false
                                end
                            end)
                        end
                        if changed then
                            safe(co.OnCollapse, v)
                        end
                    end
                    return changed
                end
                function sec:SetCollapsed(v)
                    setCollapsed(v)
                end
                function sec:Collapse()
                    setCollapsed(true)
                end
                function sec:Expand()
                    setCollapsed(false)
                end
                function sec:ToggleCollapsed()
                    setCollapsed(not collapsed)
                end
                function sec:IsCollapsed()
                    return collapsed
                end
                NextUI.Options[collapseKey] = {
                    Set = function(_, v)
                        setCollapsed(v)
                    end,
                    Get = function()
                        return collapsed
                    end,
                }
                sec._ctx.reveal = function()
                    if collapsed then
                        setCollapsed(false)
                        return true
                    end
                    return false
                end
                setCollapsed(co.Collapsed == true, true)
            end
            if co.Title and co.Toggle then
                local paintSw = Switch({
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -14, 0.5, 0),
                    Size = UDim2.fromOffset(38, 20),
                    BackgroundColor3 = "$Off",
                    Parent = header2,
                })
                local state = false
                local function paint2()
                    paintSw(state)
                    overlay.Visible = co.Dim == true and not state
                end
                function sec:Set(v, silent)
                    state = v and true or false
                    paint2()
                    if co.Flag then
                        NextUI:SetFlag(co.Flag, state)
                    end
                    if not silent then
                        safe(co.Callback, state)
                    end
                end
                function sec:Get()
                    return state
                end
                New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(collapsible and 58 or 70, 46),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = 3,
                    Parent = header2,
                }).MouseButton1Click:Connect(function()
                    sec:Set(not state)
                end)
                NextUI:_AddPaint(paint2, header2)
                if co.Flag then
                    NextUI:SetFlag(co.Flag, false)
                    NextUI.Options[co.Flag] = sec
                end
                sec:Set(co.Default or false, true)
            end
            function sec:SetTitle(title)
                local translatedTitle = tostring(title or "")
                if secLabel then
                    secLabel.Text = co.TitleKey and translatedTitle or TC(translatedTitle)
                end
                sec._ctx.section = translatedTitle
            end
            Elements(sec, function()
                return body
            end)
            context.bindOption(card, co, "Title", function(title)
                sec:SetTitle(title)
            end)
            return sec
        end

        return createCard
    end
end
end

__modules["windows.navigation.Tabs"] = function(require)
-- Propósito: Construye pestañas y subpestañas y delega las secciones.
local Geometry = require("rendering.ScrollGeometry")
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local glassAlpha = context.glassAlpha
    local uiScaleOf = context.uiScaleOf
    local fs = context.fs
    local New = context.New
    local Corner = context.Corner
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local textWidth = context.textWidth
    local Badge = context.Badge
    local connect = context.connect
    local attachTip = context.attachTip
    local Scroller = context.Scroller
    local Elements = context.Elements
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local collapseHooks = scope.collapseHooks
        local isCollapsed = scope.isCollapsed
        local side = scope.side
        local content = scope.content
        local nextOrder = scope.nextOrder
        local installSections = require("windows.navigation.Sections")(context)
        function win:AddTab(a, icon, parent)
            if type(a) == "table" then
                a = context.localizeOptions(a)
            end
            local name = type(a) == "table" and (a.Title or a.Name) or a
            if type(a) == "table" then
                icon = a.Icon
            end
            local tab = {}
            tab._name, tab._icon, tab._parent = name, icon, parent
            tab._badge = type(a) == "table" and a.Badge or nil
            tab._ctx = {
                win = win,
                tab = tab,
                tabId = (parent and (tostring(parent._ctx.tabId) .. ">") or "")
                    .. tostring(type(a) == "table" and a.TitleKey or name),
                tabName = parent and (tostring(parent._name) .. " > " .. tostring(name)) or name,
            }
            local btn = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 40),
                BackgroundColor3 = "$Element",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = nextOrder(),
                Visible = parent == nil,
                Parent = side,
            }, { Corner(5) })
            local pill = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(3, 0),
                BackgroundColor3 = "$Accent",
                BorderSizePixel = 0,
                Parent = btn,
            }, { Corner(2) })
            local label = Text(btn, TC(name), {
                Position = UDim2.fromOffset(icon and 44 or 16, 0),
                Size = UDim2.new(1, icon and -52 or -24, 1, 0),
                TextColor3 = T.Sub,
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            attachTip(label, TC(name))
            local img
            if icon then
                img = Icon(
                    btn,
                    icon,
                    18,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0) }
                )
            end
            local tabBadge, tabBw = Badge(btn, type(a) == "table" and a.Badge or nil)
            if tabBadge then
                tabBadge.AnchorPoint = Vector2.new(1, 8 / 15)
                tabBadge.Position = UDim2.new(1, -10, 0.5, 0)
                label.Size = UDim2.new(1, (icon and -52 or -24) - (tabBw + 6), 1, 0)
            end

            local expandedPos, expandedSize = label.Position, label.Size
            local tipEntry = { label = btn, text = TC(name), cut = false }
            table.insert(NextUI._tips, tipEntry)
            local plainText = label.Text
            tab._titleText = plainText
            local firstChar = (TC(name):match("^" .. utf8.charpattern) or "?"):upper()
            local function applyCollapse(c)
                tipEntry.cut = c
                if tabBadge then
                    tabBadge.Visible = not c
                end
                if icon then
                    label.Text = plainText
                    label.Visible = not c
                    Tween(img, { Position = UDim2.new(0, c and 9 or 16, 0.5, 0) }, 0.2)
                else
                    label.Text = c and firstChar or plainText
                    label.TextXAlignment = c and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
                    label.Position = c and UDim2.fromOffset(0, 0) or expandedPos
                    label.Size = c and UDim2.fromScale(1, 1) or expandedSize
                end
            end
            table.insert(collapseHooks, applyCollapse)
            applyCollapse(isCollapsed())

            local page = New("ScrollingFrame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Visible = false,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = "$Accent",
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = content,
            }, { List(Geometry.pageGap), Pad(Geometry.left, Geometry.top, Geometry.right, Geometry.bottom) })
            tab._page = page
            tab._setPage = function(v)
                page.Visible = v
            end
            local SUBH = 42
            if parent then
                page.Position = UDim2.fromOffset(0, SUBH)
                page.Size = UDim2.new(1, 0, 1, -SUBH)
            end
            tab._sectionContexts = {}
            Scroller(page)
            local full = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = false,
                LayoutOrder = 1,
                Parent = page,
            }, { List(14) })
            local cols = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 2,
                Parent = page,
            }, {
                New("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 14),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Top,
                }),
            })
            local function column(idx)
                return New("Frame", {
                    Size = UDim2.new(0.5, -7, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = idx,
                    Parent = cols,
                }, { List(14) })
            end
            local colL, colR = column(1), column(2)
            local columnCards = {}
            local function hasVisibleCard(container)
                for _, child in ipairs(container:GetChildren()) do
                    if child:IsA("GuiObject") and child.Visible then
                        return true
                    end
                end
                return false
            end
            local function layoutColumns()
                local compact = o.Responsive ~= false and page.AbsoluteSize.X / math.max(uiScaleOf(main), 0.01) < 600
                local layout = cols:FindFirstChildOfClass("UIListLayout")
                layout.FillDirection = compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
                colL.Size = compact and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -7, 0, 0)
                colR.Size = colL.Size
                for _, entry in ipairs(columnCards) do
                    local target = compact and colL or entry.column
                    if entry.card.Parent ~= target then
                        entry.card.Parent = target
                    end
                end
                full.Visible = hasVisibleCard(full)
                colL.Visible, colR.Visible = hasVisibleCard(colL), hasVisibleCard(colR)
                cols.Visible = colL.Visible or colR.Visible
            end
            connect(page:GetPropertyChangedSignal("AbsoluteSize"), layoutColumns)
            layoutColumns()

            local selected = false
            local function paint()
                Tween(btn, { BackgroundTransparency = selected and glassAlpha("Element", 0) or 1 })
                Tween(pill, { Size = UDim2.fromOffset(3, selected and 22 or 0) })
                Tween(label, { TextColor3 = selected and T.Text or T.Sub })
                if img then
                    Tween(img, { ImageColor3 = selected and T.Accent or T.Sub })
                end
            end
            local subs, bar, strip, barItems = {}, nil, nil, {}
            local noMain = type(a) == "table" and a.MainTab == false
            tab._subs = subs
            -- Nota: Permite actualizar el nombre de pestaña al cambiar de idioma.
            function tab:SetTitle(title)
                name = tostring(title or "")
                tab._name = name
                tab._ctx.tabName = parent and (tostring(parent._name) .. " > " .. name) or name
                plainText = type(a) == "table" and a.TitleKey and name or TC(name)
                tab._titleText = plainText
                firstChar = (plainText:match("^" .. utf8.charpattern) or "?"):upper()
                applyCollapse(isCollapsed())
                tipEntry.text = plainText
                if tab._setStripTitle then
                    tab._setStripTitle(plainText)
                end
                for _, sub in ipairs(subs) do
                    sub._ctx.tabName = tostring(name) .. " > " .. tostring(sub._name)
                end
                for _, sectionContext in ipairs(tab._sectionContexts) do
                    sectionContext.tabName = tab._ctx.tabName
                end
                for _, sub in ipairs(subs) do
                    for _, sectionContext in ipairs(sub._sectionContexts) do
                        sectionContext.tabName = sub._ctx.tabName
                    end
                end
                if win._current == tab then
                    scope.setHeaderTitle(plainText)
                end
            end

            local function paintBar()
                for _, it in ipairs(barItems) do
                    local on = it.view == tab._view
                    Tween(it.label, { TextColor3 = on and T.Text or T.Sub })
                    if it.icon then
                        Tween(it.icon, { ImageColor3 = on and T.Accent or T.Sub })
                    end
                    Tween(it.line, { BackgroundTransparency = on and 0 or 1 })
                end
            end

            local function showView(view)
                if view ~= tab and not (view and view._parent == tab) then
                    view = nil
                end
                view = view or tab._view or tab
                if view == tab and noMain and subs[1] then
                    view = subs[1]
                end
                tab._view = view
                page.Visible = view == tab
                for _, s in ipairs(subs) do
                    s._setPage(s == view)
                end
                win._current = view
                scope.setHeaderTitle(view._titleText)
                paintBar()
            end

            if not parent then
                local function addBarItem(view, text, iconName, badge)
                    local tw = math.ceil(textWidth(text, fs(13), T.FontBold))
                    local b = New("TextButton", {
                        Size = UDim2.fromOffset(tw + 30, SUBH - 1),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = #barItems + 1,
                        Parent = strip,
                    })
                    local ic
                    if iconName then
                        ic = Icon(
                            b,
                            iconName,
                            16,
                            "Sub",
                            { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }
                        )
                        if not ic.Visible then
                            ic:Destroy()
                            ic = nil
                        end
                    end
                    local x0 = ic and 38 or 14
                    local bd, bw = Badge(b, badge)
                    if bd then
                        bd.Position = UDim2.fromOffset(x0 + tw + 6, (SUBH - 1) / 2)
                    end
                    b.Size = UDim2.fromOffset(x0 + tw + 16 + (bw and (bw + 6) or 0), SUBH - 1)
                    local lbl = Text(b, text, {
                        Position = UDim2.fromOffset(x0, 0),
                        Size = UDim2.new(0, tw + 8, 1, 0),
                        Font = T.FontBold,
                        TextSize = 13,
                        TextColor3 = T.Sub,
                    })
                    local line = New("Frame", {
                        AnchorPoint = Vector2.new(0, 1),
                        Position = UDim2.new(0, 8, 1, 0),
                        Size = UDim2.new(1, -16, 0, 2),
                        BackgroundColor3 = "$Accent",
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Parent = b,
                    }, { Corner(1) })
                    b.MouseEnter:Connect(function()
                        if tab._view ~= view then
                            Tween(lbl, { TextColor3 = T.Text }, 0.1)
                        end
                    end)
                    b.MouseLeave:Connect(function()
                        if tab._view ~= view then
                            Tween(lbl, { TextColor3 = T.Sub }, 0.1)
                        end
                    end)
                    b.MouseButton1Click:Connect(function()
                        NextUI._toggleDrop(nil)
                        tab:Select(view)
                    end)
                    table.insert(barItems, { view = view, btn = b, label = lbl, icon = ic, line = line })
                    return function(title)
                        lbl.Text = tostring(title or "")
                        local width = math.ceil(textWidth(lbl.Text, fs(13), T.FontBold))
                        lbl.Size = UDim2.new(0, width + 8, 1, 0)
                        b.Size = UDim2.fromOffset(x0 + width + 16 + (bw and (bw + 6) or 0), SUBH - 1)
                        if bd then
                            bd.Position = UDim2.fromOffset(x0 + width + 6, (SUBH - 1) / 2)
                        end
                    end
                end

                function tab:AddSubTab(sa, sicon)
                    if not bar then
                        bar = New("Frame", {
                            Name = "SubTabs",
                            Size = UDim2.new(1, 0, 0, SUBH),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            Visible = selected,
                            ZIndex = 2,
                            Parent = content,
                        })
                        New("Frame", {
                            AnchorPoint = Vector2.new(0, 1),
                            Position = UDim2.fromScale(0, 1),
                            Size = UDim2.new(1, 0, 0, 1),
                            BackgroundColor3 = "$Border",
                            BackgroundTransparency = 0.3,
                            BorderSizePixel = 0,
                            Parent = bar,
                        })
                        strip = New("ScrollingFrame", {
                            Size = UDim2.new(1, 0, 1, -1),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            ScrollBarThickness = 0,
                            ScrollingDirection = Enum.ScrollingDirection.X,
                            AutomaticCanvasSize = Enum.AutomaticSize.X,
                            CanvasSize = UDim2.new(),
                            Parent = bar,
                        }, {
                            New("UIListLayout", {
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 2),
                                SortOrder = Enum.SortOrder.LayoutOrder,
                            }),
                            Pad(12, 0, 12, 0),
                        })
                        page.Position = UDim2.fromOffset(0, SUBH)
                        page.Size = UDim2.new(1, 0, 1, -SUBH)
                        NextUI:_AddPaint(paintBar, bar)
                        if not noMain then
                            local mainOptions = type(a) == "table" and a or {}
                            local updateMain = addBarItem(
                                tab,
                                TC(mainOptions.MainName or "Main"),
                                type(a) == "table" and a.MainIcon or nil
                            )
                            NextUI:BindLocalization(bar, function()
                                local text = NextUI:ResolveText(
                                    context.optionText(mainOptions, "MainName", NextUI:Localize("mainTab", "Main"))
                                )
                                updateMain(mainOptions.MainNameKey and text or TC(text))
                            end)
                        end
                    end
                    local sub = win:AddTab(sa, sicon, tab)
                    table.insert(subs, sub)
                    sub._setStripTitle = addBarItem(sub, sub._titleText, sub._icon, sub._badge)
                    if selected then
                        showView(tab._view)
                    else
                        paintBar()
                    end
                    return sub
                end

                function tab:Select(view)
                    if win._clearSearch then
                        win._clearSearch()
                    end
                    for _, t in ipairs(win.Tabs) do
                        if t ~= tab then
                            t._set(false)
                        end
                    end
                    selected = true
                    if bar then
                        bar.Visible = true
                    end
                    showView(view)
                    paint()
                end
                function tab:SelectMain()
                    tab:Select(tab)
                end
                tab._set = function(v)
                    selected = v and true or false
                    if bar then
                        bar.Visible = selected
                    end
                    if not selected then
                        page.Visible = false
                        for _, s in ipairs(subs) do
                            s._setPage(false)
                        end
                    end
                    paint()
                end
            else
                function tab:Select()
                    parent:Select(tab)
                end
                tab._set = function() end
            end

            btn.MouseButton1Click:Connect(function()
                NextUI._toggleDrop(nil)
                tab:Select()
            end)
            NextUI:_AddPaint(paint, btn)

            local createCard = installSections({
                tab = tab,
                win = win,
                full = full,
                colL = colL,
                colR = colR,
                columnCards = columnCards,
                layoutColumns = layoutColumns,
            })
            local default
            Elements(tab, function()
                if not default then
                    default = createCard({ Side = "Full" })
                end
                return default.Body
            end)

            function tab:AddSection(a2, ic)
                local co = type(a2) == "table" and a2 or { Title = a2, Icon = ic }
                return createCard(co)
            end

            if type(a) == "table" then
                context.bindOption(btn, a, "Title", function(title)
                    tab:SetTitle(title)
                end)
            end
            if parent then
                return tab
            end
            table.insert(win.Tabs, tab)
            if #win.Tabs == 1 then
                tab:Select()
            end
            return tab
        end
    end
end
end

__modules["windows.Navigation"] = function(require)
-- Propósito: Compone categorías y pestañas de navegación.
return function(context)
    local NextUI = context.NextUI
    return function(scope)
        local win = scope.win
        local order = 0
        local function nextOrder()
            order = order + 1
            return order
        end
        function win:SelectTab(i)
            if self.Tabs[i] then
                self.Tabs[i]:Select()
            end
        end
        function win:AddWindow(a)
            return NextUI:AddWindow(a)
        end

        scope.nextOrder = nextOrder
        require("windows.navigation.Categories")(context)(scope)
        require("windows.navigation.Tabs")(context)(scope)
    end
end
end

__modules["windows.popups.Favorites"] = function(require)
-- Propósito: Compone la búsqueda y edición de favoritos de la ventana.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local uiScaleOf = context.uiScaleOf
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local Scroller = context.Scroller
    return function(scope)
        local win = scope.win
        local main = scope.main
        local popup = scope.popup
        local openPanel = popup.open
        local closePicker = popup.close
        local function favKey(e)
            local legacy = tostring(e.ctx.tabName) .. "|" .. tostring(e.ctx.section or "") .. "|" .. tostring(e.title)
            if not e.identity then
                return legacy
            end
            local key = "id|" .. tostring(e.ctx.tabId) .. "|" .. tostring(e.ctx.sectionId or "") .. "|" .. e.identity
            local migrated = false
            for _, previous in ipairs({ legacy, e.legacyFavoriteKey }) do
                if previous ~= key and NextUI.Favorites[previous] then
                    NextUI.Favorites[previous] = nil
                    NextUI.Favorites[key] = true
                    migrated = true
                end
            end
            if migrated then
                NextUI:SaveFavorites()
            end
            return key
        end

        local function openFavorites()
            openPanel(380, function(pop)
                local title = Text(pop, NextUI:Message("ui.favoritesTitle", "Favorites"), {
                    Size = UDim2.new(1, 0, 0, 24),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    ZIndex = 32,
                })
                Pad(8, 0, 0, 0).Parent = title
                local sbox = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 30),
                    BackgroundColor3 = "$Element",
                    LayoutOrder = 1,
                    ZIndex = 32,
                    Parent = pop,
                }, { Corner(6), Stroke("Border", 0.3) })
                Icon(
                    sbox,
                    "search",
                    14,
                    "Sub",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), ZIndex = 33 }
                )
                local input = New("TextBox", {
                    Position = UDim2.fromOffset(30, 0),
                    Size = UDim2.new(1, -38, 1, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    PlaceholderText = NextUI:Message("ui.favoritesSearchPlaceholder", "Search to add favorites..."),
                    PlaceholderColor3 = "$Sub",
                    Font = T.Font,
                    TextSize = 12,
                    TextColor3 = "$Text",
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    ZIndex = 33,
                    Parent = sbox,
                })
                local wrap = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 250),
                    BackgroundTransparency = 1,
                    LayoutOrder = 2,
                    ZIndex = 32,
                    Parent = pop,
                })
                local list = New("ScrollingFrame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 32,
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.new(),
                    Parent = wrap,
                }, { List(4), Pad(0, 0, 8, 0) })
                Scroller(list)

                local function jumpTo(e)
                    if not e.frame.Parent or not context.isControlVisible(e.frame) then
                        return
                    end
                    closePicker()
                    e.ctx.tab:Select()
                    local changed = e.ctx.reveal and e.ctx.reveal()
                    task.delay(changed and 0.28 or 0.08, function()
                        local page = e.ctx.tab._page
                        if not page or not e.frame.Parent then
                            return
                        end
                        local y = (e.frame.AbsolutePosition.Y - page.AbsolutePosition.Y) / uiScaleOf(main)
                            + page.CanvasPosition.Y
                            - 24
                        page.CanvasPosition = Vector2.new(0, math.max(0, y))
                        local fl = New("Frame", {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = "$Accent",
                            BackgroundTransparency = 0.7,
                            BorderSizePixel = 0,
                            ZIndex = 3,
                            Parent = e.frame,
                        }, { Corner(5) })
                        Tween(fl, { BackgroundTransparency = 1 }, 0.9)
                        task.delay(0.95, function()
                            fl:Destroy()
                        end)
                    end)
                end

                local function rebuild()
                    for _, c in ipairs(list:GetChildren()) do
                        if c:IsA("GuiObject") then
                            c:Destroy()
                        end
                    end
                    local q = input.Text:lower():match("^%s*(.-)%s*$")
                    local n = 0
                    for _, e in ipairs(NextUI._index) do
                        if
                            e.ctx.win == win
                            and e.frame.Parent
                            and e.visible ~= false
                            and context.isControlVisible(e.frame)
                        then
                            local key = favKey(e)
                            local fav = NextUI.Favorites[key] == true
                            local hay = (e.title .. " " .. tostring(e.desc or "")):lower()
                            local match = (q == "" and fav) or (q ~= "" and hay:find(q, 1, true) ~= nil)
                            if match and n < 60 then
                                n = n + 1
                                local b = New("TextButton", {
                                    Size = UDim2.new(1, 0, 0, 40),
                                    BackgroundColor3 = "$Element",
                                    AutoButtonColor = false,
                                    Text = "",
                                    ZIndex = 33,
                                    LayoutOrder = n,
                                    Parent = list,
                                }, { Corner(5), Stroke("Border", 0.3) })
                                Text(b, e.title, {
                                    Position = UDim2.fromOffset(12, 4),
                                    Size = UDim2.new(1, -50, 0, 18),
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    ZIndex = 34,
                                })
                                Text(b, TC(e.ctx.tabName) .. (e.ctx.section and (" > " .. TC(e.ctx.section)) or ""), {
                                    Position = UDim2.fromOffset(12, 22),
                                    Size = UDim2.new(1, -50, 0, 14),
                                    TextSize = 11,
                                    TextColor3 = "$Sub",
                                    TextTruncate = Enum.TextTruncate.AtEnd,
                                    ZIndex = 34,
                                })
                                local star = New("TextButton", {
                                    AnchorPoint = Vector2.new(1, 0.5),
                                    Position = UDim2.new(1, -6, 0.5, 0),
                                    Size = UDim2.fromOffset(28, 28),
                                    BackgroundTransparency = 1,
                                    Text = "",
                                    ZIndex = 35,
                                    Parent = b,
                                })
                                Icon(star, "star", 16, fav and "Accent" or "Sub", {
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    ZIndex = 36,
                                    ImageTransparency = fav and 0 or 0.4,
                                })
                                star.MouseButton1Click:Connect(function()
                                    NextUI:ToggleFavorite(key)
                                    rebuild()
                                end)
                                b.MouseButton1Click:Connect(function()
                                    jumpTo(e)
                                end)
                            end
                        end
                    end
                    if n == 0 then
                        Text(
                            list,
                            q == ""
                                    and NextUI:Message(
                                        "ui.noFavorites",
                                        "No favorites yet. Search above and click the star to add one."
                                    )
                                or NextUI:Message("ui.noResults", "No results"),
                            {
                                Size = UDim2.new(1, 0, 0, 40),
                                TextWrapped = true,
                                TextColor3 = "$Sub",
                                TextSize = 12,
                                ZIndex = 33,
                            }
                        )
                    end
                end
                local disconnect = NextUI:On("LocalizationChanged", rebuild)
                context.connect(pop.Destroying, disconnect)
                context.connect(pop.Destroying, NextUI:On("VisibilityChanged", rebuild))
                input:GetPropertyChangedSignal("Text"):Connect(rebuild)
                rebuild()
            end)
        end
        function win:OpenFavorites()
            openFavorites()
        end
    end
end
end

__modules["windows.popups.Host"] = function(require)
-- Propósito: Administra la apertura y cierre de popups de cabecera.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local main = scope.main
        local popup = {}
        local function closePicker()
            local ov = popup.overlay
            if not ov then
                return
            end
            popup.overlay = nil
            NextUI._glassPaint = nil
            local pop = ov:FindFirstChild("Popup")
            local sc = pop and pop:FindFirstChildOfClass("UIScale")
            if sc then
                Tween(sc, { Scale = 0.9 }, 0.1)
            end
            task.delay(0.1, function()
                ov:Destroy()
            end)
        end
        local function openPanel(width, build)
            if popup.overlay then
                closePicker()
                return
            end
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 30,
                Parent = main,
            })
            popup.overlay = ov
            ov.MouseButton1Click:Connect(closePicker)
            local pop = New("Frame", {
                Name = "Popup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -14, 0, 58),
                Size = UDim2.fromOffset(width, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = pop })
            Tween(sc, { Scale = 1 }, 0.14)
            build(pop)
        end

        local function switchRow(parent, iconName, label, order, get, click)
            local btn = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 0.6,
                AutoButtonColor = false,
                Text = "",
                ZIndex = 32,
                LayoutOrder = order,
                Parent = parent,
            }, { Corner(6) })
            Icon(
                btn,
                iconName,
                14,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
            )
            Text(btn, label, { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 33 })
            local on0 = get()
            local track = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(34, 18),
                BackgroundColor3 = on0 and T.Accent or T.Off,
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = btn,
            }, { Corner(9) })
            local knob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = on0 and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = track,
            }, { Corner(7) })
            btn.MouseButton1Click:Connect(click)
            return function()
                if not track.Parent then
                    return
                end
                local on = get()
                Tween(track, { BackgroundColor3 = on and T.Accent or T.Off })
                Tween(knob, { Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
            end
        end

        popup.close = closePicker
        popup.open = openPanel
        popup.switchRow = switchRow

        scope.popup = popup
    end
end
end

__modules["windows.popups.StyleSettings"] = function(require)
-- Propósito: Compone el panel nativo de estilos y atajos.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local Themes = context.Themes
    local ThemeOrder = context.ThemeOrder
    local New = context.New
    local Corner = context.Corner
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local win = scope.win
        local popup = scope.popup
        local openPanel, switchRow = popup.open, popup.switchRow
        local function openSettings()
            openPanel(350, function(pop)
                local title = Text(pop, NextUI:Message("ui.settingsTitle", "Settings"), {
                    Size = UDim2.new(1, 0, 0, 24),
                    Font = T.FontBold,
                    TextSize = 12,
                    TextColor3 = "$Sub",
                    ZIndex = 32,
                })
                Pad(8, 0, 0, 0).Parent = title
                local grid = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    ZIndex = 32,
                    Parent = pop,
                }, {
                    New("UIGridLayout", {
                        CellSize = UDim2.new(0.5, -2, 0, 34),
                        CellPadding = UDim2.fromOffset(4, 4),
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }),
                })
                local items, slot = {}, 0
                for _, name in ipairs(ThemeOrder) do
                    local th = Themes[name]
                    if th then
                        slot = slot + 1
                        local item = New("TextButton", {
                            BackgroundColor3 = "$Hover",
                            BackgroundTransparency = NextUI.ThemeName == name and 0.35 or 1,
                            AutoButtonColor = false,
                            Text = "",
                            ZIndex = 32,
                            LayoutOrder = slot,
                            Parent = grid,
                        }, { Corner(6) })
                        local chips = New("Frame", {
                            AnchorPoint = Vector2.new(0, 0.5),
                            Position = UDim2.new(0, 10, 0.5, 0),
                            Size = UDim2.fromOffset(36, 16),
                            BackgroundTransparency = 1,
                            ZIndex = 33,
                            Parent = item,
                        }, {
                            New("UIListLayout", {
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 2),
                                SortOrder = Enum.SortOrder.LayoutOrder,
                            }),
                        })
                        for _, c in ipairs({ th.Window, th.Hover, th.Accent }) do
                            New("Frame", {
                                Size = UDim2.fromOffset(10, 16),
                                BackgroundColor3 = c,
                                BorderSizePixel = 0,
                                ZIndex = 33,
                                Parent = chips,
                            }, {
                                Corner(3),
                                New("UIStroke", { Color = th.Border, Thickness = 1 }),
                            })
                        end
                        Text(
                            item,
                            NextUI:Message("ui.themeNames." .. name, name),
                            { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -86, 1, 0), ZIndex = 33 }
                        )
                        local check = Icon(item, "check", 14, "Accent", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -10, 0.5, 0),
                            ZIndex = 33,
                            ImageTransparency = NextUI.ThemeName == name and 0 or 1,
                        })
                        items[name] = { btn = item, check = check }
                        item.MouseEnter:Connect(function()
                            if NextUI.ThemeName ~= name then
                                Tween(item, { BackgroundTransparency = 0.6 })
                            end
                        end)
                        item.MouseLeave:Connect(function()
                            if NextUI.ThemeName ~= name then
                                Tween(item, { BackgroundTransparency = 1 })
                            end
                        end)
                        item.MouseButton1Click:Connect(function()
                            NextUI:SetTheme(name)
                        end)
                    end
                end

                NextUI:_CustomPanel(pop.Parent, nil, items)

                local function paintThemes()
                    for name, it in pairs(items) do
                        local on = NextUI.ThemeName == name
                        Tween(it.btn, { BackgroundTransparency = on and 0.35 or 1 })
                        Tween(it.check, { ImageTransparency = on and 0 or 1 })
                    end
                end

                local paintAll
                local pGlass = switchRow(pop, "layers-intersect", NextUI:Message("ui.glass", "Glass"), 2, function()
                    return NextUI._glassEnabled
                end, function()
                    NextUI:SetGlass(not NextUI._glassEnabled)
                end)
                local pBlur = switchRow(pop, "droplet", NextUI:Message("ui.glassBlur", "Glass Blur"), 3, function()
                    return NextUI.GlassBlur ~= false
                end, function()
                    NextUI:SetGlassBlur(not (NextUI.GlassBlur ~= false))
                    paintAll()
                end)
                local pKeys = switchRow(pop, "keyboard", NextUI:Message("ui.keybindList", "Keybind List"), 4, function()
                    local k = NextUI.KeybindList
                    return k ~= nil and not k._dead and k.Visible
                end, function()
                    local k = NextUI.KeybindList
                    if k and not k._dead then
                        k:Toggle()
                    else
                        NextUI:CreateKeybindList()
                    end
                    paintAll()
                end)
                paintAll = function()
                    paintThemes()
                    pGlass()
                    pBlur()
                    pKeys()
                end
                NextUI._glassPaint = paintAll

                local dc = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 34),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.82,
                    AutoButtonColor = false,
                    Text = "",
                    ZIndex = 32,
                    LayoutOrder = 5,
                    Parent = pop,
                }, {
                    Corner(6),
                    New(
                        "UIStroke",
                        { Color = "$Accent", Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
                    ),
                })
                Icon(
                    dc,
                    "brand-discord",
                    14,
                    "Accent",
                    { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
                )
                Text(dc, NextUI:Message("ui.copyDiscordInvite", "Copy Discord Invite"), {
                    Position = UDim2.fromOffset(36, 0),
                    Size = UDim2.new(1, -48, 1, 0),
                    TextColor3 = "$Accent",
                    ZIndex = 33,
                })
                dc.MouseButton1Click:Connect(function()
                    local copy = setclipboard or toclipboard
                    if copy then
                        pcall(copy, "https://discord.gg/vzQ67zmmm")
                        NextUI:Success(
                            NextUI:Localize("copied", "Copied"),
                            NextUI:Localize("discordInviteCopied", "Discord invite copied to the clipboard.")
                        )
                    else
                        NextUI:Warning(
                            NextUI:Localize("notSupported", "Not supported"),
                            NextUI:Localize("noSetclipboard", "Your executor does not provide setclipboard.")
                        )
                    end
                end)
            end)
        end
        function win:OpenStyleSettings()
            openSettings()
        end
    end
end
end

__modules["windows.popups.ThemePicker"] = function(require)
-- Propósito: Compone el selector de temas y el control de vidrio.
return function(context)
    local NextUI = context.NextUI
    local T = context.T
    local Themes = context.Themes
    local ThemeOrder = context.ThemeOrder
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local main = scope.main
        local popup = scope.popup
        local closePicker = popup.close
        local function openPicker()
            if popup.overlay then
                closePicker()
                return
            end
            local ov = New("TextButton", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 30,
                Parent = main,
            })
            popup.overlay = ov
            ov.MouseButton1Click:Connect(closePicker)
            local pop = New("Frame", {
                Name = "Popup",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -14, 0, 58),
                Size = UDim2.fromOffset(350, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = "$Card",
                GlassKey = "Popup",
                ZIndex = 31,
                Parent = ov,
            }, { Corner(8), Stroke("Border", 0), Pad(6, 6, 6, 6), List(2) })
            local sc = New("UIScale", { Scale = 0.9, Parent = pop })
            Tween(sc, { Scale = 1 }, 0.14)
            local title = Text(
                pop,
                NextUI:Message("ui.themeTitle", "Theme"),
                { Size = UDim2.new(1, 0, 0, 24), Font = T.FontBold, TextSize = 12, TextColor3 = "$Sub", ZIndex = 32 }
            )
            Pad(8, 0, 0, 0).Parent = title
            local grid = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                ZIndex = 32,
                Parent = pop,
            }, {
                New("UIGridLayout", {
                    CellSize = UDim2.new(0.5, -2, 0, 34),
                    CellPadding = UDim2.fromOffset(4, 4),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })
            local slot = 0
            for _, name in ipairs(ThemeOrder) do
                local th = Themes[name]
                if th then
                    local active = NextUI.ThemeName == name
                    slot = slot + 1
                    local item = New("TextButton", {
                        BackgroundColor3 = "$Hover",
                        BackgroundTransparency = active and 0.35 or 1,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 32,
                        LayoutOrder = slot,
                        Parent = grid,
                    }, { Corner(6) })
                    local chips = New("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new(0, 10, 0.5, 0),
                        Size = UDim2.fromOffset(36, 16),
                        BackgroundTransparency = 1,
                        ZIndex = 33,
                        Parent = item,
                    }, {
                        New("UIListLayout", {
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 2),
                            SortOrder = Enum.SortOrder.LayoutOrder,
                        }),
                    })
                    for _, c in ipairs({ th.Window, th.Hover, th.Accent }) do
                        New("Frame", {
                            Size = UDim2.fromOffset(10, 16),
                            BackgroundColor3 = c,
                            BorderSizePixel = 0,
                            ZIndex = 33,
                            Parent = chips,
                        }, { Corner(3), New("UIStroke", { Color = th.Border, Thickness = 1 }) })
                    end
                    Text(
                        item,
                        NextUI:Message("ui.themeNames." .. name, name),
                        { Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -86, 1, 0), ZIndex = 33 }
                    )
                    if active then
                        Icon(
                            item,
                            "check",
                            14,
                            "Accent",
                            { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 33 }
                        )
                    end
                    item.MouseEnter:Connect(function()
                        if not active then
                            Tween(item, { BackgroundTransparency = 0.6 })
                        end
                    end)
                    item.MouseLeave:Connect(function()
                        if not active then
                            Tween(item, { BackgroundTransparency = 1 })
                        end
                    end)
                    item.MouseButton1Click:Connect(function()
                        NextUI:SetTheme(name)
                        closePicker()
                    end)
                end
            end

            NextUI:_CustomPanel(ov, closePicker, {})

            local glassRow = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 0.6,
                AutoButtonColor = false,
                Text = "",
                ZIndex = 32,
                LayoutOrder = 2,
                Parent = pop,
            }, { Corner(6) })
            Icon(
                glassRow,
                "layers-intersect",
                14,
                "Accent",
                { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 33 }
            )
            Text(
                glassRow,
                NextUI:Message("ui.glass", "Glass"),
                { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 33 }
            )
            local gTrack = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(34, 18),
                BackgroundColor3 = NextUI._glassEnabled and T.Accent or T.Off,
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = glassRow,
            }, { Corner(9) })
            local gKnob = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = NextUI._glassEnabled and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = gTrack,
            }, { Corner(7) })
            NextUI._glassPaint = function()
                if not gTrack.Parent then
                    return
                end
                Tween(gTrack, { BackgroundColor3 = NextUI._glassEnabled and T.Accent or T.Off })
                Tween(
                    gKnob,
                    { Position = NextUI._glassEnabled and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }
                )
            end
            glassRow.MouseButton1Click:Connect(function()
                NextUI:SetGlass(not NextUI._glassEnabled)
            end)
        end

        scope.openPicker = openPicker
    end
end
end

__modules["windows.Search"] = function(require)
-- Propósito: Administra búsqueda global, resultados y navegación por teclado.
return function(context)
    local foldSearchText = require("localization.SearchText")
    local UIS = context.UIS
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local uiScaleOf = context.uiScaleOf
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    local connect = context.connect
    local inside = context.inside
    local Scroller = context.Scroller
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local header = scope.header
        local content = scope.content
        local searchW = scope.searchW
        if o.Search ~= false then
            local boxStroke = Stroke("Border", 0.3)
            local collapsedW = 30
            local expanded, hovering = false, false
            local box = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, o.ThemePicker ~= false and -114 or -82, 0.5, 0),
                Size = UDim2.fromOffset(collapsedW, 30),
                BackgroundColor3 = "$Element",
                ClipsDescendants = true,
                Active = true,
                Parent = header,
            }, { Corner(6), boxStroke })
            Icon(box, "search", 14, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
            local searchBox = New("TextBox", {
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(0, 0, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                PlaceholderText = "",
                PlaceholderColor3 = "$Sub",
                Font = T.Font,
                TextSize = 12,
                TextColor3 = "$Text",
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                ClipsDescendants = true,
                Parent = box,
            })
            local clear = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -6, 0.5, 0),
                Size = UDim2.fromOffset(20, 20),
                BackgroundColor3 = "$Hover",
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Visible = false,
                ZIndex = 2,
                Parent = box,
            }, { Corner(5) })
            local clearIc = Icon(
                clear,
                "x",
                12,
                "Sub",
                { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }
            )
            if not clearIc.Visible then
                Text(clear, "x", {
                    Size = UDim2.fromScale(1, 1),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextColor3 = "$Sub",
                    ZIndex = 3,
                })
            end
            clear.MouseEnter:Connect(function()
                Tween(clear, { BackgroundTransparency = 0 })
            end)
            clear.MouseLeave:Connect(function()
                Tween(clear, { BackgroundTransparency = 1 })
            end)
            local hint = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = "$Card",
                ZIndex = 2,
                Parent = box,
            }, { Corner(4), Stroke("Border", 0.2) })
            Text(hint, "/", {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextSize = 11,
                TextColor3 = "$Sub",
                Font = T.FontBold,
                ZIndex = 3,
            })
            local function updateAux()
                expanded = hovering or searchBox:IsFocused() or searchBox.Text ~= ""
                local width = scope.fitHeaderSearchWidth(expanded and math.max(collapsedW, searchW) or collapsedW)
                scope.setHeaderSearchWidth(width)
                if box.Size.X.Offset ~= width then
                    Tween(box, { Size = UDim2.fromOffset(width, 30) }, 0.22)
                end
                searchBox.Size = UDim2.new(0, math.max(0, width - 58), 1, 0)
                searchBox.Visible = expanded
                searchBox.PlaceholderText = expanded and NextUI:Localize("searchPlaceholder", "Search...") or ""
                clear.Visible = expanded and searchBox.Text ~= ""
                hint.Visible = expanded and searchBox.Text == "" and not searchBox:IsFocused()
            end
            updateAux()
            connect(header:GetPropertyChangedSignal("AbsoluteSize"), updateAux)
            local disconnectLocalization = NextUI:On("LocalizationChanged", updateAux)
            connect(main.Destroying, disconnectLocalization)
            box.InputBegan:Connect(function(input)
                if
                    input.UserInputType == Enum.UserInputType.Touch
                    or input.UserInputType == Enum.UserInputType.MouseButton1
                then
                    if win.Visible and not win._intro and not searchBox:IsFocused() then
                        searchBox:CaptureFocus()
                    end
                end
            end)

            connect(UIS.InputChanged, function(i)
                if i.UserInputType ~= Enum.UserInputType.MouseMovement then
                    return
                end
                local over = win.Visible and inside(box, Vector2.new(i.Position.X, i.Position.Y)) or false
                if over ~= hovering then
                    hovering = over
                    updateAux()
                end
            end)

            local results = New("ScrollingFrame", {
                Name = "SearchResults",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = "$Panel",
                GlassKey = "Popup",
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 10,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = content,
            }, { List(6), Pad(20, 18, 20, 20) })
            Scroller(results, true)

            local function flash(frame)
                local fl = New("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = "$Accent",
                    BackgroundTransparency = 0.7,
                    BorderSizePixel = 0,
                    ZIndex = 3,
                    Parent = frame,
                }, { Corner(5) })
                Tween(fl, { BackgroundTransparency = 1 }, 0.9)
                task.delay(0.95, function()
                    fl:Destroy()
                end)
            end

            local function jump(e)
                local page = e.ctx.tab._page
                if not page or not e.frame.Parent then
                    return
                end
                local y = (e.frame.AbsolutePosition.Y - page.AbsolutePosition.Y) / uiScaleOf(main)
                    + page.CanvasPosition.Y
                    - 24
                page.CanvasPosition = Vector2.new(0, math.max(0, y))
                flash(e.frame)
            end

            local function esc(s)
                return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
            end
            local function hl(text, q)
                text = tostring(text)
                local low, out, pos = foldSearchText(text), {}, 1
                local col = "#" .. T.Accent:ToHex()
                while true do
                    local a, b = low:find(q, pos, true)
                    if not a then
                        break
                    end
                    table.insert(out, esc(text:sub(pos, a - 1)))
                    table.insert(out, '<font color="' .. col .. '"><b>' .. esc(text:sub(a, b)) .. "</b></font>")
                    pos = b + 1
                end
                table.insert(out, esc(text:sub(pos)))
                return table.concat(out)
            end

            local rows, selIdx = {}, 0
            local function setSel(i, scrollTo)
                selIdx = i
                for n, r in ipairs(rows) do
                    local on = n == i
                    Tween(r.btn, { BackgroundColor3 = on and T.Hover or T.Element }, 0.08)
                    Tween(r.bar, { BackgroundTransparency = on and 0 or 0.6 }, 0.08)
                end
                if scrollTo and rows[i] then
                    local k = uiScaleOf(main)
                    local top = (rows[i].btn.AbsolutePosition.Y - results.AbsolutePosition.Y) / k
                    local vh = results.AbsoluteWindowSize.Y / k
                    if top < 8 then
                        results.CanvasPosition = Vector2.new(0, math.max(0, results.CanvasPosition.Y + top - 8))
                    elseif top + 46 > vh - 8 then
                        results.CanvasPosition = Vector2.new(0, results.CanvasPosition.Y + top + 46 - vh + 8)
                    end
                end
            end

            local function go(e)
                if not e.frame.Parent or not context.isControlVisible(e.frame) then
                    return
                end
                searchBox:ReleaseFocus()
                searchBox.Text = ""
                e.ctx.tab:Select()
                local changed = e.ctx.reveal and e.ctx.reveal()
                task.delay(changed and 0.28 or 0.08, function()
                    jump(e)
                end)
            end

            local function refresh()
                for _, c in ipairs(results:GetChildren()) do
                    if c:IsA("GuiObject") then
                        c:Destroy()
                    end
                end
                rows, selIdx = {}, 0
                local raw = searchBox.Text or ""
                local q = foldSearchText(raw):match("^%s*(.-)%s*$")
                results.Visible = q ~= ""
                content:SetAttribute("Covered", results.Visible)
                if q == "" then
                    return
                end
                NextUI._toggleDrop(nil)
                local n = 0
                for _, e in ipairs(NextUI._index) do
                    if
                        e.ctx.win == win
                        and e.frame.Parent
                        and e.visible ~= false
                        and context.isControlVisible(e.frame)
                    then
                        local hay = foldSearchText(e.title .. " " .. tostring(e.desc or ""))
                        if hay:find(q, 1, true) then
                            n = n + 1
                            local idx = n
                            local b = New("TextButton", {
                                Size = UDim2.new(1, 0, 0, 46),
                                BackgroundColor3 = "$Element",
                                AutoButtonColor = false,
                                Text = "",
                                LayoutOrder = n,
                                Parent = results,
                            }, { Corner(5), Stroke("Border", 0.3) })
                            local bar = New("Frame", {
                                AnchorPoint = Vector2.new(0, 0.5),
                                Position = UDim2.new(0, 0, 0.5, 0),
                                Size = UDim2.fromOffset(3, 24),
                                BackgroundColor3 = "$Accent",
                                BackgroundTransparency = 0.6,
                                BorderSizePixel = 0,
                                Parent = b,
                            }, { Corner(2) })
                            Text(b, hl(e.title, q), {
                                Position = UDim2.fromOffset(14, 5),
                                Size = UDim2.new(1, -28, 0, 18),
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                RichText = true,
                            })
                            local path = TC(e.ctx.tabName) .. (e.ctx.section and (" > " .. TC(e.ctx.section)) or "")
                            local descHit = e.desc and foldSearchText(e.desc):find(q, 1, true)
                            Text(b, esc(path) .. (descHit and ("  -  " .. hl(e.desc, q)) or ""), {
                                Position = UDim2.fromOffset(14, 25),
                                Size = UDim2.new(1, -28, 0, 14),
                                TextSize = 11,
                                TextColor3 = "$Sub",
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                RichText = true,
                            })
                            rows[n] = { btn = b, bar = bar, entry = e }
                            b.MouseEnter:Connect(function()
                                setSel(idx)
                            end)
                            b.MouseButton1Click:Connect(function()
                                go(e)
                            end)
                            if n >= 50 then
                                break
                            end
                        end
                    end
                end
                if n == 0 then
                    Text(results, NextUI:Message("ui.searchNoResults", 'No results for "{query}"', { query = raw }), {
                        Size = UDim2.new(1, 0, 0, 30),
                        TextColor3 = "$Sub",
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    })
                else
                    setSel(1)
                end
            end

            local disconnectResults = NextUI:On("LocalizationChanged", refresh)
            connect(searchBox.Destroying, disconnectResults)
            connect(
                searchBox.Destroying,
                NextUI:On("VisibilityChanged", function()
                    if results.Visible then
                        refresh()
                    end
                end)
            )
            local swallowUntil = 0
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if os.clock() < swallowUntil and searchBox.Text == "/" then
                    swallowUntil = 0
                    searchBox.Text = ""
                    return
                end
                updateAux()
                refresh()
            end)
            searchBox.Focused:Connect(function()
                Tween(boxStroke, { Color = T.Accent, Transparency = 0 })
                updateAux()
            end)
            searchBox.FocusLost:Connect(function(enter, input)
                Tween(boxStroke, { Color = T.Border, Transparency = 0.3 })
                updateAux()
                if enter then
                    if results.Visible and rows[selIdx] then
                        go(rows[selIdx].entry)
                    end
                elseif input and input.KeyCode == Enum.KeyCode.Escape then
                    searchBox.Text = ""
                end
            end)
            clear.MouseButton1Click:Connect(function()
                searchBox.Text = ""
                searchBox:CaptureFocus()
            end)

            connect(UIS.InputBegan, function(i, gp)
                if not win.Visible or win._intro then
                    return
                end
                if searchBox:IsFocused() then
                    if #rows > 0 then
                        if i.KeyCode == Enum.KeyCode.Down then
                            setSel(math.min(#rows, selIdx + 1), true)
                        elseif i.KeyCode == Enum.KeyCode.Up then
                            setSel(math.max(1, selIdx - 1), true)
                        end
                    end
                    return
                end
                if
                    i.KeyCode == Enum.KeyCode.Slash
                    and not gp
                    and not UIS:GetFocusedTextBox()
                    and not NextUI._listening
                then
                    swallowUntil = os.clock() + 0.25
                    searchBox:CaptureFocus()
                end
            end)
            win._clearSearch = function()
                if searchBox.Text ~= "" then
                    searchBox.Text = ""
                end
            end
            win.FocusSearch = function()
                searchBox:CaptureFocus()
            end
        end
    end
end
end

__modules["windows.Sidebar"] = function(require)
-- Propósito: Construye la barra lateral y administra su colapso.
return function(context)
    local TC = context.TC
    local T = context.T
    local textWidth = context.textWidth
    local imageSrc = context.imageSrc
    local INTRO_ICON = context.INTRO_ICON
    local New = context.New
    local Corner = context.Corner
    local GlassLayer = context.GlassLayer
    local List = context.List
    local Pad = context.Pad
    local Tween = context.Tween
    local Text = context.Text
    local loadIcon = context.loadIcon
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local tabW = o.TabWidth or 200
        local fullW, miniW = tabW, o.CollapsedWidth or 60
        local collapsed = false
        local collapseHooks = {}
        local setCollapsed
        local sidebar = New("Frame", {
            Size = UDim2.new(0, tabW, 1, -24),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = main,
        }, { Corner(8) })
        GlassLayer(sidebar, "Side", {
            { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 12, 1, 0) },
            { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 12) },
        })
        New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 12, 1, 0),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = sidebar,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundColor3 = "$Side",
            GlassKey = "Hide",
            BorderSizePixel = 0,
            Parent = sidebar,
        })
        New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundColor3 = "$Border",
            BorderSizePixel = 0,
            Parent = sidebar,
        })
        local logoClip = New("Frame", {
            Size = UDim2.new(1, 0, 0, 64),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Parent = sidebar,
        })
        local logo = New("Frame", {
            Size = UDim2.new(1, 12, 1, 0),
            BackgroundColor3 = "$Accent",
            BorderSizePixel = 0,
            Parent = logoClip,
        }, {
            Corner(8),
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.78),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }),
        })
        local logoText = Text(logoClip, TC(o.Title or o.Name or "NextUI"), {
            Position = UDim2.fromOffset(18, 0),
            Size = UDim2.new(1, -18, 1, 0),
            Font = o.LogoFont or T.FontBold,
            TextSize = 22,
            TextColor3 = "$Accent",
        })
        New("UIStroke", { Color = "$Accent", Transparency = 0.8, Thickness = 1, Parent = logoText })
        local logoFull = TC(o.Title or o.Name or "NextUI")
        local versionLabel
        if o.Version ~= nil and o.Version ~= false then
            local version = "v" .. tostring(o.Version):gsub("^v", "")
            local versionWidth = math.ceil(textWidth(version, context.fs(12), T.Font))
            local titleWidth = math.min(
                math.ceil(textWidth(logoFull, context.fs(22), o.LogoFont or T.FontBold)),
                math.max(0, fullW - versionWidth - 38)
            )
            logoText.Size = UDim2.fromOffset(titleWidth, 64)
            logoText.TextTruncate = Enum.TextTruncate.AtEnd
            versionLabel = Text(logoClip, version, {
                Name = "BrandVersion",
                Position = UDim2.fromOffset(18 + titleWidth + 8, 0),
                Size = UDim2.new(1, -(18 + titleWidth + 8 + 8), 1, 0),
                TextSize = 12,
                TextColor3 = "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
        end
        local logoSource = o.Logo
        if logoSource == nil then
            logoSource = INTRO_ICON
        end
        local localLogo = type(logoSource) == "string" and not logoSource:match("^https?://")
        local initialLogo = localLogo and imageSrc(logoSource) or ""
        local logoImg = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(36, 36),
            Name = "BrandLogo",
            Image = initialLogo,
            ImageColor3 = o.Logo and "$Accent" or Color3.new(1, 1, 1),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Visible = false,
            Parent = logoClip,
        })
        local logoImgOk = initialLogo ~= ""
        local function applyLogo()
            local showImg = collapsed and logoImgOk
            logoImg.Visible = showImg
            logoText.Visible = not showImg
        end
        task.spawn(function()
            if logoSource == false then
                return
            end
            logoImgOk = loadIcon(logoImg, logoSource)
            applyLogo()
        end)

        local side = New("ScrollingFrame", {
            Position = UDim2.fromOffset(0, 70),
            Size = UDim2.new(1, 0, 1, -70),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Parent = sidebar,
        }, { List(4), Pad(12, 6, 12, 12) })
        setCollapsed = function(v, instant)
            -- Nota: La cabecera y el contenido se componen después de la barra lateral.
            local header, content = scope.header, scope.content
            collapsed = v and true or false
            local w = collapsed and miniW or fullW
            local t = instant and 0 or 0.2
            Tween(sidebar, { Size = UDim2.new(0, w, 1, -24) }, t)
            Tween(header, { Position = UDim2.fromOffset(w + 1, 0), Size = UDim2.new(1, -(w + 1), 0, 60) }, t)
            Tween(content, { Position = UDim2.fromOffset(w + 1, 60), Size = UDim2.new(1, -(w + 1), 1, -84) }, t)
            if collapsed then
                logoText.Text = logoFull:match("^" .. utf8.charpattern) or "N"
                logoText.TextXAlignment = Enum.TextXAlignment.Center
                logoText.Position = UDim2.fromOffset(0, 0)
                logoText.Size = UDim2.fromScale(1, 1)
            else
                logoText.Text = logoFull
                logoText.TextXAlignment = Enum.TextXAlignment.Left
                logoText.Position = UDim2.fromOffset(18, 0)
                logoText.Size = UDim2.new(1, -18, 1, 0)
            end
            if versionLabel then
                versionLabel.Visible = not collapsed
            end
            if versionLabel and not collapsed then
                logoText.Size = UDim2.fromOffset(math.max(0, versionLabel.Position.X.Offset - 26), 64)
            end
            applyLogo()
            for _, fn in ipairs(collapseHooks) do
                fn(collapsed)
            end
        end
        function win:SetSidebar(v)
            setCollapsed(v)
        end
        function win:ToggleSidebar()
            setCollapsed(not collapsed)
        end
        function win:IsSidebarCollapsed()
            return collapsed
        end

        local function isCollapsed()
            return collapsed
        end

        scope.tabW = tabW
        scope.collapseHooks = collapseHooks
        scope.setCollapsed = setCollapsed
        scope.isCollapsed = isCollapsed
        scope.sidebar = sidebar
        scope.logo = logo
        scope.side = side
    end
end
end

__modules["windows.Stars"] = function(require)
-- Propósito: Anima el fondo de estrellas y expone su estado.
return function(context)
    local RunService = context.RunService
    local uiScaleOf = context.uiScaleOf
    local New = context.New
    local Corner = context.Corner
    local connect = context.connect
    return function(scope)
        local o = scope.o
        local win = scope.win
        local main = scope.main
        local content = scope.content
        local starsOn = o.Stars ~= false
        local starLayer = New("Frame", {
            Name = "Stars",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Active = false,
            Visible = starsOn,
            Parent = content,
        })
        local stars = {}
        for i = 1, math.max(1, math.floor(o.StarCount or 3)) do
            local f = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(80, 2),
                BackgroundColor3 = o.StarColor or "$Accent",
                BorderSizePixel = 0,
                BackgroundTransparency = 1,
                Visible = false,
                Parent = starLayer,
            }, {
                Corner(1),
                New("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(1, 0),
                    }),
                }),
            })
            stars[i] = { frame = f, wait = 2 + math.random() * 4 + i, active = false }
        end

        local function spawnStar(st)
            local sc = uiScaleOf(main)
            local w, h = content.AbsoluteSize.X / sc, content.AbsoluteSize.Y / sc
            if w < 10 or h < 10 then
                st.wait = 0.5
                return
            end
            local ang = math.rad(math.random(22, 52))
            local len = math.random(70, 130)
            local x, y
            if math.random() < 0.7 then
                x, y = math.random() * w * 1.1 - w * 0.1, -len * 0.5
            else
                x, y = -len * 0.5, math.random() * h * 0.6
            end
            st.dx, st.dy = math.cos(ang), math.sin(ang)
            st.x, st.y, st.dist, st.speed = x, y, 0, math.random(420, 700)
            st.total = math.min((w + len - x) / st.dx, (h + len - y) / st.dy)
            st.frame.Size = UDim2.fromOffset(len, 2)
            st.frame.Rotation = math.deg(ang)
            st.frame.BackgroundTransparency = 1
            st.frame.Position = UDim2.fromOffset(x, y)
            st.frame.Visible = true
            st.active = true
        end

        connect(RunService.RenderStepped, function(dt)
            if not starsOn or not main.Visible then
                return
            end
            dt = math.min(dt, 0.05)
            for _, st in ipairs(stars) do
                if st.active then
                    st.dist = st.dist + st.speed * dt
                    local p = st.dist / st.total
                    if p >= 1 then
                        st.active = false
                        st.frame.Visible = false
                        st.wait = 4 + math.random() * 7
                    else
                        st.frame.Position = UDim2.fromOffset(st.x + st.dx * st.dist, st.y + st.dy * st.dist)
                        st.frame.BackgroundTransparency = 1 - math.min(1, p * 8, (1 - p) * 5) * 0.9
                    end
                else
                    st.wait = st.wait - dt
                    if st.wait <= 0 then
                        spawnStar(st)
                    end
                end
            end
        end)
        function win:SetStars(v)
            starsOn = v and true or false
            starLayer.Visible = starsOn
            if not starsOn then
                for _, st in ipairs(stars) do
                    st.active = false
                    st.frame.Visible = false
                    st.wait = 0.5 + math.random() * 2
                end
            end
        end

        function win:GetStars()
            return starsOn
        end
    end
end
end

__modules["windows.Viewport"] = function(require)
-- Propósito: Ajusta la ventana al viewport y sus áreas seguras.
return function(context)
    local GuiService = context.GuiService
    local New = context.New
    local Corner = context.Corner
    local Stroke = context.Stroke
    local connect = context.connect
    return function(scope)
        local o = scope.o
        local gui = scope.gui
        local safeMargin = math.max(0, tonumber(o.SafeMargin) or 12)
        local viewport = New("Frame", { Name = "Viewport", BackgroundTransparency = 1, Parent = gui })
        local viewportScale = New("UIScale", { Parent = viewport })
        local function availableArea()
            local topLeft, bottomRight = Vector2.zero, Vector2.zero
            pcall(function()
                topLeft, bottomRight = GuiService:GetGuiInset()
            end)
            local resolution = gui.AbsoluteSize
            if resolution.X <= 0 or resolution.Y <= 0 then
                local camera = workspace.CurrentCamera
                resolution = camera and camera.ViewportSize or Vector2.new(1280, 720)
            end
            local origin = topLeft + Vector2.new(safeMargin, safeMargin)
            return origin,
                Vector2.new(
                    math.max(1, resolution.X - origin.X - bottomRight.X - safeMargin),
                    math.max(1, resolution.Y - origin.Y - bottomRight.Y - safeMargin)
                )
        end
        local size = o.Size or Vector2.new(820, 520)
        local main = New("Frame", {
            Size = UDim2.fromOffset(size.X, size.Y),
            Position = UDim2.new(0.5, -size.X / 2, 0.5, -size.Y / 2),
            BackgroundColor3 = "$Window",
            ClipsDescendants = false,
            Parent = viewport,
        }, { Corner(8), Stroke("Border", 0.1) })
        local scale = New("UIScale", { Parent = main })
        local function maxFit()
            local origin, available = availableArea()
            local factor = o.Responsive == false and 1
                or math.min(1, available.X / math.min(size.X, 460), available.Y / math.min(size.Y, 360))
            viewportScale.Scale = factor
            viewport.Position = UDim2.fromOffset(origin.X, origin.Y)
            viewport.Size = UDim2.fromOffset(available.X / factor, available.Y / factor)
            return Vector2.new(math.min(size.X, available.X / factor), math.min(size.Y, available.Y / factor))
        end
        local function clampMain()
            local bounds = viewport.AbsoluteSize / viewportScale.Scale
            local current = main.Position
            local x = current.X.Scale * bounds.X + current.X.Offset
            local y = current.Y.Scale * bounds.Y + current.Y.Offset
            main.Position = UDim2.fromOffset(
                math.clamp(x, 0, math.max(0, bounds.X - main.Size.X.Offset)),
                math.clamp(y, 0, math.max(0, bounds.Y - main.Size.Y.Offset))
            )
        end
        local startFit = maxFit()
        main.Size = UDim2.fromOffset(startFit.X, startFit.Y)
        main.Position = UDim2.new(0.5, -startFit.X / 2, 0.5, -startFit.Y / 2)
        connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
            local fit = maxFit()
            local current = main.Size
            main.Size = o.Resizable == false and UDim2.fromOffset(fit.X, fit.Y)
                or UDim2.fromOffset(math.min(current.X.Offset, fit.X), math.min(current.Y.Offset, fit.Y))
            clampMain()
        end)
        local function snapMain()
            if scale.Scale ~= 1 then
                return
            end
            local a = main.AbsolutePosition
            local dx, dy = math.floor(a.X + 0.5) - a.X, math.floor(a.Y + 0.5) - a.Y
            if math.abs(dx) < 0.01 and math.abs(dy) < 0.01 then
                return
            end
            local p = main.Position
            main.Position = UDim2.new(
                p.X.Scale,
                p.X.Offset + dx / viewportScale.Scale,
                p.Y.Scale,
                p.Y.Offset + dy / viewportScale.Scale
            )
        end

        scope.size = size
        scope.main = main
        scope.scale = scale
        scope.viewportScale = viewportScale
        scope.startFit = startFit
        scope.maxFit = maxFit
        scope.clampMain = clampMain
        scope.snapMain = snapMain
    end
end
end

__modules["windows.Visibility"] = function(require)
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
end

local __cache = {}

local function require(name)

    if __cache[name] ~= nil then return __cache[name] end

    local factory = __modules[name]

    if type(factory) ~= "function" then error("Unknown module: " .. tostring(name), 2) end

    local result = factory(require)

    __cache[name] = result

    return result

end

return require("nextui")
