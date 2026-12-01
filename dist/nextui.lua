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
            if g[1]:IsDescendantOf(game) then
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
            if l[1]:IsDescendantOf(game) then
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
            if inst:IsDescendantOf(game) then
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
            if not p[2] or p[2]:IsDescendantOf(game) then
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

__modules["assets.ImageLoader"] = function(require)
-- Propósito: Carga imágenes y resuelve alternativas de assets.
return function(context)
    local ContentProvider = context.ContentProvider
    local Cache = context.Cache
    local urlAsset = context.urlAsset
    local preloaded = context.preloaded
    local function imageSrc(v)
        if type(v) == "number" then
            return "rbxassetid://" .. v
        end
        if type(v) ~= "string" or v == "" then
            return ""
        end
        if v:match("^%d+$") then
            return "rbxassetid://" .. v
        end
        return v
    end

    local function loadIcon(icon, id)
        if type(id) == "string" and id:match("^https?://") then
            local a, why = urlAsset(id)
            if not a then
                warn("[NextUI] Image link failed (" .. id .. "): " .. tostring(why))
                icon.Image = ""
                return false
            end
            icon.Image = a
            local done = false
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({ icon })
                end)
                done = true
            end)
            local waited = 0
            while not done and waited < 5 do
                task.wait(0.05)
                waited = waited + 0.05
            end
            Cache.release()
            return true
        end
        local num = (type(id) == "number" or tostring(id):match("^%d+$")) and tostring(id):match("%d+") or nil
        local candidates = { imageSrc(id) }
        if num then
            table.insert(candidates, "rbxthumb://type=Asset&id=" .. num .. "&w=420&h=420")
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
        local obj, selected = {}, nil
        local function paint(instant)
            local selectedIndex = valueIndexes[selected]
            if not selectedIndex then
                return
            end
            local position = UDim2.new((selectedIndex - 1) / #values, 0, 0, 0)
            if instant then
                slider.Position = position
            else
                Tween(slider, { Position = position }, 0.16)
            end
            for _, entry in ipairs(entries) do
                local active = entry.value == selected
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
                label.TextColor3 = entry.value == selected and T.Accent or T.Text
            end)
            button.MouseLeave:Connect(function()
                entry.hovered = false
                label.TextColor3 = entry.value == selected and T.Accent or T.Sub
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
        local h = hgt(o)
        local f = row(h)
        local _, setTitle = head(f, o, 126, h)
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

        local win = (self._ctx and self._ctx.win) or NextUI.Windows[#NextUI.Windows]
        local obj, sel, cur, items = {}, {}, nil, {}
        function obj:SetTitle(title)
            setTitle(title)
        end
        local popup, open = nil, false
        local ROW, MAXV = 28, 6

        local function useSearch()
            if o.Search ~= nil then
                return o.Search == true
            end
            return #values >= 8
        end
        local function popHeight(n, withSearch)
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
                local on = multi and sel[v] or (cur == v)
                Tween(it.btn, { BackgroundColor3 = on and T.Hover or T.Element })
                Tween(it.label, { TextColor3 = on and T.Accent or T.Text })
                Tween(it.mark, { ImageTransparency = on and 0 or 1 })
            end
            if multi then
                local r = result()
                shown.Text = #r > 0 and table.concat(r, ", ") or NextUI:Localize("none", "None")
            else
                shown.Text = cur and tostring(cur) or NextUI:Localize("none", "None")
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
        end
        local function choose(v)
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
            local popW = math.max(bw, 170)
            local popH = popHeight(#values, withSearch)
            local below = rel.Y + bh + 4
            local flip = below + popH > mainH - 28 and rel.Y - 4 - popH > 8
            local px = math.clamp(rel.X + bw, math.min(popW + 8, mainW - 8), mainW - 8)
            local py = flip and (rel.Y - 4) or below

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
                AnchorPoint = Vector2.new(1, flip and 1 or 0),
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
                GlassKey = "Popup",
                GroupTransparency = 1,
                ZIndex = 41,
                Parent = holder,
            }, { Corner(6), Stroke("Border", 0) })

            local searchBox
            if withSearch then
                local sbox = New("Frame", {
                    Position = UDim2.fromOffset(6, 6),
                    Size = UDim2.new(1, -12, 0, 28),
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
            local listY = 6 + (withSearch and 32 or 0)
            local list = New("ScrollingFrame", {
                Position = UDim2.fromOffset(6, listY),
                Size = UDim2.new(1, -12, 0, popH - listY - 6),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Parent = group,
            }, { List(2), Pad(0, 0, 8, 0) })
            Scroller(list)

            local newItems, order = {}, {}
            for idx, v in ipairs(values) do
                local b = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundColor3 = "$Element",
                    AutoButtonColor = false,
                    Text = "",
                    LayoutOrder = idx,
                    Parent = list,
                }, { Corner(4) })
                local lbl = Text(b, tostring(v), {
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -34, 1, 0),
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local mark = Icon(b, "check", 14, "Accent", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    ImageTransparency = 1,
                })
                local it = { btn = b, label = lbl, mark = mark, value = v }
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
                b.MouseButton1Click:Connect(function()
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
                for _, it in ipairs(order) do
                    local show = q == "" or tostring(it.value):lower():find(q, 1, true) ~= nil
                    it.btn.Visible = show
                    if show then
                        n = n + 1
                    end
                end
                empty.Visible = n == 0
                list.CanvasPosition = Vector2.zero
                local newH = popHeight(n, withSearch)
                Tween(holder, { Size = UDim2.fromOffset(popW, newH) }, 0.12)
                Tween(list, { Size = UDim2.new(1, -12, 0, newH - listY - 6) }, 0.12)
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
            local d = h > 40
            local badge, bw = Badge(f, o.Badge)
            local label = Text(f, TC(o.Title or o.Name or ""), {
                Position = UDim2.fromOffset(0, d and 6 or 0),
                Size = UDim2.new(1, -(rpad + (bw and (bw + 6) or 0)), 0, d and 28 or 40),
                TextColor3 = static and T.Sub or "$Sub",
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local tipEntry = attachTip(label, TC(o.Title or o.Name or ""))
            attachBadge(label, badge, 0, 20)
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
                setVisible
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

return function(context)
    local nextUI = context.NextUI
    local New, Text, Icon = context.New, context.Text, context.Icon
    local Corner, Stroke = context.Corner, context.Stroke

    function context.self:AddInfoGrid(options)
        local fields = options.Fields
        assert(type(fields) == "table" and #fields > 0, "InfoGrid requires fields")
        local ids = {}
        for _, field in ipairs(fields) do
            assert(type(field.Id) == "string" and not ids[field.Id], "InfoGrid requires unique field IDs")
            ids[field.Id] = true
        end
        local root = New("Frame", {
            Name = options.Name or "InfoGrid",
            Size = UDim2.new(1, 0, 0, 124),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = context.getParent(),
        })
        local alive, generation, busy, lastSource = true, 0, false, nil
        local connections, records, byId = {}, {}, {}
        local function card(name)
            return New("Frame", {
                Name = name,
                BackgroundColor3 = "$Element",
                BorderSizePixel = 0,
                Parent = root,
            }, { Corner(6), Stroke("Border", 0.3) })
        end
        local photo = card("ImageCard")
        local image = New("ImageLabel", {
            Name = "Image",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Image = "",
            Parent = photo,
        }, { Corner(6) })
        local placeholder = Icon(photo, options.PlaceholderIcon or "image", 32, "Sub", {
            Name = "Placeholder",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
        })
        local function updateImageState()
            placeholder.Visible = image.Image == "" or not image.IsLoaded
        end
        for _, field in ipairs(fields) do
            local frame = card(field.Id .. "Card")
            local iconBox = New("Frame", {
                Size = UDim2.fromOffset(32, 32),
                BackgroundColor3 = "$Hover",
                BorderSizePixel = 0,
                Parent = frame,
            }, { Corner(6) })
            Icon(iconBox, field.Icon or "info", 20, "Accent", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
            })
            local label = Text(frame, "", {
                Name = field.Id .. "Label",
                TextSize = 11,
                TextColor3 = "$Sub",
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
                RichText = false,
            })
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
        local function measure(label, width)
            local ok, bounds = pcall(function()
                return context.TextService:GetTextSize(
                    label.Text,
                    label.TextSize,
                    label.Font,
                    Vector2.new(width, 100000)
                )
            end)
            if ok then
                return math.max(label.TextSize, math.ceil(bounds.Y))
            end
            return math.max(1, math.ceil(context.textWidth(label.Text, label.TextSize, label.Font) / width))
                * label.TextSize
        end
        local function layout()
            if not alive or busy then
                return
            end
            busy = true
            local width = root.AbsoluteSize.X / math.max(context.uiScaleOf(root), 0.01)
            local geometry = InfoGridLayout.compute(width, #records)
            local textWidth = math.max(1, geometry.fieldWidth - 62)
            local height = 58
            for _, record in ipairs(records) do
                record.labelHeight = measure(record.label, textWidth)
                record.valueHeight = measure(record.value, textWidth)
                height = math.max(height, record.labelHeight + 4 + record.valueHeight + 20)
            end
            geometry = InfoGridLayout.compute(width, #records, height)
            photo.Position = UDim2.fromOffset(0, 0)
            photo.Size = UDim2.fromOffset(geometry.photoWidth, geometry.photoHeight)
            image.Size = UDim2.fromOffset(geometry.imageSize, geometry.imageSize)
            for index, record in ipairs(records) do
                record.frame.Position = UDim2.fromOffset(
                    geometry.gridX + ((index - 1) % geometry.columns) * (geometry.fieldWidth + geometry.gap),
                    geometry.gridY + math.floor((index - 1) / geometry.columns) * (height + geometry.gap)
                )
                record.frame.Size = UDim2.fromOffset(geometry.fieldWidth, height)
                record.icon.Position = UDim2.fromOffset(10, (height - 32) / 2)
                local y = (height - record.labelHeight - 4 - record.valueHeight) / 2
                record.label.Position = UDim2.fromOffset(52, y)
                record.label.Size = UDim2.fromOffset(textWidth, record.labelHeight)
                record.value.Position = UDim2.fromOffset(52, y + record.labelHeight + 4)
                record.value.Size = UDim2.fromOffset(textWidth, record.valueHeight)
            end
            if root.Size.Y.Offset ~= geometry.height then
                root.Size = UDim2.new(1, 0, 0, geometry.height)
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
        function object:Set(id, value)
            local record = byId[id]
            if not alive or not record then
                return false
            end
            record.rawValue = value
            refresh()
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
            image.Image = source:match("^https?://") and "" or source
            updateImageState()
            if source:match("^https?://") then
                task.spawn(function()
                    if not alive or current ~= generation then
                        return
                    end
                    local staged = New("ImageLabel", { Image = "" })
                    local ok, loaded = pcall(context.loadIcon, staged, source)
                    if alive and current == generation and ok and loaded then
                        image.Image = staged.Image
                        updateImageState()
                    end
                    staged:Destroy()
                end)
            end
            return true
        end
        local function dispose()
            if not alive then
                return
            end
            alive = false
            generation = generation + 1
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
        table.insert(connections, image:GetPropertyChangedSignal("IsLoaded"):Connect(updateImageState))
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
            listening = false
            NextUI._listening = false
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
            listening = not listening
            NextUI._listening = listening
            paint()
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
        end)
        connect(UIS.InputEnded, function(i)
            if mode == "Hold" and state and bindMatch(i, key) then
                state = false
                safe(o.Callback, false)
            end
        end)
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
        local l = Text(getParent(), text, { Size = UDim2.new(1, 0, 0, 20), TextColor3 = "$Sub", TextSize = 12 })
        return {
            Set = function(_, s)
                l.Text = s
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
        local obj, value, gen = {}, min, 0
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
        end)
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
            Position = UDim2.new(1, -3, 0, 0),
            Size = UDim2.new(0, 4, 0.2, 0),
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
            thumb.Size = UDim2.new(0, 4, ratio, 0)
            thumb.Position = UDim2.new(1, -3, frac * (1 - ratio), 0)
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
        end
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
        end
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
        local h = hgt(o)
        local f = row(h)
        local hasBind = o.Keybind ~= nil or o.Bind == true
        local boxW = o.Style == "Switch" and 34 or 20
        local extraW = (o.Options ~= nil and 28 or 0) + (o.Color ~= nil and 28 or 0)
        local label, setTitle, _, setVisible = head(f, o, boxW + 14 + extraW + (hasBind and 100 or 0), h, true)
        local paintBox
        if o.Style == "Switch" then
            paintBox = Switch(right(f, 34, 18, { BackgroundColor3 = "$Off" }))
        else
            paintBox = Checkbox(right(f, 20, 20, { BackgroundColor3 = "$Card" }))
        end
        local obj, state = {}, false
        function obj:SetTitle(title)
            setTitle(title)
        end
        function obj:SetVisible(visible)
            setVisible(visible)
        end
        local function paint()
            paintBox(state)
            Tween(label, { TextColor3 = state and T.Text or T.Sub })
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

__modules["core.Assets"] = function(require)
-- Propósito: Carga iconos y administra la caché de imágenes.
return function(context)
    local HttpService = context.HttpService
    local ContentProvider = context.ContentProvider
    local genv = context.genv
    local NextUI = context.NextUI

    -- Nota: Los iconos se incluyen como datos locales del bundle.
    local IconAssets = require("core.IconAssets").assets
    NextUI.Icons = IconAssets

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
        local found = IconAssets["lucide-" .. name] or IconAssets[name]
        if found then
            queueIcon(found)
        else
            if next(IconAssets) == nil then
                if not warnedIcons[""] then
                    warnedIcons[""] = true
                    print("[Next Development] ERROR: The icon list could not be loaded, icons will not show.")
                end
            elseif not warnedIcons[name] then
                warnedIcons[name] = true
                print('[Next Development] ERROR: Unknown icon "' .. name .. '"')
            end
        end
        return found
    end

    function NextUI:GetIcon(name)
        return resolveIcon(name)
    end

    function NextUI:PreloadAllIcons()
        for _, id in pairs(IconAssets) do
            queueIcon(id)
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
-- This file was @generated by Tarmac. It is not intended for manual editing.
-- This file has been copied from https://github.com/dawid-scripts/Fluent/blob/master/src/Icons.lua and is not from Next Development!
return {
    assets = {
        ["lucide-accessibility"] = "rbxassetid://10709751939",
        ["lucide-activity"] = "rbxassetid://10709752035",
        ["lucide-air-vent"] = "rbxassetid://10709752131",
        ["lucide-airplay"] = "rbxassetid://10709752254",
        ["lucide-alarm-check"] = "rbxassetid://10709752405",
        ["lucide-alarm-clock"] = "rbxassetid://10709752630",
        ["lucide-alarm-clock-off"] = "rbxassetid://10709752508",
        ["lucide-alarm-minus"] = "rbxassetid://10709752732",
        ["lucide-alarm-plus"] = "rbxassetid://10709752825",
        ["lucide-album"] = "rbxassetid://10709752906",
        ["lucide-alert-circle"] = "rbxassetid://10709752996",
        ["lucide-alert-octagon"] = "rbxassetid://10709753064",
        ["lucide-alert-triangle"] = "rbxassetid://10709753149",
        ["lucide-align-center"] = "rbxassetid://10709753570",
        ["lucide-align-center-horizontal"] = "rbxassetid://10709753272",
        ["lucide-align-center-vertical"] = "rbxassetid://10709753421",
        ["lucide-align-end-horizontal"] = "rbxassetid://10709753692",
        ["lucide-align-end-vertical"] = "rbxassetid://10709753808",
        ["lucide-align-horizontal-distribute-center"] = "rbxassetid://10747779791",
        ["lucide-align-horizontal-distribute-end"] = "rbxassetid://10747784534",
        ["lucide-align-horizontal-distribute-start"] = "rbxassetid://10709754118",
        ["lucide-align-horizontal-justify-center"] = "rbxassetid://10709754204",
        ["lucide-align-horizontal-justify-end"] = "rbxassetid://10709754317",
        ["lucide-align-horizontal-justify-start"] = "rbxassetid://10709754436",
        ["lucide-align-horizontal-space-around"] = "rbxassetid://10709754590",
        ["lucide-align-horizontal-space-between"] = "rbxassetid://10709754749",
        ["lucide-align-justify"] = "rbxassetid://10709759610",
        ["lucide-align-left"] = "rbxassetid://10709759764",
        ["lucide-align-right"] = "rbxassetid://10709759895",
        ["lucide-align-start-horizontal"] = "rbxassetid://10709760051",
        ["lucide-align-start-vertical"] = "rbxassetid://10709760244",
        ["lucide-align-vertical-distribute-center"] = "rbxassetid://10709760351",
        ["lucide-align-vertical-distribute-end"] = "rbxassetid://10709760434",
        ["lucide-align-vertical-distribute-start"] = "rbxassetid://10709760612",
        ["lucide-align-vertical-justify-center"] = "rbxassetid://10709760814",
        ["lucide-align-vertical-justify-end"] = "rbxassetid://10709761003",
        ["lucide-align-vertical-justify-start"] = "rbxassetid://10709761176",
        ["lucide-align-vertical-space-around"] = "rbxassetid://10709761324",
        ["lucide-align-vertical-space-between"] = "rbxassetid://10709761434",
        ["lucide-anchor"] = "rbxassetid://10709761530",
        ["lucide-angry"] = "rbxassetid://10709761629",
        ["lucide-annoyed"] = "rbxassetid://10709761722",
        ["lucide-aperture"] = "rbxassetid://10709761813",
        ["lucide-apple"] = "rbxassetid://10709761889",
        ["lucide-archive"] = "rbxassetid://10709762233",
        ["lucide-archive-restore"] = "rbxassetid://10709762058",
        ["lucide-armchair"] = "rbxassetid://10709762327",
        ["lucide-arrow-big-down"] = "rbxassetid://10747796644",
        ["lucide-arrow-big-left"] = "rbxassetid://10709762574",
        ["lucide-arrow-big-right"] = "rbxassetid://10709762727",
        ["lucide-arrow-big-up"] = "rbxassetid://10709762879",
        ["lucide-arrow-down"] = "rbxassetid://10709767827",
        ["lucide-arrow-down-circle"] = "rbxassetid://10709763034",
        ["lucide-arrow-down-left"] = "rbxassetid://10709767656",
        ["lucide-arrow-down-right"] = "rbxassetid://10709767750",
        ["lucide-arrow-left"] = "rbxassetid://10709768114",
        ["lucide-arrow-left-circle"] = "rbxassetid://10709767936",
        ["lucide-arrow-left-right"] = "rbxassetid://10709768019",
        ["lucide-arrow-right"] = "rbxassetid://10709768347",
        ["lucide-arrow-right-circle"] = "rbxassetid://10709768226",
        ["lucide-arrow-up"] = "rbxassetid://10709768939",
        ["lucide-arrow-up-circle"] = "rbxassetid://10709768432",
        ["lucide-arrow-up-down"] = "rbxassetid://10709768538",
        ["lucide-arrow-up-left"] = "rbxassetid://10709768661",
        ["lucide-arrow-up-right"] = "rbxassetid://10709768787",
        ["lucide-asterisk"] = "rbxassetid://10709769095",
        ["lucide-at-sign"] = "rbxassetid://10709769286",
        ["lucide-award"] = "rbxassetid://10709769406",
        ["lucide-axe"] = "rbxassetid://10709769508",
        ["lucide-axis-3d"] = "rbxassetid://10709769598",
        ["lucide-baby"] = "rbxassetid://10709769732",
        ["lucide-backpack"] = "rbxassetid://10709769841",
        ["lucide-baggage-claim"] = "rbxassetid://10709769935",
        ["lucide-banana"] = "rbxassetid://10709770005",
        ["lucide-banknote"] = "rbxassetid://10709770178",
        ["lucide-bar-chart"] = "rbxassetid://10709773755",
        ["lucide-bar-chart-2"] = "rbxassetid://10709770317",
        ["lucide-bar-chart-3"] = "rbxassetid://10709770431",
        ["lucide-bar-chart-4"] = "rbxassetid://10709770560",
        ["lucide-bar-chart-horizontal"] = "rbxassetid://10709773669",
        ["lucide-barcode"] = "rbxassetid://10747360675",
        ["lucide-baseline"] = "rbxassetid://10709773863",
        ["lucide-bath"] = "rbxassetid://10709773963",
        ["lucide-battery"] = "rbxassetid://10709774640",
        ["lucide-battery-charging"] = "rbxassetid://10709774068",
        ["lucide-battery-full"] = "rbxassetid://10709774206",
        ["lucide-battery-low"] = "rbxassetid://10709774370",
        ["lucide-battery-medium"] = "rbxassetid://10709774513",
        ["lucide-beaker"] = "rbxassetid://10709774756",
        ["lucide-bed"] = "rbxassetid://10709775036",
        ["lucide-bed-double"] = "rbxassetid://10709774864",
        ["lucide-bed-single"] = "rbxassetid://10709774968",
        ["lucide-beer"] = "rbxassetid://10709775167",
        ["lucide-bell"] = "rbxassetid://10709775704",
        ["lucide-bell-minus"] = "rbxassetid://10709775241",
        ["lucide-bell-off"] = "rbxassetid://10709775320",
        ["lucide-bell-plus"] = "rbxassetid://10709775448",
        ["lucide-bell-ring"] = "rbxassetid://10709775560",
        ["lucide-bike"] = "rbxassetid://10709775894",
        ["lucide-binary"] = "rbxassetid://10709776050",
        ["lucide-bitcoin"] = "rbxassetid://10709776126",
        ["lucide-bluetooth"] = "rbxassetid://10709776655",
        ["lucide-bluetooth-connected"] = "rbxassetid://10709776240",
        ["lucide-bluetooth-off"] = "rbxassetid://10709776344",
        ["lucide-bluetooth-searching"] = "rbxassetid://10709776501",
        ["lucide-bold"] = "rbxassetid://10747813908",
        ["lucide-bomb"] = "rbxassetid://10709781460",
        ["lucide-bone"] = "rbxassetid://10709781605",
        ["lucide-book"] = "rbxassetid://10709781824",
        ["lucide-book-open"] = "rbxassetid://10709781717",
        ["lucide-bookmark"] = "rbxassetid://10709782154",
        ["lucide-bookmark-minus"] = "rbxassetid://10709781919",
        ["lucide-bookmark-plus"] = "rbxassetid://10709782044",
        ["lucide-bot"] = "rbxassetid://10709782230",
        ["lucide-box"] = "rbxassetid://10709782497",
        ["lucide-box-select"] = "rbxassetid://10709782342",
        ["lucide-boxes"] = "rbxassetid://10709782582",
        ["lucide-briefcase"] = "rbxassetid://10709782662",
        ["lucide-brush"] = "rbxassetid://10709782758",
        ["lucide-bug"] = "rbxassetid://10709782845",
        ["lucide-building"] = "rbxassetid://10709783051",
        ["lucide-building-2"] = "rbxassetid://10709782939",
        ["lucide-bus"] = "rbxassetid://10709783137",
        ["lucide-cake"] = "rbxassetid://10709783217",
        ["lucide-calculator"] = "rbxassetid://10709783311",
        ["lucide-calendar"] = "rbxassetid://10709789505",
        ["lucide-calendar-check"] = "rbxassetid://10709783474",
        ["lucide-calendar-check-2"] = "rbxassetid://10709783392",
        ["lucide-calendar-clock"] = "rbxassetid://10709783577",
        ["lucide-calendar-days"] = "rbxassetid://10709783673",
        ["lucide-calendar-heart"] = "rbxassetid://10709783835",
        ["lucide-calendar-minus"] = "rbxassetid://10709783959",
        ["lucide-calendar-off"] = "rbxassetid://10709788784",
        ["lucide-calendar-plus"] = "rbxassetid://10709788937",
        ["lucide-calendar-range"] = "rbxassetid://10709789053",
        ["lucide-calendar-search"] = "rbxassetid://10709789200",
        ["lucide-calendar-x"] = "rbxassetid://10709789407",
        ["lucide-calendar-x-2"] = "rbxassetid://10709789329",
        ["lucide-camera"] = "rbxassetid://10709789686",
        ["lucide-camera-off"] = "rbxassetid://10747822677",
        ["lucide-car"] = "rbxassetid://10709789810",
        ["lucide-carrot"] = "rbxassetid://10709789960",
        ["lucide-cast"] = "rbxassetid://10709790097",
        ["lucide-charge"] = "rbxassetid://10709790202",
        ["lucide-check"] = "rbxassetid://10709790644",
        ["lucide-check-circle"] = "rbxassetid://10709790387",
        ["lucide-check-circle-2"] = "rbxassetid://10709790298",
        ["lucide-check-square"] = "rbxassetid://10709790537",
        ["lucide-chef-hat"] = "rbxassetid://10709790757",
        ["lucide-cherry"] = "rbxassetid://10709790875",
        ["lucide-chevron-down"] = "rbxassetid://10709790948",
        ["lucide-chevron-first"] = "rbxassetid://10709791015",
        ["lucide-chevron-last"] = "rbxassetid://10709791130",
        ["lucide-chevron-left"] = "rbxassetid://10709791281",
        ["lucide-chevron-right"] = "rbxassetid://10709791437",
        ["lucide-chevron-up"] = "rbxassetid://10709791523",
        ["lucide-chevrons-down"] = "rbxassetid://10709796864",
        ["lucide-chevrons-down-up"] = "rbxassetid://10709791632",
        ["lucide-chevrons-left"] = "rbxassetid://10709797151",
        ["lucide-chevrons-left-right"] = "rbxassetid://10709797006",
        ["lucide-chevrons-right"] = "rbxassetid://10709797382",
        ["lucide-chevrons-right-left"] = "rbxassetid://10709797274",
        ["lucide-chevrons-up"] = "rbxassetid://10709797622",
        ["lucide-chevrons-up-down"] = "rbxassetid://10709797508",
        ["lucide-chrome"] = "rbxassetid://10709797725",
        ["lucide-circle"] = "rbxassetid://10709798174",
        ["lucide-circle-dot"] = "rbxassetid://10709797837",
        ["lucide-circle-ellipsis"] = "rbxassetid://10709797985",
        ["lucide-circle-slashed"] = "rbxassetid://10709798100",
        ["lucide-citrus"] = "rbxassetid://10709798276",
        ["lucide-clapperboard"] = "rbxassetid://10709798350",
        ["lucide-clipboard"] = "rbxassetid://10709799288",
        ["lucide-clipboard-check"] = "rbxassetid://10709798443",
        ["lucide-clipboard-copy"] = "rbxassetid://10709798574",
        ["lucide-clipboard-edit"] = "rbxassetid://10709798682",
        ["lucide-clipboard-list"] = "rbxassetid://10709798792",
        ["lucide-clipboard-signature"] = "rbxassetid://10709798890",
        ["lucide-clipboard-type"] = "rbxassetid://10709798999",
        ["lucide-clipboard-x"] = "rbxassetid://10709799124",
        ["lucide-clock"] = "rbxassetid://10709805144",
        ["lucide-clock-1"] = "rbxassetid://10709799535",
        ["lucide-clock-10"] = "rbxassetid://10709799718",
        ["lucide-clock-11"] = "rbxassetid://10709799818",
        ["lucide-clock-12"] = "rbxassetid://10709799962",
        ["lucide-clock-2"] = "rbxassetid://10709803876",
        ["lucide-clock-3"] = "rbxassetid://10709803989",
        ["lucide-clock-4"] = "rbxassetid://10709804164",
        ["lucide-clock-5"] = "rbxassetid://10709804291",
        ["lucide-clock-6"] = "rbxassetid://10709804435",
        ["lucide-clock-7"] = "rbxassetid://10709804599",
        ["lucide-clock-8"] = "rbxassetid://10709804784",
        ["lucide-clock-9"] = "rbxassetid://10709804996",
        ["lucide-cloud"] = "rbxassetid://10709806740",
        ["lucide-cloud-cog"] = "rbxassetid://10709805262",
        ["lucide-cloud-drizzle"] = "rbxassetid://10709805371",
        ["lucide-cloud-fog"] = "rbxassetid://10709805477",
        ["lucide-cloud-hail"] = "rbxassetid://10709805596",
        ["lucide-cloud-lightning"] = "rbxassetid://10709805727",
        ["lucide-cloud-moon"] = "rbxassetid://10709805942",
        ["lucide-cloud-moon-rain"] = "rbxassetid://10709805838",
        ["lucide-cloud-off"] = "rbxassetid://10709806060",
        ["lucide-cloud-rain"] = "rbxassetid://10709806277",
        ["lucide-cloud-rain-wind"] = "rbxassetid://10709806166",
        ["lucide-cloud-snow"] = "rbxassetid://10709806374",
        ["lucide-cloud-sun"] = "rbxassetid://10709806631",
        ["lucide-cloud-sun-rain"] = "rbxassetid://10709806475",
        ["lucide-cloudy"] = "rbxassetid://10709806859",
        ["lucide-clover"] = "rbxassetid://10709806995",
        ["lucide-code"] = "rbxassetid://10709810463",
        ["lucide-code-2"] = "rbxassetid://10709807111",
        ["lucide-codepen"] = "rbxassetid://10709810534",
        ["lucide-codesandbox"] = "rbxassetid://10709810676",
        ["lucide-coffee"] = "rbxassetid://10709810814",
        ["lucide-cog"] = "rbxassetid://10709810948",
        ["lucide-coins"] = "rbxassetid://10709811110",
        ["lucide-columns"] = "rbxassetid://10709811261",
        ["lucide-command"] = "rbxassetid://10709811365",
        ["lucide-compass"] = "rbxassetid://10709811445",
        ["lucide-component"] = "rbxassetid://10709811595",
        ["lucide-concierge-bell"] = "rbxassetid://10709811706",
        ["lucide-connection"] = "rbxassetid://10747361219",
        ["lucide-contact"] = "rbxassetid://10709811834",
        ["lucide-contrast"] = "rbxassetid://10709811939",
        ["lucide-cookie"] = "rbxassetid://10709812067",
        ["lucide-copy"] = "rbxassetid://10709812159",
        ["lucide-copyleft"] = "rbxassetid://10709812251",
        ["lucide-copyright"] = "rbxassetid://10709812311",
        ["lucide-corner-down-left"] = "rbxassetid://10709812396",
        ["lucide-corner-down-right"] = "rbxassetid://10709812485",
        ["lucide-corner-left-down"] = "rbxassetid://10709812632",
        ["lucide-corner-left-up"] = "rbxassetid://10709812784",
        ["lucide-corner-right-down"] = "rbxassetid://10709812939",
        ["lucide-corner-right-up"] = "rbxassetid://10709813094",
        ["lucide-corner-up-left"] = "rbxassetid://10709813185",
        ["lucide-corner-up-right"] = "rbxassetid://10709813281",
        ["lucide-cpu"] = "rbxassetid://10709813383",
        ["lucide-croissant"] = "rbxassetid://10709818125",
        ["lucide-crop"] = "rbxassetid://10709818245",
        ["lucide-cross"] = "rbxassetid://10709818399",
        ["lucide-crosshair"] = "rbxassetid://10709818534",
        ["lucide-crown"] = "rbxassetid://10709818626",
        ["lucide-cup-soda"] = "rbxassetid://10709818763",
        ["lucide-curly-braces"] = "rbxassetid://10709818847",
        ["lucide-currency"] = "rbxassetid://10709818931",
        ["lucide-database"] = "rbxassetid://10709818996",
        ["lucide-delete"] = "rbxassetid://10709819059",
        ["lucide-diamond"] = "rbxassetid://10709819149",
        ["lucide-dice-1"] = "rbxassetid://10709819266",
        ["lucide-dice-2"] = "rbxassetid://10709819361",
        ["lucide-dice-3"] = "rbxassetid://10709819508",
        ["lucide-dice-4"] = "rbxassetid://10709819670",
        ["lucide-dice-5"] = "rbxassetid://10709819801",
        ["lucide-dice-6"] = "rbxassetid://10709819896",
        ["lucide-dices"] = "rbxassetid://10723343321",
        ["lucide-diff"] = "rbxassetid://10723343416",
        ["lucide-disc"] = "rbxassetid://10723343537",
        ["lucide-divide"] = "rbxassetid://10723343805",
        ["lucide-divide-circle"] = "rbxassetid://10723343636",
        ["lucide-divide-square"] = "rbxassetid://10723343737",
        ["lucide-dollar-sign"] = "rbxassetid://10723343958",
        ["lucide-download"] = "rbxassetid://10723344270",
        ["lucide-download-cloud"] = "rbxassetid://10723344088",
        ["lucide-droplet"] = "rbxassetid://10723344432",
        ["lucide-droplets"] = "rbxassetid://10734883356",
        ["lucide-drumstick"] = "rbxassetid://10723344737",
        ["lucide-edit"] = "rbxassetid://10734883598",
        ["lucide-edit-2"] = "rbxassetid://10723344885",
        ["lucide-edit-3"] = "rbxassetid://10723345088",
        ["lucide-egg"] = "rbxassetid://10723345518",
        ["lucide-egg-fried"] = "rbxassetid://10723345347",
        ["lucide-electricity"] = "rbxassetid://10723345749",
        ["lucide-electricity-off"] = "rbxassetid://10723345643",
        ["lucide-equal"] = "rbxassetid://10723345990",
        ["lucide-equal-not"] = "rbxassetid://10723345866",
        ["lucide-eraser"] = "rbxassetid://10723346158",
        ["lucide-euro"] = "rbxassetid://10723346372",
        ["lucide-expand"] = "rbxassetid://10723346553",
        ["lucide-external-link"] = "rbxassetid://10723346684",
        ["lucide-eye"] = "rbxassetid://10723346959",
        ["lucide-eye-off"] = "rbxassetid://10723346871",
        ["lucide-factory"] = "rbxassetid://10723347051",
        ["lucide-fan"] = "rbxassetid://10723354359",
        ["lucide-fast-forward"] = "rbxassetid://10723354521",
        ["lucide-feather"] = "rbxassetid://10723354671",
        ["lucide-figma"] = "rbxassetid://10723354801",
        ["lucide-file"] = "rbxassetid://10723374641",
        ["lucide-file-archive"] = "rbxassetid://10723354921",
        ["lucide-file-audio"] = "rbxassetid://10723355148",
        ["lucide-file-audio-2"] = "rbxassetid://10723355026",
        ["lucide-file-axis-3d"] = "rbxassetid://10723355272",
        ["lucide-file-badge"] = "rbxassetid://10723355622",
        ["lucide-file-badge-2"] = "rbxassetid://10723355451",
        ["lucide-file-bar-chart"] = "rbxassetid://10723355887",
        ["lucide-file-bar-chart-2"] = "rbxassetid://10723355746",
        ["lucide-file-box"] = "rbxassetid://10723355989",
        ["lucide-file-check"] = "rbxassetid://10723356210",
        ["lucide-file-check-2"] = "rbxassetid://10723356100",
        ["lucide-file-clock"] = "rbxassetid://10723356329",
        ["lucide-file-code"] = "rbxassetid://10723356507",
        ["lucide-file-cog"] = "rbxassetid://10723356830",
        ["lucide-file-cog-2"] = "rbxassetid://10723356676",
        ["lucide-file-diff"] = "rbxassetid://10723357039",
        ["lucide-file-digit"] = "rbxassetid://10723357151",
        ["lucide-file-down"] = "rbxassetid://10723357322",
        ["lucide-file-edit"] = "rbxassetid://10723357495",
        ["lucide-file-heart"] = "rbxassetid://10723357637",
        ["lucide-file-image"] = "rbxassetid://10723357790",
        ["lucide-file-input"] = "rbxassetid://10723357933",
        ["lucide-file-json"] = "rbxassetid://10723364435",
        ["lucide-file-json-2"] = "rbxassetid://10723364361",
        ["lucide-file-key"] = "rbxassetid://10723364605",
        ["lucide-file-key-2"] = "rbxassetid://10723364515",
        ["lucide-file-line-chart"] = "rbxassetid://10723364725",
        ["lucide-file-lock"] = "rbxassetid://10723364957",
        ["lucide-file-lock-2"] = "rbxassetid://10723364861",
        ["lucide-file-minus"] = "rbxassetid://10723365254",
        ["lucide-file-minus-2"] = "rbxassetid://10723365086",
        ["lucide-file-output"] = "rbxassetid://10723365457",
        ["lucide-file-pie-chart"] = "rbxassetid://10723365598",
        ["lucide-file-plus"] = "rbxassetid://10723365877",
        ["lucide-file-plus-2"] = "rbxassetid://10723365766",
        ["lucide-file-question"] = "rbxassetid://10723365987",
        ["lucide-file-scan"] = "rbxassetid://10723366167",
        ["lucide-file-search"] = "rbxassetid://10723366550",
        ["lucide-file-search-2"] = "rbxassetid://10723366340",
        ["lucide-file-signature"] = "rbxassetid://10723366741",
        ["lucide-file-spreadsheet"] = "rbxassetid://10723366962",
        ["lucide-file-symlink"] = "rbxassetid://10723367098",
        ["lucide-file-terminal"] = "rbxassetid://10723367244",
        ["lucide-file-text"] = "rbxassetid://10723367380",
        ["lucide-file-type"] = "rbxassetid://10723367606",
        ["lucide-file-type-2"] = "rbxassetid://10723367509",
        ["lucide-file-up"] = "rbxassetid://10723367734",
        ["lucide-file-video"] = "rbxassetid://10723373884",
        ["lucide-file-video-2"] = "rbxassetid://10723367834",
        ["lucide-file-volume"] = "rbxassetid://10723374172",
        ["lucide-file-volume-2"] = "rbxassetid://10723374030",
        ["lucide-file-warning"] = "rbxassetid://10723374276",
        ["lucide-file-x"] = "rbxassetid://10723374544",
        ["lucide-file-x-2"] = "rbxassetid://10723374378",
        ["lucide-files"] = "rbxassetid://10723374759",
        ["lucide-film"] = "rbxassetid://10723374981",
        ["lucide-filter"] = "rbxassetid://10723375128",
        ["lucide-fingerprint"] = "rbxassetid://10723375250",
        ["lucide-flag"] = "rbxassetid://10723375890",
        ["lucide-flag-off"] = "rbxassetid://10723375443",
        ["lucide-flag-triangle-left"] = "rbxassetid://10723375608",
        ["lucide-flag-triangle-right"] = "rbxassetid://10723375727",
        ["lucide-flame"] = "rbxassetid://10723376114",
        ["lucide-flashlight"] = "rbxassetid://10723376471",
        ["lucide-flashlight-off"] = "rbxassetid://10723376365",
        ["lucide-flask-conical"] = "rbxassetid://10734883986",
        ["lucide-flask-round"] = "rbxassetid://10723376614",
        ["lucide-flip-horizontal"] = "rbxassetid://10723376884",
        ["lucide-flip-horizontal-2"] = "rbxassetid://10723376745",
        ["lucide-flip-vertical"] = "rbxassetid://10723377138",
        ["lucide-flip-vertical-2"] = "rbxassetid://10723377026",
        ["lucide-flower"] = "rbxassetid://10747830374",
        ["lucide-flower-2"] = "rbxassetid://10723377305",
        ["lucide-focus"] = "rbxassetid://10723377537",
        ["lucide-folder"] = "rbxassetid://10723387563",
        ["lucide-folder-archive"] = "rbxassetid://10723384478",
        ["lucide-folder-check"] = "rbxassetid://10723384605",
        ["lucide-folder-clock"] = "rbxassetid://10723384731",
        ["lucide-folder-closed"] = "rbxassetid://10723384893",
        ["lucide-folder-cog"] = "rbxassetid://10723385213",
        ["lucide-folder-cog-2"] = "rbxassetid://10723385036",
        ["lucide-folder-down"] = "rbxassetid://10723385338",
        ["lucide-folder-edit"] = "rbxassetid://10723385445",
        ["lucide-folder-heart"] = "rbxassetid://10723385545",
        ["lucide-folder-input"] = "rbxassetid://10723385721",
        ["lucide-folder-key"] = "rbxassetid://10723385848",
        ["lucide-folder-lock"] = "rbxassetid://10723386005",
        ["lucide-folder-minus"] = "rbxassetid://10723386127",
        ["lucide-folder-open"] = "rbxassetid://10723386277",
        ["lucide-folder-output"] = "rbxassetid://10723386386",
        ["lucide-folder-plus"] = "rbxassetid://10723386531",
        ["lucide-folder-search"] = "rbxassetid://10723386787",
        ["lucide-folder-search-2"] = "rbxassetid://10723386674",
        ["lucide-folder-symlink"] = "rbxassetid://10723386930",
        ["lucide-folder-tree"] = "rbxassetid://10723387085",
        ["lucide-folder-up"] = "rbxassetid://10723387265",
        ["lucide-folder-x"] = "rbxassetid://10723387448",
        ["lucide-folders"] = "rbxassetid://10723387721",
        ["lucide-form-input"] = "rbxassetid://10723387841",
        ["lucide-forward"] = "rbxassetid://10723388016",
        ["lucide-frame"] = "rbxassetid://10723394389",
        ["lucide-framer"] = "rbxassetid://10723394565",
        ["lucide-frown"] = "rbxassetid://10723394681",
        ["lucide-fuel"] = "rbxassetid://10723394846",
        ["lucide-function-square"] = "rbxassetid://10723395041",
        ["lucide-gamepad"] = "rbxassetid://10723395457",
        ["lucide-gamepad-2"] = "rbxassetid://10723395215",
        ["lucide-gauge"] = "rbxassetid://10723395708",
        ["lucide-gavel"] = "rbxassetid://10723395896",
        ["lucide-gem"] = "rbxassetid://10723396000",
        ["lucide-ghost"] = "rbxassetid://10723396107",
        ["lucide-gift"] = "rbxassetid://10723396402",
        ["lucide-gift-card"] = "rbxassetid://10723396225",
        ["lucide-git-branch"] = "rbxassetid://10723396676",
        ["lucide-git-branch-plus"] = "rbxassetid://10723396542",
        ["lucide-git-commit"] = "rbxassetid://10723396812",
        ["lucide-git-compare"] = "rbxassetid://10723396954",
        ["lucide-git-fork"] = "rbxassetid://10723397049",
        ["lucide-git-merge"] = "rbxassetid://10723397165",
        ["lucide-git-pull-request"] = "rbxassetid://10723397431",
        ["lucide-git-pull-request-closed"] = "rbxassetid://10723397268",
        ["lucide-git-pull-request-draft"] = "rbxassetid://10734884302",
        ["lucide-glass"] = "rbxassetid://10723397788",
        ["lucide-glass-2"] = "rbxassetid://10723397529",
        ["lucide-glass-water"] = "rbxassetid://10723397678",
        ["lucide-glasses"] = "rbxassetid://10723397895",
        ["lucide-globe"] = "rbxassetid://10723404337",
        ["lucide-globe-2"] = "rbxassetid://10723398002",
        ["lucide-grab"] = "rbxassetid://10723404472",
        ["lucide-graduation-cap"] = "rbxassetid://10723404691",
        ["lucide-grape"] = "rbxassetid://10723404822",
        ["lucide-grid"] = "rbxassetid://10723404936",
        ["lucide-grip-horizontal"] = "rbxassetid://10723405089",
        ["lucide-grip-vertical"] = "rbxassetid://10723405236",
        ["lucide-hammer"] = "rbxassetid://10723405360",
        ["lucide-hand"] = "rbxassetid://10723405649",
        ["lucide-hand-metal"] = "rbxassetid://10723405508",
        ["lucide-hard-drive"] = "rbxassetid://10723405749",
        ["lucide-hard-hat"] = "rbxassetid://10723405859",
        ["lucide-hash"] = "rbxassetid://10723405975",
        ["lucide-haze"] = "rbxassetid://10723406078",
        ["lucide-headphones"] = "rbxassetid://10723406165",
        ["lucide-heart"] = "rbxassetid://10723406885",
        ["lucide-heart-crack"] = "rbxassetid://10723406299",
        ["lucide-heart-handshake"] = "rbxassetid://10723406480",
        ["lucide-heart-off"] = "rbxassetid://10723406662",
        ["lucide-heart-pulse"] = "rbxassetid://10723406795",
        ["lucide-help-circle"] = "rbxassetid://10723406988",
        ["lucide-hexagon"] = "rbxassetid://10723407092",
        ["lucide-highlighter"] = "rbxassetid://10723407192",
        ["lucide-history"] = "rbxassetid://10723407335",
        ["lucide-home"] = "rbxassetid://10723407389",
        ["lucide-hourglass"] = "rbxassetid://10723407498",
        ["lucide-ice-cream"] = "rbxassetid://10723414308",
        ["lucide-image"] = "rbxassetid://10723415040",
        ["lucide-image-minus"] = "rbxassetid://10723414487",
        ["lucide-image-off"] = "rbxassetid://10723414677",
        ["lucide-image-plus"] = "rbxassetid://10723414827",
        ["lucide-import"] = "rbxassetid://10723415205",
        ["lucide-inbox"] = "rbxassetid://10723415335",
        ["lucide-indent"] = "rbxassetid://10723415494",
        ["lucide-indian-rupee"] = "rbxassetid://10723415642",
        ["lucide-infinity"] = "rbxassetid://10723415766",
        ["lucide-info"] = "rbxassetid://10723415903",
        ["lucide-inspect"] = "rbxassetid://10723416057",
        ["lucide-italic"] = "rbxassetid://10723416195",
        ["lucide-japanese-yen"] = "rbxassetid://10723416363",
        ["lucide-joystick"] = "rbxassetid://10723416527",
        ["lucide-key"] = "rbxassetid://10723416652",
        ["lucide-keyboard"] = "rbxassetid://10723416765",
        ["lucide-lamp"] = "rbxassetid://10723417513",
        ["lucide-lamp-ceiling"] = "rbxassetid://10723416922",
        ["lucide-lamp-desk"] = "rbxassetid://10723417016",
        ["lucide-lamp-floor"] = "rbxassetid://10723417131",
        ["lucide-lamp-wall-down"] = "rbxassetid://10723417240",
        ["lucide-lamp-wall-up"] = "rbxassetid://10723417356",
        ["lucide-landmark"] = "rbxassetid://10723417608",
        ["lucide-languages"] = "rbxassetid://10723417703",
        ["lucide-laptop"] = "rbxassetid://10723423881",
        ["lucide-laptop-2"] = "rbxassetid://10723417797",
        ["lucide-lasso"] = "rbxassetid://10723424235",
        ["lucide-lasso-select"] = "rbxassetid://10723424058",
        ["lucide-laugh"] = "rbxassetid://10723424372",
        ["lucide-layers"] = "rbxassetid://10723424505",
        ["lucide-layout"] = "rbxassetid://10723425376",
        ["lucide-layout-dashboard"] = "rbxassetid://10723424646",
        ["lucide-layout-grid"] = "rbxassetid://10723424838",
        ["lucide-layout-list"] = "rbxassetid://10723424963",
        ["lucide-layout-template"] = "rbxassetid://10723425187",
        ["lucide-leaf"] = "rbxassetid://10723425539",
        ["lucide-library"] = "rbxassetid://10723425615",
        ["lucide-life-buoy"] = "rbxassetid://10723425685",
        ["lucide-lightbulb"] = "rbxassetid://10723425852",
        ["lucide-lightbulb-off"] = "rbxassetid://10723425762",
        ["lucide-line-chart"] = "rbxassetid://10723426393",
        ["lucide-link"] = "rbxassetid://10723426722",
        ["lucide-link-2"] = "rbxassetid://10723426595",
        ["lucide-link-2-off"] = "rbxassetid://10723426513",
        ["lucide-list"] = "rbxassetid://10723433811",
        ["lucide-list-checks"] = "rbxassetid://10734884548",
        ["lucide-list-end"] = "rbxassetid://10723426886",
        ["lucide-list-minus"] = "rbxassetid://10723426986",
        ["lucide-list-music"] = "rbxassetid://10723427081",
        ["lucide-list-ordered"] = "rbxassetid://10723427199",
        ["lucide-list-plus"] = "rbxassetid://10723427334",
        ["lucide-list-start"] = "rbxassetid://10723427494",
        ["lucide-list-video"] = "rbxassetid://10723427619",
        ["lucide-list-x"] = "rbxassetid://10723433655",
        ["lucide-loader"] = "rbxassetid://10723434070",
        ["lucide-loader-2"] = "rbxassetid://10723433935",
        ["lucide-locate"] = "rbxassetid://10723434557",
        ["lucide-locate-fixed"] = "rbxassetid://10723434236",
        ["lucide-locate-off"] = "rbxassetid://10723434379",
        ["lucide-lock"] = "rbxassetid://10723434711",
        ["lucide-log-in"] = "rbxassetid://10723434830",
        ["lucide-log-out"] = "rbxassetid://10723434906",
        ["lucide-luggage"] = "rbxassetid://10723434993",
        ["lucide-magnet"] = "rbxassetid://10723435069",
        ["lucide-mail"] = "rbxassetid://10734885430",
        ["lucide-mail-check"] = "rbxassetid://10723435182",
        ["lucide-mail-minus"] = "rbxassetid://10723435261",
        ["lucide-mail-open"] = "rbxassetid://10723435342",
        ["lucide-mail-plus"] = "rbxassetid://10723435443",
        ["lucide-mail-question"] = "rbxassetid://10723435515",
        ["lucide-mail-search"] = "rbxassetid://10734884739",
        ["lucide-mail-warning"] = "rbxassetid://10734885015",
        ["lucide-mail-x"] = "rbxassetid://10734885247",
        ["lucide-mails"] = "rbxassetid://10734885614",
        ["lucide-map"] = "rbxassetid://10734886202",
        ["lucide-map-pin"] = "rbxassetid://10734886004",
        ["lucide-map-pin-off"] = "rbxassetid://10734885803",
        ["lucide-maximize"] = "rbxassetid://10734886735",
        ["lucide-maximize-2"] = "rbxassetid://10734886496",
        ["lucide-medal"] = "rbxassetid://10734887072",
        ["lucide-megaphone"] = "rbxassetid://10734887454",
        ["lucide-megaphone-off"] = "rbxassetid://10734887311",
        ["lucide-meh"] = "rbxassetid://10734887603",
        ["lucide-menu"] = "rbxassetid://10734887784",
        ["lucide-message-circle"] = "rbxassetid://10734888000",
        ["lucide-message-square"] = "rbxassetid://10734888228",
        ["lucide-mic"] = "rbxassetid://10734888864",
        ["lucide-mic-2"] = "rbxassetid://10734888430",
        ["lucide-mic-off"] = "rbxassetid://10734888646",
        ["lucide-microscope"] = "rbxassetid://10734889106",
        ["lucide-microwave"] = "rbxassetid://10734895076",
        ["lucide-milestone"] = "rbxassetid://10734895310",
        ["lucide-minimize"] = "rbxassetid://10734895698",
        ["lucide-minimize-2"] = "rbxassetid://10734895530",
        ["lucide-minus"] = "rbxassetid://10734896206",
        ["lucide-minus-circle"] = "rbxassetid://10734895856",
        ["lucide-minus-square"] = "rbxassetid://10734896029",
        ["lucide-monitor"] = "rbxassetid://10734896881",
        ["lucide-monitor-off"] = "rbxassetid://10734896360",
        ["lucide-monitor-speaker"] = "rbxassetid://10734896512",
        ["lucide-moon"] = "rbxassetid://10734897102",
        ["lucide-more-horizontal"] = "rbxassetid://10734897250",
        ["lucide-more-vertical"] = "rbxassetid://10734897387",
        ["lucide-mountain"] = "rbxassetid://10734897956",
        ["lucide-mountain-snow"] = "rbxassetid://10734897665",
        ["lucide-mouse"] = "rbxassetid://10734898592",
        ["lucide-mouse-pointer"] = "rbxassetid://10734898476",
        ["lucide-mouse-pointer-2"] = "rbxassetid://10734898194",
        ["lucide-mouse-pointer-click"] = "rbxassetid://10734898355",
        ["lucide-move"] = "rbxassetid://10734900011",
        ["lucide-move-3d"] = "rbxassetid://10734898756",
        ["lucide-move-diagonal"] = "rbxassetid://10734899164",
        ["lucide-move-diagonal-2"] = "rbxassetid://10734898934",
        ["lucide-move-horizontal"] = "rbxassetid://10734899414",
        ["lucide-move-vertical"] = "rbxassetid://10734899821",
        ["lucide-music"] = "rbxassetid://10734905958",
        ["lucide-music-2"] = "rbxassetid://10734900215",
        ["lucide-music-3"] = "rbxassetid://10734905665",
        ["lucide-music-4"] = "rbxassetid://10734905823",
        ["lucide-navigation"] = "rbxassetid://10734906744",
        ["lucide-navigation-2"] = "rbxassetid://10734906332",
        ["lucide-navigation-2-off"] = "rbxassetid://10734906144",
        ["lucide-navigation-off"] = "rbxassetid://10734906580",
        ["lucide-network"] = "rbxassetid://10734906975",
        ["lucide-newspaper"] = "rbxassetid://10734907168",
        ["lucide-octagon"] = "rbxassetid://10734907361",
        ["lucide-option"] = "rbxassetid://10734907649",
        ["lucide-outdent"] = "rbxassetid://10734907933",
        ["lucide-package"] = "rbxassetid://10734909540",
        ["lucide-package-2"] = "rbxassetid://10734908151",
        ["lucide-package-check"] = "rbxassetid://10734908384",
        ["lucide-package-minus"] = "rbxassetid://10734908626",
        ["lucide-package-open"] = "rbxassetid://10734908793",
        ["lucide-package-plus"] = "rbxassetid://10734909016",
        ["lucide-package-search"] = "rbxassetid://10734909196",
        ["lucide-package-x"] = "rbxassetid://10734909375",
        ["lucide-paint-bucket"] = "rbxassetid://10734909847",
        ["lucide-paintbrush"] = "rbxassetid://10734910187",
        ["lucide-paintbrush-2"] = "rbxassetid://10734910030",
        ["lucide-palette"] = "rbxassetid://10734910430",
        ["lucide-palmtree"] = "rbxassetid://10734910680",
        ["lucide-paperclip"] = "rbxassetid://10734910927",
        ["lucide-party-popper"] = "rbxassetid://10734918735",
        ["lucide-pause"] = "rbxassetid://10734919336",
        ["lucide-pause-circle"] = "rbxassetid://10735024209",
        ["lucide-pause-octagon"] = "rbxassetid://10734919143",
        ["lucide-pen-tool"] = "rbxassetid://10734919503",
        ["lucide-pencil"] = "rbxassetid://10734919691",
        ["lucide-percent"] = "rbxassetid://10734919919",
        ["lucide-person-standing"] = "rbxassetid://10734920149",
        ["lucide-phone"] = "rbxassetid://10734921524",
        ["lucide-phone-call"] = "rbxassetid://10734920305",
        ["lucide-phone-forwarded"] = "rbxassetid://10734920508",
        ["lucide-phone-incoming"] = "rbxassetid://10734920694",
        ["lucide-phone-missed"] = "rbxassetid://10734920845",
        ["lucide-phone-off"] = "rbxassetid://10734921077",
        ["lucide-phone-outgoing"] = "rbxassetid://10734921288",
        ["lucide-pie-chart"] = "rbxassetid://10734921727",
        ["lucide-piggy-bank"] = "rbxassetid://10734921935",
        ["lucide-pin"] = "rbxassetid://10734922324",
        ["lucide-pin-off"] = "rbxassetid://10734922180",
        ["lucide-pipette"] = "rbxassetid://10734922497",
        ["lucide-pizza"] = "rbxassetid://10734922774",
        ["lucide-plane"] = "rbxassetid://10734922971",
        ["lucide-play"] = "rbxassetid://10734923549",
        ["lucide-play-circle"] = "rbxassetid://10734923214",
        ["lucide-plus"] = "rbxassetid://10734924532",
        ["lucide-plus-circle"] = "rbxassetid://10734923868",
        ["lucide-plus-square"] = "rbxassetid://10734924219",
        ["lucide-podcast"] = "rbxassetid://10734929553",
        ["lucide-pointer"] = "rbxassetid://10734929723",
        ["lucide-pound-sterling"] = "rbxassetid://10734929981",
        ["lucide-power"] = "rbxassetid://10734930466",
        ["lucide-power-off"] = "rbxassetid://10734930257",
        ["lucide-printer"] = "rbxassetid://10734930632",
        ["lucide-puzzle"] = "rbxassetid://10734930886",
        ["lucide-quote"] = "rbxassetid://10734931234",
        ["lucide-radio"] = "rbxassetid://10734931596",
        ["lucide-radio-receiver"] = "rbxassetid://10734931402",
        ["lucide-rectangle-horizontal"] = "rbxassetid://10734931777",
        ["lucide-rectangle-vertical"] = "rbxassetid://10734932081",
        ["lucide-recycle"] = "rbxassetid://10734932295",
        ["lucide-redo"] = "rbxassetid://10734932822",
        ["lucide-redo-2"] = "rbxassetid://10734932586",
        ["lucide-refresh-ccw"] = "rbxassetid://10734933056",
        ["lucide-refresh-cw"] = "rbxassetid://10734933222",
        ["lucide-refrigerator"] = "rbxassetid://10734933465",
        ["lucide-regex"] = "rbxassetid://10734933655",
        ["lucide-repeat"] = "rbxassetid://10734933966",
        ["lucide-repeat-1"] = "rbxassetid://10734933826",
        ["lucide-reply"] = "rbxassetid://10734934252",
        ["lucide-reply-all"] = "rbxassetid://10734934132",
        ["lucide-rewind"] = "rbxassetid://10734934347",
        ["lucide-rocket"] = "rbxassetid://10734934585",
        ["lucide-rocking-chair"] = "rbxassetid://10734939942",
        ["lucide-rotate-3d"] = "rbxassetid://10734940107",
        ["lucide-rotate-ccw"] = "rbxassetid://10734940376",
        ["lucide-rotate-cw"] = "rbxassetid://10734940654",
        ["lucide-rss"] = "rbxassetid://10734940825",
        ["lucide-ruler"] = "rbxassetid://10734941018",
        ["lucide-russian-ruble"] = "rbxassetid://10734941199",
        ["lucide-sailboat"] = "rbxassetid://10734941354",
        ["lucide-save"] = "rbxassetid://10734941499",
        ["lucide-scale"] = "rbxassetid://10734941912",
        ["lucide-scale-3d"] = "rbxassetid://10734941739",
        ["lucide-scaling"] = "rbxassetid://10734942072",
        ["lucide-scan"] = "rbxassetid://10734942565",
        ["lucide-scan-face"] = "rbxassetid://10734942198",
        ["lucide-scan-line"] = "rbxassetid://10734942351",
        ["lucide-scissors"] = "rbxassetid://10734942778",
        ["lucide-screen-share"] = "rbxassetid://10734943193",
        ["lucide-screen-share-off"] = "rbxassetid://10734942967",
        ["lucide-scroll"] = "rbxassetid://10734943448",
        ["lucide-search"] = "rbxassetid://10734943674",
        ["lucide-send"] = "rbxassetid://10734943902",
        ["lucide-separator-horizontal"] = "rbxassetid://10734944115",
        ["lucide-separator-vertical"] = "rbxassetid://10734944326",
        ["lucide-server"] = "rbxassetid://10734949856",
        ["lucide-server-cog"] = "rbxassetid://10734944444",
        ["lucide-server-crash"] = "rbxassetid://10734944554",
        ["lucide-server-off"] = "rbxassetid://10734944668",
        ["lucide-settings"] = "rbxassetid://10734950309",
        ["lucide-settings-2"] = "rbxassetid://10734950020",
        ["lucide-share"] = "rbxassetid://10734950813",
        ["lucide-share-2"] = "rbxassetid://10734950553",
        ["lucide-sheet"] = "rbxassetid://10734951038",
        ["lucide-shield"] = "rbxassetid://10734951847",
        ["lucide-shield-alert"] = "rbxassetid://10734951173",
        ["lucide-shield-check"] = "rbxassetid://10734951367",
        ["lucide-shield-close"] = "rbxassetid://10734951535",
        ["lucide-shield-off"] = "rbxassetid://10734951684",
        ["lucide-shirt"] = "rbxassetid://10734952036",
        ["lucide-shopping-bag"] = "rbxassetid://10734952273",
        ["lucide-shopping-cart"] = "rbxassetid://10734952479",
        ["lucide-shovel"] = "rbxassetid://10734952773",
        ["lucide-shower-head"] = "rbxassetid://10734952942",
        ["lucide-shrink"] = "rbxassetid://10734953073",
        ["lucide-shrub"] = "rbxassetid://10734953241",
        ["lucide-shuffle"] = "rbxassetid://10734953451",
        ["lucide-sidebar"] = "rbxassetid://10734954301",
        ["lucide-sidebar-close"] = "rbxassetid://10734953715",
        ["lucide-sidebar-open"] = "rbxassetid://10734954000",
        ["lucide-sigma"] = "rbxassetid://10734954538",
        ["lucide-signal"] = "rbxassetid://10734961133",
        ["lucide-signal-high"] = "rbxassetid://10734954807",
        ["lucide-signal-low"] = "rbxassetid://10734955080",
        ["lucide-signal-medium"] = "rbxassetid://10734955336",
        ["lucide-signal-zero"] = "rbxassetid://10734960878",
        ["lucide-siren"] = "rbxassetid://10734961284",
        ["lucide-skip-back"] = "rbxassetid://10734961526",
        ["lucide-skip-forward"] = "rbxassetid://10734961809",
        ["lucide-skull"] = "rbxassetid://10734962068",
        ["lucide-slack"] = "rbxassetid://10734962339",
        ["lucide-slash"] = "rbxassetid://10734962600",
        ["lucide-slice"] = "rbxassetid://10734963024",
        ["lucide-sliders"] = "rbxassetid://10734963400",
        ["lucide-sliders-horizontal"] = "rbxassetid://10734963191",
        ["lucide-smartphone"] = "rbxassetid://10734963940",
        ["lucide-smartphone-charging"] = "rbxassetid://10734963671",
        ["lucide-smile"] = "rbxassetid://10734964441",
        ["lucide-smile-plus"] = "rbxassetid://10734964188",
        ["lucide-snowflake"] = "rbxassetid://10734964600",
        ["lucide-sofa"] = "rbxassetid://10734964852",
        ["lucide-sort-asc"] = "rbxassetid://10734965115",
        ["lucide-sort-desc"] = "rbxassetid://10734965287",
        ["lucide-speaker"] = "rbxassetid://10734965419",
        ["lucide-sprout"] = "rbxassetid://10734965572",
        ["lucide-square"] = "rbxassetid://10734965702",
        ["lucide-star"] = "rbxassetid://10734966248",
        ["lucide-star-half"] = "rbxassetid://10734965897",
        ["lucide-star-off"] = "rbxassetid://10734966097",
        ["lucide-stethoscope"] = "rbxassetid://10734966384",
        ["lucide-sticker"] = "rbxassetid://10734972234",
        ["lucide-sticky-note"] = "rbxassetid://10734972463",
        ["lucide-stop-circle"] = "rbxassetid://10734972621",
        ["lucide-stretch-horizontal"] = "rbxassetid://10734972862",
        ["lucide-stretch-vertical"] = "rbxassetid://10734973130",
        ["lucide-strikethrough"] = "rbxassetid://10734973290",
        ["lucide-subscript"] = "rbxassetid://10734973457",
        ["lucide-sun"] = "rbxassetid://10734974297",
        ["lucide-sun-dim"] = "rbxassetid://10734973645",
        ["lucide-sun-medium"] = "rbxassetid://10734973778",
        ["lucide-sun-moon"] = "rbxassetid://10734973999",
        ["lucide-sun-snow"] = "rbxassetid://10734974130",
        ["lucide-sunrise"] = "rbxassetid://10734974522",
        ["lucide-sunset"] = "rbxassetid://10734974689",
        ["lucide-superscript"] = "rbxassetid://10734974850",
        ["lucide-swiss-franc"] = "rbxassetid://10734975024",
        ["lucide-switch-camera"] = "rbxassetid://10734975214",
        ["lucide-sword"] = "rbxassetid://10734975486",
        ["lucide-swords"] = "rbxassetid://10734975692",
        ["lucide-syringe"] = "rbxassetid://10734975932",
        ["lucide-table"] = "rbxassetid://10734976230",
        ["lucide-table-2"] = "rbxassetid://10734976097",
        ["lucide-tablet"] = "rbxassetid://10734976394",
        ["lucide-tag"] = "rbxassetid://10734976528",
        ["lucide-tags"] = "rbxassetid://10734976739",
        ["lucide-target"] = "rbxassetid://10734977012",
        ["lucide-tent"] = "rbxassetid://10734981750",
        ["lucide-terminal"] = "rbxassetid://10734982144",
        ["lucide-terminal-square"] = "rbxassetid://10734981995",
        ["lucide-text-cursor"] = "rbxassetid://10734982395",
        ["lucide-text-cursor-input"] = "rbxassetid://10734982297",
        ["lucide-thermometer"] = "rbxassetid://10734983134",
        ["lucide-thermometer-snowflake"] = "rbxassetid://10734982571",
        ["lucide-thermometer-sun"] = "rbxassetid://10734982771",
        ["lucide-thumbs-down"] = "rbxassetid://10734983359",
        ["lucide-thumbs-up"] = "rbxassetid://10734983629",
        ["lucide-ticket"] = "rbxassetid://10734983868",
        ["lucide-timer"] = "rbxassetid://10734984606",
        ["lucide-timer-off"] = "rbxassetid://10734984138",
        ["lucide-timer-reset"] = "rbxassetid://10734984355",
        ["lucide-toggle-left"] = "rbxassetid://10734984834",
        ["lucide-toggle-right"] = "rbxassetid://10734985040",
        ["lucide-tornado"] = "rbxassetid://10734985247",
        ["lucide-toy-brick"] = "rbxassetid://10747361919",
        ["lucide-train"] = "rbxassetid://10747362105",
        ["lucide-trash"] = "rbxassetid://10747362393",
        ["lucide-trash-2"] = "rbxassetid://10747362241",
        ["lucide-tree-deciduous"] = "rbxassetid://10747362534",
        ["lucide-tree-pine"] = "rbxassetid://10747362748",
        ["lucide-trees"] = "rbxassetid://10747363016",
        ["lucide-trending-down"] = "rbxassetid://10747363205",
        ["lucide-trending-up"] = "rbxassetid://10747363465",
        ["lucide-triangle"] = "rbxassetid://10747363621",
        ["lucide-trophy"] = "rbxassetid://10747363809",
        ["lucide-truck"] = "rbxassetid://10747364031",
        ["lucide-tv"] = "rbxassetid://10747364593",
        ["lucide-tv-2"] = "rbxassetid://10747364302",
        ["lucide-type"] = "rbxassetid://10747364761",
        ["lucide-umbrella"] = "rbxassetid://10747364971",
        ["lucide-underline"] = "rbxassetid://10747365191",
        ["lucide-undo"] = "rbxassetid://10747365484",
        ["lucide-undo-2"] = "rbxassetid://10747365359",
        ["lucide-unlink"] = "rbxassetid://10747365771",
        ["lucide-unlink-2"] = "rbxassetid://10747397871",
        ["lucide-unlock"] = "rbxassetid://10747366027",
        ["lucide-upload"] = "rbxassetid://10747366434",
        ["lucide-upload-cloud"] = "rbxassetid://10747366266",
        ["lucide-usb"] = "rbxassetid://10747366606",
        ["lucide-user"] = "rbxassetid://10747373176",
        ["lucide-user-check"] = "rbxassetid://10747371901",
        ["lucide-user-cog"] = "rbxassetid://10747372167",
        ["lucide-user-minus"] = "rbxassetid://10747372346",
        ["lucide-user-plus"] = "rbxassetid://10747372702",
        ["lucide-user-x"] = "rbxassetid://10747372992",
        ["lucide-users"] = "rbxassetid://10747373426",
        ["lucide-utensils"] = "rbxassetid://10747373821",
        ["lucide-utensils-crossed"] = "rbxassetid://10747373629",
        ["lucide-venetian-mask"] = "rbxassetid://10747374003",
        ["lucide-verified"] = "rbxassetid://10747374131",
        ["lucide-vibrate"] = "rbxassetid://10747374489",
        ["lucide-vibrate-off"] = "rbxassetid://10747374269",
        ["lucide-video"] = "rbxassetid://10747374938",
        ["lucide-video-off"] = "rbxassetid://10747374721",
        ["lucide-view"] = "rbxassetid://10747375132",
        ["lucide-voicemail"] = "rbxassetid://10747375281",
        ["lucide-volume"] = "rbxassetid://10747376008",
        ["lucide-volume-1"] = "rbxassetid://10747375450",
        ["lucide-volume-2"] = "rbxassetid://10747375679",
        ["lucide-volume-x"] = "rbxassetid://10747375880",
        ["lucide-wallet"] = "rbxassetid://10747376205",
        ["lucide-wand"] = "rbxassetid://10747376565",
        ["lucide-wand-2"] = "rbxassetid://10747376349",
        ["lucide-watch"] = "rbxassetid://10747376722",
        ["lucide-waves"] = "rbxassetid://10747376931",
        ["lucide-webcam"] = "rbxassetid://10747381992",
        ["lucide-wifi"] = "rbxassetid://10747382504",
        ["lucide-wifi-off"] = "rbxassetid://10747382268",
        ["lucide-wind"] = "rbxassetid://10747382750",
        ["lucide-wrap-text"] = "rbxassetid://10747383065",
        ["lucide-wrench"] = "rbxassetid://10747383470",
        ["lucide-x"] = "rbxassetid://10747384394",
        ["lucide-x-circle"] = "rbxassetid://10747383819",
        ["lucide-x-octagon"] = "rbxassetid://10747384037",
        ["lucide-x-square"] = "rbxassetid://10747384217",
        ["lucide-zoom-in"] = "rbxassetid://10747384552",
        ["lucide-zoom-out"] = "rbxassetid://10747384679",
        ["a-arrow-down"] = "rbxassetid://92867583610071",
        ["a-arrow-up"] = "rbxassetid://132318504999733",
        ["a-large-small"] = "rbxassetid://111491496660216",
        ["accessibility2"] = "rbxassetid://114029945302017",
        ["activity2"] = "rbxassetid://94212016861936",
        ["air-vent2"] = "rbxassetid://81517226012329",
        ["airplay2"] = "rbxassetid://115020759309179",
        ["alarm-clock-check"] = "rbxassetid://76437352099157",
        ["alarm-clock-minus"] = "rbxassetid://77364179863205",
        ["alarm-clock-off2"] = "rbxassetid://97904885874823",
        ["alarm-clock-plus"] = "rbxassetid://80468822979214",
        ["alarm-clock2"] = "rbxassetid://126259032907535",
        ["alarm-smoke"] = "rbxassetid://96965448419685",
        ["album2"] = "rbxassetid://127358331163602",
        ["align-center-horizontal2"] = "rbxassetid://81570549209434",
        ["align-center-vertical2"] = "rbxassetid://118470463752466",
        ["align-end-horizontal2"] = "rbxassetid://139502909745427",
        ["align-end-vertical2"] = "rbxassetid://96528869059554",
        ["align-horizontal-distribute-center2"] = "rbxassetid://97220086126656",
        ["align-horizontal-distribute-end2"] = "rbxassetid://106128590702022",
        ["align-horizontal-distribute-start2"] = "rbxassetid://76074660002997",
        ["align-horizontal-justify-center2"] = "rbxassetid://75732302772427",
        ["align-horizontal-justify-end2"] = "rbxassetid://129167626402283",
        ["align-horizontal-justify-start2"] = "rbxassetid://130161830325281",
        ["align-horizontal-space-around2"] = "rbxassetid://91646106782950",
        ["align-horizontal-space-between2"] = "rbxassetid://103886093046990",
        ["align-start-horizontal2"] = "rbxassetid://125674804697729",
        ["align-start-vertical2"] = "rbxassetid://105020230154823",
        ["align-vertical-distribute-center2"] = "rbxassetid://93791183635525",
        ["align-vertical-distribute-end2"] = "rbxassetid://139354223511433",
        ["align-vertical-distribute-start2"] = "rbxassetid://74961997822126",
        ["align-vertical-justify-center2"] = "rbxassetid://134754696166569",
        ["align-vertical-justify-end2"] = "rbxassetid://92569381441969",
        ["align-vertical-justify-start2"] = "rbxassetid://99692844572718",
        ["align-vertical-space-around2"] = "rbxassetid://96206012459190",
        ["align-vertical-space-between2"] = "rbxassetid://124998077349706",
        ["ambulance"] = "rbxassetid://78599995190651",
        ["ampersand"] = "rbxassetid://75272915739209",
        ["ampersands"] = "rbxassetid://126947193455996",
        ["amphora"] = "rbxassetid://137370389604364",
        ["anchor2"] = "rbxassetid://92181172123618",
        ["angry2"] = "rbxassetid://74237056000103",
        ["annoyed2"] = "rbxassetid://80064369052011",
        ["antenna"] = "rbxassetid://99628923540956",
        ["anvil"] = "rbxassetid://100203029845919",
        ["aperture2"] = "rbxassetid://83396154449972",
        ["app-window-mac"] = "rbxassetid://79587216113811",
        ["app-window"] = "rbxassetid://93142176757189",
        ["apple2"] = "rbxassetid://104349242902442",
        ["archive-restore2"] = "rbxassetid://78956681942188",
        ["archive-x"] = "rbxassetid://75830115088395",
        ["archive2"] = "rbxassetid://122180020814574",
        ["armchair2"] = "rbxassetid://105384358373973",
        ["arrow-big-down-dash"] = "rbxassetid://137987229582002",
        ["arrow-big-down2"] = "rbxassetid://81081164158885",
        ["arrow-big-left-dash"] = "rbxassetid://97827621354677",
        ["arrow-big-left2"] = "rbxassetid://85973092492641",
        ["arrow-big-right-dash"] = "rbxassetid://117825834972403",
        ["arrow-big-right2"] = "rbxassetid://82960676755590",
        ["arrow-big-up-dash"] = "rbxassetid://99260194327483",
        ["arrow-big-up2"] = "rbxassetid://93136954756149",
        ["arrow-down-0-1"] = "rbxassetid://120961896217875",
        ["arrow-down-1-0"] = "rbxassetid://93474255891850",
        ["arrow-down-a-z"] = "rbxassetid://99554596207900",
        ["arrow-down-from-line"] = "rbxassetid://132045845807798",
        ["arrow-down-left2"] = "rbxassetid://102899325237364",
        ["arrow-down-narrow-wide"] = "rbxassetid://129105261655061",
        ["arrow-down-right2"] = "rbxassetid://123109928624974",
        ["arrow-down-to-dot"] = "rbxassetid://101675355931221",
        ["arrow-down-to-line"] = "rbxassetid://87050478931254",
        ["arrow-down-up"] = "rbxassetid://85780258549577",
        ["arrow-down-wide-narrow"] = "rbxassetid://88461733425991",
        ["arrow-down-z-a"] = "rbxassetid://76115279362232",
        ["arrow-down2"] = "rbxassetid://98764963621439",
        ["arrow-left-from-line"] = "rbxassetid://87857914437603",
        ["arrow-left-right2"] = "rbxassetid://131324733048447",
        ["arrow-left-to-line"] = "rbxassetid://118645136026970",
        ["arrow-left2"] = "rbxassetid://102531941843733",
        ["arrow-right-from-line"] = "rbxassetid://74073639809355",
        ["arrow-right-left"] = "rbxassetid://77015754304300",
        ["arrow-right-to-line"] = "rbxassetid://78632510329852",
        ["arrow-right2"] = "rbxassetid://113692007244654",
        ["arrow-up-0-1"] = "rbxassetid://105257823943016",
        ["arrow-up-1-0"] = "rbxassetid://134175521693798",
        ["arrow-up-a-z"] = "rbxassetid://77763416595160",
        ["arrow-up-down2"] = "rbxassetid://81019887641527",
        ["arrow-up-from-dot"] = "rbxassetid://124408496673275",
        ["arrow-up-from-line"] = "rbxassetid://95777664626453",
        ["arrow-up-left2"] = "rbxassetid://123490598231261",
        ["arrow-up-narrow-wide"] = "rbxassetid://73006024672636",
        ["arrow-up-right2"] = "rbxassetid://129280608535523",
        ["arrow-up-to-line"] = "rbxassetid://108818207813537",
        ["arrow-up-wide-narrow"] = "rbxassetid://87437426951568",
        ["arrow-up-z-a"] = "rbxassetid://107546173611884",
        ["arrow-up2"] = "rbxassetid://89282378235317",
        ["arrows-up-from-line"] = "rbxassetid://133710016938621",
        ["asterisk2"] = "rbxassetid://88552752106723",
        ["at-sign2"] = "rbxassetid://79059152889146",
        ["atom"] = "rbxassetid://73167696981648",
        ["audio-lines"] = "rbxassetid://70930641819242",
        ["audio-waveform"] = "rbxassetid://86462036665209",
        ["award2"] = "rbxassetid://132740088158419",
        ["axe2"] = "rbxassetid://132405197863294",
        ["axis-3d2"] = "rbxassetid://122438676546804",
        ["baby2"] = "rbxassetid://93472926933440",
        ["backpack2"] = "rbxassetid://140420225386018",
        ["badge-alert"] = "rbxassetid://101829200081951",
        ["badge-cent"] = "rbxassetid://133345018873154",
        ["badge-check"] = "rbxassetid://76078495178149",
        ["badge-dollar-sign"] = "rbxassetid://127139803581141",
        ["badge-euro"] = "rbxassetid://120016477674659",
        ["badge-indian-rupee"] = "rbxassetid://75659682309981",
        ["badge-info"] = "rbxassetid://131995373201472",
        ["badge-japanese-yen"] = "rbxassetid://99081574588615",
        ["badge-minus"] = "rbxassetid://140321561183881",
        ["badge-percent"] = "rbxassetid://121359224294885",
        ["badge-plus"] = "rbxassetid://100325578561866",
        ["badge-pound-sterling"] = "rbxassetid://119688217279444",
        ["badge-question-mark"] = "rbxassetid://121464963737502",
        ["badge-russian-ruble"] = "rbxassetid://108839463659864",
        ["badge-swiss-franc"] = "rbxassetid://91447608372740",
        ["badge-turkish-lira"] = "rbxassetid://137839965873529",
        ["badge-x"] = "rbxassetid://122931434733842",
        ["badge"] = "rbxassetid://116620312917084",
        ["baggage-claim2"] = "rbxassetid://86922213051957",
        ["ban"] = "rbxassetid://90767043015246",
        ["banana2"] = "rbxassetid://140713420056179",
        ["bandage"] = "rbxassetid://129660129590770",
        ["banknote-arrow-down"] = "rbxassetid://139366449345199",
        ["banknote-arrow-up"] = "rbxassetid://133758343082529",
        ["banknote-x"] = "rbxassetid://95348701438065",
        ["banknote2"] = "rbxassetid://104840231536668",
        ["barcode2"] = "rbxassetid://118473018143689",
        ["barrel"] = "rbxassetid://130647115622774",
        ["baseline2"] = "rbxassetid://124677132511270",
        ["bath2"] = "rbxassetid://76031400297942",
        ["battery-charging2"] = "rbxassetid://80139357470047",
        ["battery-full2"] = "rbxassetid://70906718268972",
        ["battery-low2"] = "rbxassetid://139659256984314",
        ["battery-medium2"] = "rbxassetid://105934079398915",
        ["battery-plus"] = "rbxassetid://91931341486966",
        ["battery-warning"] = "rbxassetid://115230083817257",
        ["battery2"] = "rbxassetid://70765800346189",
        ["beaker2"] = "rbxassetid://80902539995520",
        ["bean-off"] = "rbxassetid://98164436608714",
        ["bean"] = "rbxassetid://89491967076869",
        ["bed-double2"] = "rbxassetid://73820193212911",
        ["bed-single2"] = "rbxassetid://113423940880634",
        ["bed2"] = "rbxassetid://97726529032925",
        ["beef"] = "rbxassetid://105850162318915",
        ["beer-off"] = "rbxassetid://120333134736361",
        ["beer2"] = "rbxassetid://116404978807744",
        ["bell-dot"] = "rbxassetid://93161277118810",
        ["bell-electric"] = "rbxassetid://100277767266983",
        ["bell-minus2"] = "rbxassetid://126334890449727",
        ["bell-off2"] = "rbxassetid://78560046118930",
        ["bell-plus2"] = "rbxassetid://77014333795836",
        ["bell-ring2"] = "rbxassetid://94612128913941",
        ["bell2"] = "rbxassetid://97392696311902",
        ["between-horizontal-end"] = "rbxassetid://81602774794322",
        ["between-horizontal-start"] = "rbxassetid://76112384929846",
        ["between-vertical-end"] = "rbxassetid://72817612571631",
        ["between-vertical-start"] = "rbxassetid://85278312190301",
        ["biceps-flexed"] = "rbxassetid://82004462003936",
        ["bike2"] = "rbxassetid://102930322246035",
        ["binary2"] = "rbxassetid://91751953950088",
        ["binoculars"] = "rbxassetid://101460003267896",
        ["biohazard"] = "rbxassetid://95956532900432",
        ["bird"] = "rbxassetid://132284145117371",
        ["birdhouse"] = "rbxassetid://83999157401433",
        ["bitcoin2"] = "rbxassetid://95459240442938",
        ["blend"] = "rbxassetid://111679612185257",
        ["blinds"] = "rbxassetid://71164165283925",
        ["blocks"] = "rbxassetid://72212693357737",
        ["bluetooth-connected2"] = "rbxassetid://96315134002985",
        ["bluetooth-off2"] = "rbxassetid://80600044218117",
        ["bluetooth-searching2"] = "rbxassetid://100673019606426",
        ["bluetooth2"] = "rbxassetid://90506573139443",
        ["bold2"] = "rbxassetid://116141470019166",
        ["bolt"] = "rbxassetid://102881251417484",
        ["bomb2"] = "rbxassetid://139223800924636",
        ["bone2"] = "rbxassetid://111242153474115",
        ["book-a"] = "rbxassetid://104067275658465",
        ["book-alert"] = "rbxassetid://124159928044853",
        ["book-audio"] = "rbxassetid://109208148317037",
        ["book-check"] = "rbxassetid://115999656081696",
        ["book-copy"] = "rbxassetid://108543407492005",
        ["book-dashed"] = "rbxassetid://127430784795958",
        ["book-down"] = "rbxassetid://101011730128222",
        ["book-headphones"] = "rbxassetid://108670200799574",
        ["book-heart"] = "rbxassetid://112788845135284",
        ["book-image"] = "rbxassetid://80808285757226",
        ["book-key"] = "rbxassetid://116024426170705",
        ["book-lock"] = "rbxassetid://118765061220571",
        ["book-marked"] = "rbxassetid://73211024251780",
        ["book-minus"] = "rbxassetid://112724962046282",
        ["book-open-check"] = "rbxassetid://130848362492667",
        ["book-open-text"] = "rbxassetid://100629528672195",
        ["book-open2"] = "rbxassetid://129845326810392",
        ["book-plus"] = "rbxassetid://140267785051233",
        ["book-text"] = "rbxassetid://94011772484232",
        ["book-type"] = "rbxassetid://97817304725443",
        ["book-up-2"] = "rbxassetid://130161620853665",
        ["book-up"] = "rbxassetid://98640174079190",
        ["book-user"] = "rbxassetid://128489189240523",
        ["book-x"] = "rbxassetid://118754548186537",
        ["book2"] = "rbxassetid://125383279695672",
        ["bookmark-check"] = "rbxassetid://93940443347986",
        ["bookmark-minus2"] = "rbxassetid://96807096039910",
        ["bookmark-plus2"] = "rbxassetid://121469724491615",
        ["bookmark-x"] = "rbxassetid://112272342584706",
        ["bookmark2"] = "rbxassetid://121093149326239",
        ["boom-box"] = "rbxassetid://99901322535868",
        ["bot-message-square"] = "rbxassetid://96145330292478",
        ["bot-off"] = "rbxassetid://140417690560013",
        ["bot2"] = "rbxassetid://80451686744860",
        ["bottle-wine"] = "rbxassetid://131675403196921",
        ["bow-arrow"] = "rbxassetid://124089655150375",
        ["box2"] = "rbxassetid://101768155599700",
        ["boxes2"] = "rbxassetid://136372617578355",
        ["braces"] = "rbxassetid://117761094704041",
        ["brackets"] = "rbxassetid://74368995728099",
        ["brain-circuit"] = "rbxassetid://70547962410202",
        ["brain-cog"] = "rbxassetid://132039205501538",
        ["brain"] = "rbxassetid://92424107303177",
        ["brick-wall-fire"] = "rbxassetid://92980588705520",
        ["brick-wall-shield"] = "rbxassetid://75954432775071",
        ["brick-wall"] = "rbxassetid://112878522258821",
        ["briefcase-business"] = "rbxassetid://129135125207283",
        ["briefcase-conveyor-belt"] = "rbxassetid://108665725653714",
        ["briefcase-medical"] = "rbxassetid://119917756334087",
        ["briefcase2"] = "rbxassetid://96754188164225",
        ["bring-to-front"] = "rbxassetid://132975903553748",
        ["brush-cleaning"] = "rbxassetid://71728977448805",
        ["brush2"] = "rbxassetid://127035535799640",
        ["bubbles"] = "rbxassetid://106183424168227",
        ["bug-off"] = "rbxassetid://88020025049245",
        ["bug-play"] = "rbxassetid://80107955888092",
        ["bug2"] = "rbxassetid://83626408925438",
        ["building-22"] = "rbxassetid://77873775611951",
        ["building2"] = "rbxassetid://110616258983082",
        ["bus-front"] = "rbxassetid://89863432456045",
        ["bus2"] = "rbxassetid://133798469717463",
        ["cable-car"] = "rbxassetid://128643682205596",
        ["cable"] = "rbxassetid://128449944504901",
        ["cake-slice"] = "rbxassetid://136769828413242",
        ["cake2"] = "rbxassetid://103131590503275",
        ["calculator2"] = "rbxassetid://74915716529646",
        ["calendar-1"] = "rbxassetid://98458364171044",
        ["calendar-arrow-down"] = "rbxassetid://108415736543437",
        ["calendar-arrow-up"] = "rbxassetid://70574654109118",
        ["calendar-check-22"] = "rbxassetid://120231170248276",
        ["calendar-check2"] = "rbxassetid://71551019465748",
        ["calendar-clock2"] = "rbxassetid://119132152594595",
        ["calendar-cog"] = "rbxassetid://122402172360287",
        ["calendar-days2"] = "rbxassetid://99072017568595",
        ["calendar-fold"] = "rbxassetid://117368871270394",
        ["calendar-heart2"] = "rbxassetid://88839008103676",
        ["calendar-minus-2"] = "rbxassetid://98846170279891",
        ["calendar-minus2"] = "rbxassetid://137354318924383",
        ["calendar-off2"] = "rbxassetid://109726151749217",
        ["calendar-plus-2"] = "rbxassetid://112264562093883",
        ["calendar-plus2"] = "rbxassetid://125266115249843",
        ["calendar-range2"] = "rbxassetid://103641849247576",
        ["calendar-search2"] = "rbxassetid://92010083223634",
        ["calendar-sync"] = "rbxassetid://78082218499697",
        ["calendar-x-22"] = "rbxassetid://107518051061147",
        ["calendar-x2"] = "rbxassetid://106703374806500",
        ["calendar2"] = "rbxassetid://114792700814035",
        ["camera-off2"] = "rbxassetid://81057636835256",
        ["camera2"] = "rbxassetid://79950339943067",
        ["candy-cane"] = "rbxassetid://71689468772492",
        ["candy-off"] = "rbxassetid://110232752314832",
        ["candy"] = "rbxassetid://107812129154678",
        ["cannabis"] = "rbxassetid://98792006538601",
        ["captions-off"] = "rbxassetid://105223545364193",
        ["captions"] = "rbxassetid://104960225031445",
        ["car-front"] = "rbxassetid://87380942739063",
        ["car-taxi-front"] = "rbxassetid://122455403384057",
        ["car2"] = "rbxassetid://121065933462582",
        ["caravan"] = "rbxassetid://120070979471783",
        ["card-sim"] = "rbxassetid://134490550095771",
        ["carrot2"] = "rbxassetid://119118221444304",
        ["case-lower"] = "rbxassetid://129303130603241",
        ["case-sensitive"] = "rbxassetid://125410273293056",
        ["case-upper"] = "rbxassetid://111633433531325",
        ["cassette-tape"] = "rbxassetid://137065788934157",
        ["cast2"] = "rbxassetid://98202245922071",
        ["castle"] = "rbxassetid://119275077187784",
        ["cat"] = "rbxassetid://124252153404931",
        ["cctv"] = "rbxassetid://99979894766624",
        ["chart-area"] = "rbxassetid://123446436762366",
        ["chart-bar-big"] = "rbxassetid://72336824986044",
        ["chart-bar-decreasing"] = "rbxassetid://107217459044963",
        ["chart-bar-increasing"] = "rbxassetid://88268905998571",
        ["chart-bar-stacked"] = "rbxassetid://98478751113024",
        ["chart-bar"] = "rbxassetid://105389816384108",
        ["chart-candlestick"] = "rbxassetid://125676898615697",
        ["chart-column-big"] = "rbxassetid://98598733210787",
        ["chart-column-decreasing"] = "rbxassetid://73586137373563",
        ["chart-column-increasing"] = "rbxassetid://120421615068601",
        ["chart-column-stacked"] = "rbxassetid://86031449675105",
        ["chart-column"] = "rbxassetid://97915995538580",
        ["chart-gantt"] = "rbxassetid://88811660555940",
        ["chart-line"] = "rbxassetid://101833156055618",
        ["chart-network"] = "rbxassetid://104027882693561",
        ["chart-no-axes-column-decreasing"] = "rbxassetid://123371717192542",
        ["chart-no-axes-column-increasing"] = "rbxassetid://140383830943049",
        ["chart-no-axes-column"] = "rbxassetid://94078751170351",
        ["chart-no-axes-combined"] = "rbxassetid://121424233161912",
        ["chart-no-axes-gantt"] = "rbxassetid://131936541106368",
        ["chart-pie"] = "rbxassetid://113412261630136",
        ["chart-scatter"] = "rbxassetid://108217585014571",
        ["chart-spline"] = "rbxassetid://90307460742494",
        ["check-check"] = "rbxassetid://95183312173858",
        ["check-line"] = "rbxassetid://115122343485290",
        ["check2"] = "rbxassetid://93898873302694",
        ["chef-hat2"] = "rbxassetid://121744015002573",
        ["cherry2"] = "rbxassetid://139519182403183",
        ["chess-bishop"] = "rbxassetid://121701705580238",
        ["chess-king"] = "rbxassetid://90885687223462",
        ["chess-knight"] = "rbxassetid://96467707042169",
        ["chess-pawn"] = "rbxassetid://111318574652751",
        ["chess-queen"] = "rbxassetid://98304702099749",
        ["chess-rook"] = "rbxassetid://76223925830262",
        ["chevron-down2"] = "rbxassetid://134243273101015",
        ["chevron-first2"] = "rbxassetid://105243363790238",
        ["chevron-last2"] = "rbxassetid://89268452603731",
        ["chevron-left2"] = "rbxassetid://73780377692148",
        ["chevron-right2"] = "rbxassetid://92473583511724",
        ["chevron-up2"] = "rbxassetid://122444883127455",
        ["chevrons-down-up2"] = "rbxassetid://139404716013205",
        ["chevrons-down2"] = "rbxassetid://100524612205956",
        ["chevrons-left-right-ellipsis"] = "rbxassetid://125035817741526",
        ["chevrons-left-right2"] = "rbxassetid://87910685945204",
        ["chevrons-left2"] = "rbxassetid://82617201744347",
        ["chevrons-right-left2"] = "rbxassetid://87149546686569",
        ["chevrons-right2"] = "rbxassetid://139121276490483",
        ["chevrons-up-down2"] = "rbxassetid://131833120209646",
        ["chevrons-up2"] = "rbxassetid://100467452364672",
        ["chromium"] = "rbxassetid://128165143739006",
        ["church"] = "rbxassetid://113714744350666",
        ["cigarette-off"] = "rbxassetid://77797883078452",
        ["circle-alert"] = "rbxassetid://83898160590116",
        ["circle-arrow-down"] = "rbxassetid://95901860261344",
        ["circle-arrow-left"] = "rbxassetid://102148876968988",
        ["circle-arrow-out-down-left"] = "rbxassetid://140598097856694",
        ["circle-arrow-out-down-right"] = "rbxassetid://119952801379305",
        ["circle-arrow-out-up-left"] = "rbxassetid://132858212688303",
        ["circle-arrow-out-up-right"] = "rbxassetid://81783743753173",
        ["circle-arrow-right"] = "rbxassetid://70786767999559",
        ["circle-arrow-up"] = "rbxassetid://84395128546494",
        ["circle-check-big"] = "rbxassetid://93202927221730",
        ["circle-check"] = "rbxassetid://85262178816537",
        ["circle-chevron-down"] = "rbxassetid://137069490345718",
        ["circle-chevron-left"] = "rbxassetid://130250009740827",
        ["circle-chevron-right"] = "rbxassetid://125943696958495",
        ["circle-chevron-up"] = "rbxassetid://111223574026321",
        ["circle-dashed"] = "rbxassetid://126799443883746",
        ["circle-divide"] = "rbxassetid://106398997754208",
        ["circle-dollar-sign"] = "rbxassetid://91106238890387",
        ["circle-dot-dashed"] = "rbxassetid://111451232827180",
        ["circle-dot2"] = "rbxassetid://82947033619201",
        ["circle-ellipsis2"] = "rbxassetid://91687150884779",
        ["circle-equal"] = "rbxassetid://95133963751438",
        ["circle-fading-arrow-up"] = "rbxassetid://104648212910336",
        ["circle-fading-plus"] = "rbxassetid://91847890443490",
        ["circle-gauge"] = "rbxassetid://108157549473765",
        ["circle-minus"] = "rbxassetid://133556159576809",
        ["circle-off"] = "rbxassetid://97923456918886",
        ["circle-parking-off"] = "rbxassetid://128369410981252",
        ["circle-parking"] = "rbxassetid://124034962915196",
        ["circle-pause"] = "rbxassetid://139337739700879",
        ["circle-percent"] = "rbxassetid://133311912860256",
        ["circle-play"] = "rbxassetid://120408917249739",
        ["circle-plus"] = "rbxassetid://113157136350384",
        ["circle-pound-sterling"] = "rbxassetid://105476153083828",
        ["circle-power"] = "rbxassetid://140676030155098",
        ["circle-question-mark"] = "rbxassetid://97516698664325",
        ["circle-slash-2"] = "rbxassetid://136766902186549",
        ["circle-slash"] = "rbxassetid://125206439913049",
        ["circle-small"] = "rbxassetid://73685402843600",
        ["circle-star"] = "rbxassetid://120318414957104",
        ["circle-stop"] = "rbxassetid://87400503942659",
        ["circle-user-round"] = "rbxassetid://95489465399880",
        ["circle-user"] = "rbxassetid://136220511671311",
        ["circle-x"] = "rbxassetid://76821953846248",
        ["circle2"] = "rbxassetid://130359823580534",
        ["circuit-board"] = "rbxassetid://107695264369312",
        ["citrus2"] = "rbxassetid://139018222976433",
        ["clapperboard2"] = "rbxassetid://132660667070200",
        ["clipboard-check2"] = "rbxassetid://92649798577170",
        ["clipboard-clock"] = "rbxassetid://123957515687745",
        ["clipboard-copy2"] = "rbxassetid://125851897718493",
        ["clipboard-list2"] = "rbxassetid://96460215958908",
        ["clipboard-minus"] = "rbxassetid://107968008485671",
        ["clipboard-paste"] = "rbxassetid://74382068849983",
        ["clipboard-pen-line"] = "rbxassetid://77711589791615",
        ["clipboard-pen"] = "rbxassetid://75290966822953",
        ["clipboard-plus"] = "rbxassetid://134285318675662",
        ["clipboard-type2"] = "rbxassetid://89949374318028",
        ["clipboard-x2"] = "rbxassetid://102222456890103",
        ["clipboard2"] = "rbxassetid://89601995828423",
        ["clock-13"] = "rbxassetid://129363225422045",
        ["clock-102"] = "rbxassetid://104332695855541",
        ["clock-112"] = "rbxassetid://119023205186105",
        ["clock-122"] = "rbxassetid://117789618723068",
        ["clock-22"] = "rbxassetid://134710777209413",
        ["clock-32"] = "rbxassetid://136385631189327",
        ["clock-42"] = "rbxassetid://121808839832144",
        ["clock-52"] = "rbxassetid://85082019959457",
        ["clock-62"] = "rbxassetid://71009733505593",
        ["clock-72"] = "rbxassetid://103111188546225",
        ["clock-82"] = "rbxassetid://110059272125337",
        ["clock-92"] = "rbxassetid://77610027126437",
        ["clock-alert"] = "rbxassetid://97157344465162",
        ["clock-arrow-down"] = "rbxassetid://92349314416042",
        ["clock-arrow-up"] = "rbxassetid://111484286332629",
        ["clock-check"] = "rbxassetid://85231630218857",
        ["clock-fading"] = "rbxassetid://93205297285245",
        ["clock-plus"] = "rbxassetid://93367709263150",
        ["clock2"] = "rbxassetid://121808839832144",
        ["closed-caption"] = "rbxassetid://99832644030788",
        ["cloud-alert"] = "rbxassetid://91967273658626",
        ["cloud-check"] = "rbxassetid://97318598202432",
        ["cloud-cog2"] = "rbxassetid://96497764065749",
        ["cloud-download"] = "rbxassetid://121435581993566",
        ["cloud-drizzle2"] = "rbxassetid://139525315752605",
        ["cloud-fog2"] = "rbxassetid://76650233148776",
        ["cloud-hail2"] = "rbxassetid://72320462748242",
        ["cloud-lightning2"] = "rbxassetid://133517088924849",
        ["cloud-moon-rain2"] = "rbxassetid://127667837827018",
        ["cloud-moon2"] = "rbxassetid://71938114737914",
        ["cloud-off2"] = "rbxassetid://131907154501444",
        ["cloud-rain-wind2"] = "rbxassetid://107414583736721",
        ["cloud-rain2"] = "rbxassetid://105547081967408",
        ["cloud-snow2"] = "rbxassetid://72307126270226",
        ["cloud-sun-rain2"] = "rbxassetid://99041604425705",
        ["cloud-sun2"] = "rbxassetid://86114208148727",
        ["cloud-upload"] = "rbxassetid://93307473217005",
        ["cloud2"] = "rbxassetid://121226497050352",
        ["cloudy2"] = "rbxassetid://105360479023346",
        ["clover2"] = "rbxassetid://74925550436750",
        ["club"] = "rbxassetid://108490365816628",
        ["code-xml"] = "rbxassetid://130150477351734",
        ["code2"] = "rbxassetid://107380207681249",
        ["codepen2"] = "rbxassetid://135643965971885",
        ["codesandbox2"] = "rbxassetid://106911852964823",
        ["coffee2"] = "rbxassetid://106864403231093",
        ["cog2"] = "rbxassetid://116544501716299",
        ["coins2"] = "rbxassetid://116510979641930",
        ["columns-2"] = "rbxassetid://113004100221850",
        ["columns-3-cog"] = "rbxassetid://121589691981064",
        ["columns-3"] = "rbxassetid://115223357399375",
        ["columns-4"] = "rbxassetid://130807991968419",
        ["combine"] = "rbxassetid://79908476334048",
        ["command2"] = "rbxassetid://93648221906330",
        ["compass2"] = "rbxassetid://115123411028382",
        ["component2"] = "rbxassetid://110027788875080",
        ["computer"] = "rbxassetid://77480056459407",
        ["concierge-bell2"] = "rbxassetid://140384259310436",
        ["cone"] = "rbxassetid://97759550688437",
        ["construction"] = "rbxassetid://106539489968173",
        ["contact-round"] = "rbxassetid://71907624112229",
        ["contact2"] = "rbxassetid://75868297719012",
        ["container"] = "rbxassetid://91507237573499",
        ["contrast2"] = "rbxassetid://112796643981497",
        ["cookie2"] = "rbxassetid://73159504540002",
        ["cooking-pot"] = "rbxassetid://94959783129799",
        ["copy-check"] = "rbxassetid://91177247988892",
        ["copy-minus"] = "rbxassetid://109524509933035",
        ["copy-plus"] = "rbxassetid://113618379616952",
        ["copy-slash"] = "rbxassetid://93805787810390",
        ["copy-x"] = "rbxassetid://106557557978061",
        ["copy2"] = "rbxassetid://78979572434545",
        ["copyleft2"] = "rbxassetid://78559055698593",
        ["copyright2"] = "rbxassetid://129433635747111",
        ["corner-down-left2"] = "rbxassetid://90473561177832",
        ["corner-down-right2"] = "rbxassetid://86512767702085",
        ["corner-left-down2"] = "rbxassetid://139876989150630",
        ["corner-left-up2"] = "rbxassetid://126228268096099",
        ["corner-right-down2"] = "rbxassetid://89237035551302",
        ["corner-right-up2"] = "rbxassetid://112851237026705",
        ["corner-up-left2"] = "rbxassetid://84669279763024",
        ["corner-up-right2"] = "rbxassetid://115099889693145",
        ["cpu2"] = "rbxassetid://77549309870247",
        ["creative-commons"] = "rbxassetid://90408210735312",
        ["credit-card"] = "rbxassetid://99163352872346",
        ["croissant2"] = "rbxassetid://130710485559420",
        ["crop2"] = "rbxassetid://116344601101413",
        ["cross2"] = "rbxassetid://101833377863588",
        ["crosshair2"] = "rbxassetid://134242818164054",
        ["crown2"] = "rbxassetid://127843403295538",
        ["cuboid"] = "rbxassetid://75618807946111",
        ["cup-soda2"] = "rbxassetid://121098640829562",
        ["currency2"] = "rbxassetid://90551250119972",
        ["cylinder"] = "rbxassetid://90569677179169",
        ["dam"] = "rbxassetid://76874486231393",
        ["database-backup"] = "rbxassetid://103403210984699",
        ["database-zap"] = "rbxassetid://131199921258418",
        ["database2"] = "rbxassetid://126791525623846",
        ["decimals-arrow-left"] = "rbxassetid://120198500638749",
        ["decimals-arrow-right"] = "rbxassetid://118263047146797",
        ["delete2"] = "rbxassetid://126279426372342",
        ["dessert"] = "rbxassetid://71508133278830",
        ["diameter"] = "rbxassetid://97429051503783",
        ["diamond-minus"] = "rbxassetid://128989071438290",
        ["diamond-percent"] = "rbxassetid://107717860105959",
        ["diamond-plus"] = "rbxassetid://134701163723675",
        ["diamond2"] = "rbxassetid://105846996304890",
        ["dice-12"] = "rbxassetid://112650149591038",
        ["dice-22"] = "rbxassetid://112278274566793",
        ["dice-32"] = "rbxassetid://118526270626312",
        ["dice-42"] = "rbxassetid://113365650364004",
        ["dice-52"] = "rbxassetid://72768312430593",
        ["dice-62"] = "rbxassetid://85376239182543",
        ["dices2"] = "rbxassetid://81268120302865",
        ["diff2"] = "rbxassetid://135052708609715",
        ["disc-2"] = "rbxassetid://91419420404185",
        ["disc-3"] = "rbxassetid://135470554736048",
        ["disc-album"] = "rbxassetid://74693460404344",
        ["disc2"] = "rbxassetid://101908120120777",
        ["divide2"] = "rbxassetid://136678191878278",
        ["dna-off"] = "rbxassetid://89612426361540",
        ["dna"] = "rbxassetid://74007982981741",
        ["dock"] = "rbxassetid://121997427160252",
        ["dog"] = "rbxassetid://71920105558570",
        ["dollar-sign2"] = "rbxassetid://127320961224019",
        ["donut"] = "rbxassetid://72204922742657",
        ["door-closed-locked"] = "rbxassetid://74027613267551",
        ["door-closed"] = "rbxassetid://136249099949073",
        ["door-open"] = "rbxassetid://91306356501736",
        ["dot"] = "rbxassetid://137321056643916",
        ["download2"] = "rbxassetid://134814648082393",
        ["drafting-compass"] = "rbxassetid://99701976182841",
        ["drama"] = "rbxassetid://110297795801577",
        ["dribbble"] = "rbxassetid://80231809663849",
        ["drill"] = "rbxassetid://108644821412796",
        ["drone"] = "rbxassetid://117299095794783",
        ["droplet-off"] = "rbxassetid://119365002225172",
        ["droplet2"] = "rbxassetid://100597455015098",
        ["droplets2"] = "rbxassetid://140111846025180",
        ["drum"] = "rbxassetid://136979060344890",
        ["drumstick2"] = "rbxassetid://104662462521709",
        ["dumbbell"] = "rbxassetid://80277236776212",
        ["ear-off"] = "rbxassetid://87421916192807",
        ["ear"] = "rbxassetid://121894949934209",
        ["earth-lock"] = "rbxassetid://88814147073745",
        ["earth"] = "rbxassetid://76231597751076",
        ["eclipse"] = "rbxassetid://114829622118222",
        ["egg-fried2"] = "rbxassetid://90622538210545",
        ["egg-off"] = "rbxassetid://92288321309285",
        ["egg2"] = "rbxassetid://117851493400222",
        ["ellipsis-vertical"] = "rbxassetid://117978708573781",
        ["ellipsis"] = "rbxassetid://140019550645825",
        ["equal-approximately"] = "rbxassetid://105382689698323",
        ["equal-not2"] = "rbxassetid://76864449458032",
        ["equal2"] = "rbxassetid://123467780715624",
        ["eraser2"] = "rbxassetid://133957773112410",
        ["ethernet-port"] = "rbxassetid://75391715149314",
        ["euro2"] = "rbxassetid://72229646524456",
        ["ev-charger"] = "rbxassetid://97906158859623",
        ["expand2"] = "rbxassetid://137492887754537",
        ["external-link2"] = "rbxassetid://129331830773832",
        ["eye-closed"] = "rbxassetid://111063268625789",
        ["eye-off2"] = "rbxassetid://135928786788378",
        ["eye2"] = "rbxassetid://100033680381365",
        ["facebook"] = "rbxassetid://72098528632192",
        ["factory2"] = "rbxassetid://102170024318039",
        ["fan2"] = "rbxassetid://78391400440696",
        ["fast-forward2"] = "rbxassetid://121615540167909",
        ["feather2"] = "rbxassetid://91872927606406",
        ["fence"] = "rbxassetid://123451565578029",
        ["ferris-wheel"] = "rbxassetid://79729205796176",
        ["figma2"] = "rbxassetid://134182122852301",
        ["file-archive2"] = "rbxassetid://77018106869967",
        ["file-axis-3d2"] = "rbxassetid://133912328009885",
        ["file-badge2"] = "rbxassetid://74564895394477",
        ["file-box2"] = "rbxassetid://119264004071690",
        ["file-braces-corner"] = "rbxassetid://77253337986109",
        ["file-braces"] = "rbxassetid://95314128621234",
        ["file-chart-column-increasing"] = "rbxassetid://134449481172067",
        ["file-chart-column"] = "rbxassetid://82048481252560",
        ["file-chart-line"] = "rbxassetid://71954360551345",
        ["file-chart-pie"] = "rbxassetid://81072193564497",
        ["file-check-corner"] = "rbxassetid://76295552859171",
        ["file-check2"] = "rbxassetid://82604001452455",
        ["file-clock2"] = "rbxassetid://102325208830990",
        ["file-code-corner"] = "rbxassetid://78293841184371",
        ["file-code2"] = "rbxassetid://130978036895504",
        ["file-cog2"] = "rbxassetid://101385347151368",
        ["file-diff2"] = "rbxassetid://96147216772241",
        ["file-digit2"] = "rbxassetid://89220220354580",
        ["file-down2"] = "rbxassetid://120650154178290",
        ["file-exclamation-point"] = "rbxassetid://102821865889635",
        ["file-headphone"] = "rbxassetid://100533735901986",
        ["file-heart2"] = "rbxassetid://132214916401696",
        ["file-image2"] = "rbxassetid://123334057511782",
        ["file-input2"] = "rbxassetid://124728604166044",
        ["file-key2"] = "rbxassetid://118790255921100",
        ["file-lock2"] = "rbxassetid://72170228691242",
        ["file-minus-corner"] = "rbxassetid://119263271735124",
        ["file-minus2"] = "rbxassetid://111014798459222",
        ["file-music"] = "rbxassetid://134948051536671",
        ["file-output2"] = "rbxassetid://92146832572911",
        ["file-pen-line"] = "rbxassetid://104622936345006",
        ["file-pen"] = "rbxassetid://79556179730240",
        ["file-play"] = "rbxassetid://89006821567838",
        ["file-plus-corner"] = "rbxassetid://76544604043974",
        ["file-plus2"] = "rbxassetid://78881710800060",
        ["file-question-mark"] = "rbxassetid://127617422859576",
        ["file-scan2"] = "rbxassetid://129480105228213",
        ["file-search-corner"] = "rbxassetid://90974165234008",
        ["file-search2"] = "rbxassetid://97780235974933",
        ["file-signal"] = "rbxassetid://122070252538165",
        ["file-sliders"] = "rbxassetid://85787771732439",
        ["file-spreadsheet2"] = "rbxassetid://134501869359270",
        ["file-stack"] = "rbxassetid://138929929862605",
        ["file-symlink2"] = "rbxassetid://91865722036510",
        ["file-terminal2"] = "rbxassetid://116757454755476",
        ["file-text2"] = "rbxassetid://90496405707281",
        ["file-type-corner"] = "rbxassetid://124902230275209",
        ["file-type2"] = "rbxassetid://115272552799361",
        ["file-up2"] = "rbxassetid://131173039312748",
        ["file-user"] = "rbxassetid://99552018455009",
        ["file-video-camera"] = "rbxassetid://81719056173960",
        ["file-volume2"] = "rbxassetid://111264764438958",
        ["file-x-corner"] = "rbxassetid://87554136773609",
        ["file-x2"] = "rbxassetid://107333775515154",
        ["file2"] = "rbxassetid://74748492079329",
        ["files2"] = "rbxassetid://102806336233202",
        ["film2"] = "rbxassetid://120978945609706",
        ["fingerprint2"] = "rbxassetid://112173305232811",
        ["fire-extinguisher"] = "rbxassetid://111643493006960",
        ["fish-off"] = "rbxassetid://89756724887508",
        ["fish-symbol"] = "rbxassetid://118475177681618",
        ["fish"] = "rbxassetid://124360663785796",
        ["flag-off2"] = "rbxassetid://112944528856799",
        ["flag-triangle-left2"] = "rbxassetid://88045221285272",
        ["flag-triangle-right2"] = "rbxassetid://108292480304566",
        ["flag2"] = "rbxassetid://78183383236196",
        ["flame-kindling"] = "rbxassetid://139728976917928",
        ["flame2"] = "rbxassetid://98218034436456",
        ["flashlight-off2"] = "rbxassetid://79780362871740",
        ["flashlight2"] = "rbxassetid://100286985600444",
        ["flask-conical-off"] = "rbxassetid://112597970025298",
        ["flask-conical2"] = "rbxassetid://128406680901165",
        ["flask-round2"] = "rbxassetid://127508287324940",
        ["flip-horizontal-22"] = "rbxassetid://103726993598186",
        ["flip-horizontal2"] = "rbxassetid://122937530107837",
        ["flip-vertical-22"] = "rbxassetid://103836358956328",
        ["flip-vertical2"] = "rbxassetid://108003917346888",
        ["flower-22"] = "rbxassetid://72934574245145",
        ["flower2"] = "rbxassetid://86129438272762",
        ["focus2"] = "rbxassetid://87493973153317",
        ["fold-horizontal"] = "rbxassetid://92835712442240",
        ["fold-vertical"] = "rbxassetid://108873727253656",
        ["folder-archive2"] = "rbxassetid://97312009460206",
        ["folder-check2"] = "rbxassetid://128492920904557",
        ["folder-clock2"] = "rbxassetid://111964836738545",
        ["folder-closed2"] = "rbxassetid://118286209350843",
        ["folder-code"] = "rbxassetid://70624096349370",
        ["folder-cog2"] = "rbxassetid://85299519462846",
        ["folder-dot"] = "rbxassetid://138687772725278",
        ["folder-down2"] = "rbxassetid://118044108459225",
        ["folder-git-2"] = "rbxassetid://101394054141166",
        ["folder-git"] = "rbxassetid://121885778095158",
        ["folder-heart2"] = "rbxassetid://79104747211105",
        ["folder-input2"] = "rbxassetid://90699920697871",
        ["folder-kanban"] = "rbxassetid://78313285104072",
        ["folder-key2"] = "rbxassetid://85270407596791",
        ["folder-lock2"] = "rbxassetid://119201572260567",
        ["folder-minus2"] = "rbxassetid://85648718999010",
        ["folder-open-dot"] = "rbxassetid://74741494767354",
        ["folder-open2"] = "rbxassetid://76018996254888",
        ["folder-output2"] = "rbxassetid://101532447937612",
        ["folder-pen"] = "rbxassetid://112770491173911",
        ["folder-plus2"] = "rbxassetid://91865663406119",
        ["folder-root"] = "rbxassetid://103333751154693",
        ["folder-search-22"] = "rbxassetid://71276453442655",
        ["folder-search2"] = "rbxassetid://110568075123861",
        ["folder-symlink2"] = "rbxassetid://127485747227189",
        ["folder-sync"] = "rbxassetid://91544602659796",
        ["folder-tree2"] = "rbxassetid://85577554337861",
        ["folder-up2"] = "rbxassetid://72008269765857",
        ["folder-x2"] = "rbxassetid://91699618247635",
        ["folder2"] = "rbxassetid://80846616596607",
        ["folders2"] = "rbxassetid://110351216219061",
        ["footprints"] = "rbxassetid://139192589041315",
        ["forklift"] = "rbxassetid://72030930983101",
        ["forward2"] = "rbxassetid://97545944739523",
        ["frame2"] = "rbxassetid://109080612832751",
        ["framer2"] = "rbxassetid://108384807262391",
        ["frown2"] = "rbxassetid://124407301067982",
        ["fuel2"] = "rbxassetid://106447647274511",
        ["fullscreen"] = "rbxassetid://77793665526178",
        ["funnel-plus"] = "rbxassetid://100780233821928",
        ["funnel-x"] = "rbxassetid://70984385812555",
        ["funnel"] = "rbxassetid://108829540827529",
        ["gallery-horizontal-end"] = "rbxassetid://74672430161161",
        ["gallery-horizontal"] = "rbxassetid://80004001442122",
        ["gallery-thumbnails"] = "rbxassetid://136219289862706",
        ["gallery-vertical-end"] = "rbxassetid://106461402088317",
        ["gallery-vertical"] = "rbxassetid://119299431466725",
        ["gamepad-22"] = "rbxassetid://92483947987410",
        ["gamepad-directional"] = "rbxassetid://84342305212226",
        ["gamepad2"] = "rbxassetid://121607283959010",
        ["gauge2"] = "rbxassetid://110273524101447",
        ["gavel2"] = "rbxassetid://78952298198456",
        ["gem2"] = "rbxassetid://112904952151156",
        ["georgian-lari"] = "rbxassetid://98084432591687",
        ["ghost2"] = "rbxassetid://113822048130017",
        ["gift2"] = "rbxassetid://109855212076373",
        ["git-branch-minus"] = "rbxassetid://97385010649411",
        ["git-branch-plus2"] = "rbxassetid://125944221134316",
        ["git-branch2"] = "rbxassetid://90490195516649",
        ["git-commit-horizontal"] = "rbxassetid://133646041800147",
        ["git-commit-vertical"] = "rbxassetid://122098032990350",
        ["git-compare-arrows"] = "rbxassetid://84874426520216",
        ["git-compare2"] = "rbxassetid://91945124438792",
        ["git-fork2"] = "rbxassetid://89954992404765",
        ["git-graph"] = "rbxassetid://86166832019304",
        ["git-merge2"] = "rbxassetid://131833355158059",
        ["git-pull-request-arrow"] = "rbxassetid://94507974577439",
        ["git-pull-request-closed2"] = "rbxassetid://78070600389091",
        ["git-pull-request-create-arrow"] = "rbxassetid://127422677061091",
        ["git-pull-request-create"] = "rbxassetid://105929577383926",
        ["git-pull-request-draft2"] = "rbxassetid://76173459869943",
        ["git-pull-request2"] = "rbxassetid://138463010991471",
        ["github"] = "rbxassetid://120349554354380",
        ["gitlab"] = "rbxassetid://114054627192933",
        ["glass-water2"] = "rbxassetid://115526102400988",
        ["glasses2"] = "rbxassetid://87936407455373",
        ["globe-lock"] = "rbxassetid://134065526704402",
        ["globe2"] = "rbxassetid://114238209622913",
        ["goal"] = "rbxassetid://120517954878160",
        ["gpu"] = "rbxassetid://95577823614219",
        ["graduation-cap2"] = "rbxassetid://93771896340220",
        ["grape2"] = "rbxassetid://134760640415561",
        ["grid-2x2-check"] = "rbxassetid://138468840220821",
        ["grid-2x2-plus"] = "rbxassetid://91811610580247",
        ["grid-2x2-x"] = "rbxassetid://72407303981388",
        ["grid-2x2"] = "rbxassetid://99050491897640",
        ["grid-3x2"] = "rbxassetid://95528684210010",
        ["grid-3x3"] = "rbxassetid://70419024781206",
        ["grip-horizontal2"] = "rbxassetid://136255899715930",
        ["grip-vertical2"] = "rbxassetid://137183678565296",
        ["grip"] = "rbxassetid://109058783556768",
        ["group"] = "rbxassetid://107643418926671",
        ["guitar"] = "rbxassetid://75915531867926",
        ["ham"] = "rbxassetid://74465607934635",
        ["hamburger"] = "rbxassetid://93086916815495",
        ["hammer2"] = "rbxassetid://83545120140895",
        ["hand-coins"] = "rbxassetid://126990543175462",
        ["hand-fist"] = "rbxassetid://83341608917591",
        ["hand-grab"] = "rbxassetid://88867162163985",
        ["hand-heart"] = "rbxassetid://117507367668412",
        ["hand-helping"] = "rbxassetid://89897738419446",
        ["hand-metal2"] = "rbxassetid://113619498548713",
        ["hand-platter"] = "rbxassetid://88594727743168",
        ["hand2"] = "rbxassetid://130703864968637",
        ["handbag"] = "rbxassetid://135675846264061",
        ["handshake"] = "rbxassetid://78442115255814",
        ["hard-drive-download"] = "rbxassetid://73913801230614",
        ["hard-drive-upload"] = "rbxassetid://85762133615118",
        ["hard-drive2"] = "rbxassetid://88183305858463",
        ["hard-hat2"] = "rbxassetid://128050846767382",
        ["hash2"] = "rbxassetid://82890331678520",
        ["hat-glasses"] = "rbxassetid://101165538224815",
        ["haze2"] = "rbxassetid://108857561768901",
        ["hdmi-port"] = "rbxassetid://103693661037020",
        ["heading-1"] = "rbxassetid://118129315662110",
        ["heading-2"] = "rbxassetid://110209069670094",
        ["heading-3"] = "rbxassetid://90267885237062",
        ["heading-4"] = "rbxassetid://129625620307602",
        ["heading-5"] = "rbxassetid://120386663181267",
        ["heading-6"] = "rbxassetid://90959079775093",
        ["heading"] = "rbxassetid://129254312067735",
        ["headphone-off"] = "rbxassetid://85038251615641",
        ["headphones2"] = "rbxassetid://118833729589183",
        ["headset"] = "rbxassetid://129269236787694",
        ["heart-crack2"] = "rbxassetid://110987638564119",
        ["heart-handshake2"] = "rbxassetid://111483078692002",
        ["heart-minus"] = "rbxassetid://96827380163326",
        ["heart-off2"] = "rbxassetid://89748414415617",
        ["heart-plus"] = "rbxassetid://94877796283249",
        ["heart-pulse2"] = "rbxassetid://129352925579546",
        ["heart2"] = "rbxassetid://116559368303288",
        ["heater"] = "rbxassetid://140478466880916",
        ["helicopter"] = "rbxassetid://111557171735930",
        ["hexagon2"] = "rbxassetid://127592089339199",
        ["highlighter2"] = "rbxassetid://77411555641113",
        ["history2"] = "rbxassetid://123980022019922",
        ["hop-off"] = "rbxassetid://103386036934034",
        ["hop"] = "rbxassetid://82778923997672",
        ["hospital"] = "rbxassetid://105868763850707",
        ["hotel"] = "rbxassetid://132283390859718",
        ["hourglass2"] = "rbxassetid://86160434939203",
        ["house-heart"] = "rbxassetid://136054771868597",
        ["house-plug"] = "rbxassetid://71438263712075",
        ["house-plus"] = "rbxassetid://118495165208309",
        ["house-wifi"] = "rbxassetid://126495519725698",
        ["house"] = "rbxassetid://98755624629571",
        ["ice-cream-bowl"] = "rbxassetid://124867218454386",
        ["ice-cream-cone"] = "rbxassetid://90751397288639",
        ["id-card-lanyard"] = "rbxassetid://90761480469224",
        ["id-card"] = "rbxassetid://75354294622640",
        ["image-down"] = "rbxassetid://78972295741235",
        ["image-minus2"] = "rbxassetid://101066016918565",
        ["image-off2"] = "rbxassetid://81934811700938",
        ["image-play"] = "rbxassetid://129501806784210",
        ["image-plus2"] = "rbxassetid://70391970623917",
        ["image-up"] = "rbxassetid://126610009605241",
        ["image-upscale"] = "rbxassetid://106963545024679",
        ["images"] = "rbxassetid://79350649395557",
        ["import2"] = "rbxassetid://116545008906029",
        ["inbox2"] = "rbxassetid://112591360302868",
        ["indian-rupee2"] = "rbxassetid://113038778381805",
        ["infinity2"] = "rbxassetid://98083086936965",
        ["info2"] = "rbxassetid://124560466474914",
        ["inspection-panel"] = "rbxassetid://70905313146088",
        ["instagram"] = "rbxassetid://119864798614855",
        ["italic2"] = "rbxassetid://96220378864282",
        ["iteration-ccw"] = "rbxassetid://140221832794083",
        ["iteration-cw"] = "rbxassetid://95534489554662",
        ["japanese-yen2"] = "rbxassetid://106362863465813",
        ["joystick2"] = "rbxassetid://99416790224739",
        ["kanban"] = "rbxassetid://125934100055431",
        ["kayak"] = "rbxassetid://136107544609389",
        ["key-round"] = "rbxassetid://83619031955390",
        ["key-square"] = "rbxassetid://94621420033649",
        ["key2"] = "rbxassetid://96510194465420",
        ["keyboard-music"] = "rbxassetid://121058541758636",
        ["keyboard-off"] = "rbxassetid://92466375369772",
        ["keyboard2"] = "rbxassetid://121474456068237",
        ["lamp-ceiling2"] = "rbxassetid://80032758469141",
        ["lamp-desk2"] = "rbxassetid://85290686983238",
        ["lamp-floor2"] = "rbxassetid://104585881375892",
        ["lamp-wall-down2"] = "rbxassetid://91271394132073",
        ["lamp-wall-up2"] = "rbxassetid://132141464337445",
        ["lamp2"] = "rbxassetid://110730830653382",
        ["land-plot"] = "rbxassetid://96449039620294",
        ["landmark2"] = "rbxassetid://76885079756393",
        ["languages2"] = "rbxassetid://90816903776498",
        ["laptop-minimal-check"] = "rbxassetid://114352019833865",
        ["laptop-minimal"] = "rbxassetid://136705765566068",
        ["laptop2"] = "rbxassetid://111387063244975",
        ["lasso-select2"] = "rbxassetid://105609719912753",
        ["lasso2"] = "rbxassetid://121072936884007",
        ["laugh2"] = "rbxassetid://104491311361166",
        ["layers-2"] = "rbxassetid://70536710516357",
        ["layers2"] = "rbxassetid://81973586053257",
        ["layout-dashboard2"] = "rbxassetid://139929981863901",
        ["layout-grid2"] = "rbxassetid://81344910161871",
        ["layout-list2"] = "rbxassetid://87462136296578",
        ["layout-panel-left"] = "rbxassetid://125092469751491",
        ["layout-panel-top"] = "rbxassetid://91943941515944",
        ["layout-template2"] = "rbxassetid://115564446417985",
        ["leaf2"] = "rbxassetid://119951075637174",
        ["leafy-green"] = "rbxassetid://105146290493154",
        ["lectern"] = "rbxassetid://106166425183862",
        ["library-big"] = "rbxassetid://106794530191412",
        ["library2"] = "rbxassetid://114334671982047",
        ["life-buoy2"] = "rbxassetid://81168450671956",
        ["ligature"] = "rbxassetid://111397873269411",
        ["lightbulb-off2"] = "rbxassetid://83795722296178",
        ["lightbulb2"] = "rbxassetid://103871245626488",
        ["line-squiggle"] = "rbxassetid://109555164424447",
        ["link-2-off2"] = "rbxassetid://76885956296867",
        ["link-22"] = "rbxassetid://86072351557466",
        ["link2"] = "rbxassetid://131607023382430",
        ["linkedin"] = "rbxassetid://132842789255788",
        ["list-check"] = "rbxassetid://72374358471156",
        ["list-checks2"] = "rbxassetid://99809353635593",
        ["list-chevrons-down-up"] = "rbxassetid://137409641500711",
        ["list-chevrons-up-down"] = "rbxassetid://81825351389084",
        ["list-collapse"] = "rbxassetid://124505247702401",
        ["list-end2"] = "rbxassetid://77650610048119",
        ["list-filter-plus"] = "rbxassetid://96385120752336",
        ["list-filter"] = "rbxassetid://103321376129527",
        ["list-indent-decrease"] = "rbxassetid://137879979228193",
        ["list-indent-increase"] = "rbxassetid://79051053161201",
        ["list-minus2"] = "rbxassetid://138507965142671",
        ["list-music2"] = "rbxassetid://126380635781840",
        ["list-ordered2"] = "rbxassetid://83212528113913",
        ["list-plus2"] = "rbxassetid://112384738137814",
        ["list-restart"] = "rbxassetid://91703153577421",
        ["list-start2"] = "rbxassetid://84828348299727",
        ["list-todo"] = "rbxassetid://132980603752108",
        ["list-tree"] = "rbxassetid://97685396239010",
        ["list-video2"] = "rbxassetid://93648525452489",
        ["list-x2"] = "rbxassetid://113025303988861",
        ["list2"] = "rbxassetid://113179976918783",
        ["loader-circle"] = "rbxassetid://116535712789945",
        ["loader-pinwheel"] = "rbxassetid://108513357940900",
        ["loader2"] = "rbxassetid://78408734580845",
        ["locate-fixed2"] = "rbxassetid://137367361548433",
        ["locate-off2"] = "rbxassetid://73729216338137",
        ["locate2"] = "rbxassetid://84467676590391",
        ["lock-keyhole-open"] = "rbxassetid://110863509313073",
        ["lock-keyhole"] = "rbxassetid://78672912777756",
        ["lock-open"] = "rbxassetid://93597915325122",
        ["lock2"] = "rbxassetid://134724289526879",
        ["log-in2"] = "rbxassetid://103768533135201",
        ["log-out2"] = "rbxassetid://84895399304975",
        ["logs"] = "rbxassetid://89772091251787",
        ["lollipop"] = "rbxassetid://84681611583044",
        ["luggage2"] = "rbxassetid://76619236486400",
        ["magnet2"] = "rbxassetid://135162361226972",
        ["mail-check2"] = "rbxassetid://86921536259917",
        ["mail-minus2"] = "rbxassetid://81989813236553",
        ["mail-open2"] = "rbxassetid://122785416858638",
        ["mail-plus2"] = "rbxassetid://104886401588341",
        ["mail-question-mark"] = "rbxassetid://126540170949819",
        ["mail-search2"] = "rbxassetid://135616173775287",
        ["mail-warning2"] = "rbxassetid://81495303676089",
        ["mail-x2"] = "rbxassetid://74607841705644",
        ["mail2"] = "rbxassetid://103945161245599",
        ["mailbox"] = "rbxassetid://82765503320335",
        ["mails2"] = "rbxassetid://90673453450080",
        ["map-minus"] = "rbxassetid://129525760577747",
        ["map-pin-check-inside"] = "rbxassetid://107130529843809",
        ["map-pin-check"] = "rbxassetid://118110914690154",
        ["map-pin-house"] = "rbxassetid://80546885029816",
        ["map-pin-minus-inside"] = "rbxassetid://79005529692964",
        ["map-pin-minus"] = "rbxassetid://74518762643623",
        ["map-pin-off2"] = "rbxassetid://82474689391020",
        ["map-pin-pen"] = "rbxassetid://113515395277504",
        ["map-pin-plus-inside"] = "rbxassetid://134639656514430",
        ["map-pin-plus"] = "rbxassetid://91875228967029",
        ["map-pin-x-inside"] = "rbxassetid://126235934252379",
        ["map-pin-x"] = "rbxassetid://101085273547316",
        ["map-pin2"] = "rbxassetid://84279202219901",
        ["map-pinned"] = "rbxassetid://103963788475034",
        ["map-plus"] = "rbxassetid://129388826743495",
        ["map2"] = "rbxassetid://95107167260947",
        ["mars-stroke"] = "rbxassetid://131973193186828",
        ["mars"] = "rbxassetid://111287112372511",
        ["martini"] = "rbxassetid://82977695401058",
        ["maximize-22"] = "rbxassetid://73085922906397",
        ["maximize2"] = "rbxassetid://76045941763188",
        ["medal2"] = "rbxassetid://79016002264450",
        ["megaphone-off2"] = "rbxassetid://124280774193935",
        ["megaphone2"] = "rbxassetid://118759541854879",
        ["meh2"] = "rbxassetid://132197867028557",
        ["memory-stick"] = "rbxassetid://93212591343119",
        ["menu2"] = "rbxassetid://77021539815611",
        ["merge"] = "rbxassetid://126201866476775",
        ["message-circle-code"] = "rbxassetid://112865244991651",
        ["message-circle-dashed"] = "rbxassetid://81525157881897",
        ["message-circle-heart"] = "rbxassetid://101990756073677",
        ["message-circle-more"] = "rbxassetid://92856823884663",
        ["message-circle-off"] = "rbxassetid://134955643890328",
        ["message-circle-plus"] = "rbxassetid://106562979649273",
        ["message-circle-question-mark"] = "rbxassetid://107700302759934",
        ["message-circle-reply"] = "rbxassetid://137071749508334",
        ["message-circle-warning"] = "rbxassetid://119020096067894",
        ["message-circle-x"] = "rbxassetid://126843387725536",
        ["message-circle2"] = "rbxassetid://127255077587058",
        ["message-square-code"] = "rbxassetid://110968863152123",
        ["message-square-dashed"] = "rbxassetid://107653455516238",
        ["message-square-diff"] = "rbxassetid://75472190472625",
        ["message-square-dot"] = "rbxassetid://127806382463916",
        ["message-square-heart"] = "rbxassetid://75612811742074",
        ["message-square-lock"] = "rbxassetid://81268215619563",
        ["message-square-more"] = "rbxassetid://120139782405970",
        ["message-square-off"] = "rbxassetid://99961019005789",
        ["message-square-plus"] = "rbxassetid://76934450256199",
        ["message-square-quote"] = "rbxassetid://116670768629340",
        ["message-square-reply"] = "rbxassetid://130985622754637",
        ["message-square-share"] = "rbxassetid://131017005324026",
        ["message-square-text"] = "rbxassetid://94899503194205",
        ["message-square-warning"] = "rbxassetid://138432903962261",
        ["message-square-x"] = "rbxassetid://137285463279462",
        ["message-square2"] = "rbxassetid://83881670383280",
        ["messages-square"] = "rbxassetid://97532166733358",
        ["mic-off2"] = "rbxassetid://82123034444822",
        ["mic-vocal"] = "rbxassetid://99082286164362",
        ["mic2"] = "rbxassetid://89640799126523",
        ["microchip"] = "rbxassetid://73937907669903",
        ["microscope2"] = "rbxassetid://116875530102782",
        ["microwave2"] = "rbxassetid://108411735353008",
        ["milestone2"] = "rbxassetid://101618292325920",
        ["milk-off"] = "rbxassetid://72388480962742",
        ["milk"] = "rbxassetid://96221903896918",
        ["minimize-22"] = "rbxassetid://116269596042539",
        ["minimize2"] = "rbxassetid://121304296213645",
        ["minus2"] = "rbxassetid://118026365011536",
        ["monitor-check"] = "rbxassetid://86651948439229",
        ["monitor-cloud"] = "rbxassetid://85931096038318",
        ["monitor-cog"] = "rbxassetid://94345128715799",
        ["monitor-dot"] = "rbxassetid://130394010063680",
        ["monitor-down"] = "rbxassetid://97466933743423",
        ["monitor-off2"] = "rbxassetid://74395526657953",
        ["monitor-pause"] = "rbxassetid://76002184067562",
        ["monitor-play"] = "rbxassetid://133018824306217",
        ["monitor-smartphone"] = "rbxassetid://84335680433378",
        ["monitor-speaker2"] = "rbxassetid://81744810060380",
        ["monitor-stop"] = "rbxassetid://98708958984757",
        ["monitor-up"] = "rbxassetid://96035360858377",
        ["monitor-x"] = "rbxassetid://126265210441423",
        ["monitor2"] = "rbxassetid://72664649203050",
        ["moon-star"] = "rbxassetid://82782200506348",
        ["moon2"] = "rbxassetid://83380517901735",
        ["motorbike"] = "rbxassetid://94580787368233",
        ["mountain-snow2"] = "rbxassetid://105315495740588",
        ["mountain2"] = "rbxassetid://73269957566415",
        ["mouse-off"] = "rbxassetid://75267871697595",
        ["mouse-pointer-2-off"] = "rbxassetid://104701076865632",
        ["mouse-pointer-22"] = "rbxassetid://117093892862228",
        ["mouse-pointer-ban"] = "rbxassetid://106849413057133",
        ["mouse-pointer-click2"] = "rbxassetid://107150227368485",
        ["mouse-pointer2"] = "rbxassetid://72322454962935",
        ["mouse2"] = "rbxassetid://73096068864710",
        ["move-3d2"] = "rbxassetid://103365982054003",
        ["move-diagonal-22"] = "rbxassetid://117298577948096",
        ["move-diagonal2"] = "rbxassetid://101433481954184",
        ["move-down-left"] = "rbxassetid://102819433534567",
        ["move-down-right"] = "rbxassetid://101479760041877",
        ["move-down"] = "rbxassetid://70510115135583",
        ["move-horizontal2"] = "rbxassetid://88513523439149",
        ["move-left"] = "rbxassetid://137614740247980",
        ["move-right"] = "rbxassetid://132455779472989",
        ["move-up-left"] = "rbxassetid://139079815540148",
        ["move-up-right"] = "rbxassetid://105885140592646",
        ["move-up"] = "rbxassetid://84505444262658",
        ["move-vertical2"] = "rbxassetid://86234730730899",
        ["move2"] = "rbxassetid://116138709011735",
        ["music-22"] = "rbxassetid://134397426600888",
        ["music-32"] = "rbxassetid://94466120066498",
        ["music-42"] = "rbxassetid://132459323665838",
        ["music2"] = "rbxassetid://113343203848535",
        ["navigation-2-off2"] = "rbxassetid://116569611780763",
        ["navigation-22"] = "rbxassetid://81889066747907",
        ["navigation-off2"] = "rbxassetid://87003270290777",
        ["navigation2"] = "rbxassetid://79308213542922",
        ["network2"] = "rbxassetid://127410729922644",
        ["newspaper2"] = "rbxassetid://123479530460544",
        ["nfc"] = "rbxassetid://76822396542242",
        ["non-binary"] = "rbxassetid://78442360386235",
        ["notebook-pen"] = "rbxassetid://140380614761023",
        ["notebook-tabs"] = "rbxassetid://127371085570083",
        ["notebook-text"] = "rbxassetid://93061585217270",
        ["notebook"] = "rbxassetid://136132108664987",
        ["notepad-text-dashed"] = "rbxassetid://135793446376219",
        ["notepad-text"] = "rbxassetid://93404682958966",
        ["nut-off"] = "rbxassetid://78795397311573",
        ["nut"] = "rbxassetid://127146410705656",
        ["octagon-alert"] = "rbxassetid://140438367956051",
        ["octagon-minus"] = "rbxassetid://74720436795421",
        ["octagon-pause"] = "rbxassetid://103161463909039",
        ["octagon-x"] = "rbxassetid://90498161006311",
        ["octagon2"] = "rbxassetid://120803515514852",
        ["omega"] = "rbxassetid://70414080018786",
        ["option2"] = "rbxassetid://100776883894054",
        ["orbit"] = "rbxassetid://108926136860562",
        ["origami"] = "rbxassetid://136020626667101",
        ["package-22"] = "rbxassetid://70394974762575",
        ["package-check2"] = "rbxassetid://102374216055130",
        ["package-minus2"] = "rbxassetid://114492858789692",
        ["package-open2"] = "rbxassetid://132890233237818",
        ["package-plus2"] = "rbxassetid://129261988138366",
        ["package-search2"] = "rbxassetid://95465120894145",
        ["package-x2"] = "rbxassetid://70818501607442",
        ["package2"] = "rbxassetid://97261141732706",
        ["paint-bucket2"] = "rbxassetid://124275586663284",
        ["paint-roller"] = "rbxassetid://115248074358348",
        ["paintbrush-vertical"] = "rbxassetid://105151296591292",
        ["paintbrush2"] = "rbxassetid://125572663700289",
        ["palette2"] = "rbxassetid://86350350950064",
        ["panda"] = "rbxassetid://132509022802512",
        ["panel-bottom-close"] = "rbxassetid://74287004071159",
        ["panel-bottom-dashed"] = "rbxassetid://131084651621603",
        ["panel-bottom-open"] = "rbxassetid://107768659586540",
        ["panel-bottom"] = "rbxassetid://132127145048511",
        ["panel-left-close"] = "rbxassetid://126579818823552",
        ["panel-left-dashed"] = "rbxassetid://75536606374585",
        ["panel-left-open"] = "rbxassetid://111075816195767",
        ["panel-left-right-dashed"] = "rbxassetid://110100707973959",
        ["panel-left"] = "rbxassetid://97419752870313",
        ["panel-right-close"] = "rbxassetid://139528655524132",
        ["panel-right-dashed"] = "rbxassetid://94959793877311",
        ["panel-right-open"] = "rbxassetid://118114419142794",
        ["panel-right"] = "rbxassetid://116365035443156",
        ["panel-top-bottom-dashed"] = "rbxassetid://134737235653344",
        ["panel-top-close"] = "rbxassetid://83578325777808",
        ["panel-top-dashed"] = "rbxassetid://70522913169237",
        ["panel-top-open"] = "rbxassetid://137959875507454",
        ["panel-top"] = "rbxassetid://75838479462875",
        ["panels-left-bottom"] = "rbxassetid://72996856149149",
        ["panels-right-bottom"] = "rbxassetid://90659068960726",
        ["panels-top-left"] = "rbxassetid://79858853850600",
        ["paperclip2"] = "rbxassetid://92088291163453",
        ["parentheses"] = "rbxassetid://78950955173096",
        ["parking-meter"] = "rbxassetid://84652733960568",
        ["party-popper2"] = "rbxassetid://111626795712193",
        ["pause2"] = "rbxassetid://74873705394436",
        ["paw-print"] = "rbxassetid://112218825427601",
        ["pc-case"] = "rbxassetid://122978648019101",
        ["pen-line"] = "rbxassetid://109108135755303",
        ["pen-off"] = "rbxassetid://84807123119438",
        ["pen-tool2"] = "rbxassetid://106145404953445",
        ["pen"] = "rbxassetid://72037878096321",
        ["pencil-line"] = "rbxassetid://88392917053533",
        ["pencil-off"] = "rbxassetid://103330927652832",
        ["pencil-ruler"] = "rbxassetid://110120288284597",
        ["pencil2"] = "rbxassetid://137986121120732",
        ["pentagon"] = "rbxassetid://79184802179890",
        ["percent2"] = "rbxassetid://130155041032013",
        ["person-standing2"] = "rbxassetid://125020872044147",
        ["philippine-peso"] = "rbxassetid://91173798254675",
        ["phone-call2"] = "rbxassetid://70555587592860",
        ["phone-forwarded2"] = "rbxassetid://113269614319737",
        ["phone-incoming2"] = "rbxassetid://82863576359288",
        ["phone-missed2"] = "rbxassetid://130156165198376",
        ["phone-off2"] = "rbxassetid://133318623553383",
        ["phone-outgoing2"] = "rbxassetid://104576478735825",
        ["phone2"] = "rbxassetid://128804946640049",
        ["pi"] = "rbxassetid://74936036243146",
        ["piano"] = "rbxassetid://85008880789520",
        ["pickaxe"] = "rbxassetid://105888023317688",
        ["picture-in-picture-2"] = "rbxassetid://112803319544468",
        ["picture-in-picture"] = "rbxassetid://80579597835123",
        ["piggy-bank2"] = "rbxassetid://79498575790721",
        ["pilcrow-left"] = "rbxassetid://103803000849583",
        ["pilcrow-right"] = "rbxassetid://104881733911870",
        ["pilcrow"] = "rbxassetid://139512780392871",
        ["pill-bottle"] = "rbxassetid://118394692404597",
        ["pill"] = "rbxassetid://73280534813448",
        ["pin-off2"] = "rbxassetid://127696372451750",
        ["pin2"] = "rbxassetid://120978111007514",
        ["pipette2"] = "rbxassetid://133167932934404",
        ["pizza2"] = "rbxassetid://126964453193501",
        ["plane-landing"] = "rbxassetid://122555692211889",
        ["plane-takeoff"] = "rbxassetid://117179478829575",
        ["plane2"] = "rbxassetid://126985561580989",
        ["play2"] = "rbxassetid://135609604299893",
        ["plug-2"] = "rbxassetid://97912386476366",
        ["plug-zap"] = "rbxassetid://74506269884055",
        ["plug"] = "rbxassetid://99782373064495",
        ["plus2"] = "rbxassetid://111774323017047",
        ["pocket-knife"] = "rbxassetid://134075428063965",
        ["pocket"] = "rbxassetid://136686762542964",
        ["podcast2"] = "rbxassetid://109577075549215",
        ["pointer-off"] = "rbxassetid://95488389312794",
        ["pointer2"] = "rbxassetid://92615117311099",
        ["popcorn"] = "rbxassetid://139446511232750",
        ["popsicle"] = "rbxassetid://112696318077073",
        ["pound-sterling2"] = "rbxassetid://127482649469130",
        ["power-off2"] = "rbxassetid://118768311012214",
        ["power2"] = "rbxassetid://96479131758775",
        ["presentation"] = "rbxassetid://106134583757890",
        ["printer-check"] = "rbxassetid://130273549443689",
        ["printer2"] = "rbxassetid://76080649734247",
        ["projector"] = "rbxassetid://103281856385283",
        ["proportions"] = "rbxassetid://130046855997237",
        ["puzzle2"] = "rbxassetid://136837798892463",
        ["pyramid"] = "rbxassetid://107811442374127",
        ["qr-code"] = "rbxassetid://105329945723350",
        ["quote2"] = "rbxassetid://103271711590001",
        ["rabbit"] = "rbxassetid://98580518804206",
        ["radar"] = "rbxassetid://138528222906635",
        ["radiation"] = "rbxassetid://104499586848433",
        ["radical"] = "rbxassetid://132758286926047",
        ["radio-receiver2"] = "rbxassetid://129598303378835",
        ["radio-tower"] = "rbxassetid://93958663130054",
        ["radio2"] = "rbxassetid://85611589536956",
        ["radius"] = "rbxassetid://89814505307129",
        ["rail-symbol"] = "rbxassetid://134295386306962",
        ["rainbow"] = "rbxassetid://132488862841895",
        ["rat"] = "rbxassetid://127400975953159",
        ["ratio"] = "rbxassetid://126369423897295",
        ["receipt-cent"] = "rbxassetid://91557573925201",
        ["receipt-euro"] = "rbxassetid://94015722210295",
        ["receipt-indian-rupee"] = "rbxassetid://89718170439990",
        ["receipt-japanese-yen"] = "rbxassetid://132472560758851",
        ["receipt-pound-sterling"] = "rbxassetid://73934967569625",
        ["receipt-russian-ruble"] = "rbxassetid://105164576936853",
        ["receipt-swiss-franc"] = "rbxassetid://72503668620116",
        ["receipt-text"] = "rbxassetid://138483536013737",
        ["receipt-turkish-lira"] = "rbxassetid://91950765836342",
        ["receipt"] = "rbxassetid://77877895901792",
        ["rectangle-circle"] = "rbxassetid://100642423153903",
        ["rectangle-ellipsis"] = "rbxassetid://112919953980965",
        ["rectangle-goggles"] = "rbxassetid://98605436666727",
        ["rectangle-horizontal2"] = "rbxassetid://90224199814966",
        ["rectangle-vertical2"] = "rbxassetid://117277050590967",
        ["recycle2"] = "rbxassetid://140417023381961",
        ["redo-22"] = "rbxassetid://70451039017914",
        ["redo-dot"] = "rbxassetid://94252981719732",
        ["redo2"] = "rbxassetid://116150342119054",
        ["refresh-ccw-dot"] = "rbxassetid://106702246753270",
        ["refresh-ccw2"] = "rbxassetid://117913330389477",
        ["refresh-cw-off"] = "rbxassetid://140179498843054",
        ["refresh-cw2"] = "rbxassetid://138133190015277",
        ["refrigerator2"] = "rbxassetid://102614042652753",
        ["regex2"] = "rbxassetid://100727200791841",
        ["remove-formatting"] = "rbxassetid://112833162022628",
        ["repeat-12"] = "rbxassetid://130144534857095",
        ["repeat-2"] = "rbxassetid://85927537182704",
        ["repeat2"] = "rbxassetid://121886242955173",
        ["replace-all"] = "rbxassetid://127862728198635",
        ["replace"] = "rbxassetid://128404082279430",
        ["reply-all2"] = "rbxassetid://71723137343562",
        ["reply2"] = "rbxassetid://109788633497028",
        ["rewind2"] = "rbxassetid://95205297521988",
        ["ribbon"] = "rbxassetid://94265331526851",
        ["rocket2"] = "rbxassetid://87412317685854",
        ["rocking-chair2"] = "rbxassetid://110420269495360",
        ["roller-coaster"] = "rbxassetid://112426178972099",
        ["rose"] = "rbxassetid://126336840238769",
        ["rotate-3d2"] = "rbxassetid://76300551576392",
        ["rotate-ccw-key"] = "rbxassetid://74976035240976",
        ["rotate-ccw-square"] = "rbxassetid://90515853170424",
        ["rotate-ccw2"] = "rbxassetid://110116685948665",
        ["rotate-cw-square"] = "rbxassetid://77095448159303",
        ["rotate-cw2"] = "rbxassetid://84183336178654",
        ["route-off"] = "rbxassetid://106350402024079",
        ["route"] = "rbxassetid://89968303228953",
        ["router"] = "rbxassetid://102130331994471",
        ["rows-2"] = "rbxassetid://112556185960101",
        ["rows-3"] = "rbxassetid://117215586961375",
        ["rows-4"] = "rbxassetid://125646021959055",
        ["rss2"] = "rbxassetid://131789058984793",
        ["ruler-dimension-line"] = "rbxassetid://70673861371412",
        ["ruler2"] = "rbxassetid://81432445547423",
        ["russian-ruble2"] = "rbxassetid://126357936542156",
        ["sailboat2"] = "rbxassetid://87110567187540",
        ["salad"] = "rbxassetid://128864507821603",
        ["sandwich"] = "rbxassetid://104573187458917",
        ["satellite-dish"] = "rbxassetid://136742443888305",
        ["satellite"] = "rbxassetid://134967053164645",
        ["saudi-riyal"] = "rbxassetid://102282769104635",
        ["save-all"] = "rbxassetid://116946975799440",
        ["save-off"] = "rbxassetid://87085435778560",
        ["save2"] = "rbxassetid://126116963775616",
        ["scale-3d2"] = "rbxassetid://72414199620352",
        ["scale2"] = "rbxassetid://108203682317477",
        ["scaling2"] = "rbxassetid://122360365318466",
        ["scan-barcode"] = "rbxassetid://96889457154761",
        ["scan-eye"] = "rbxassetid://99244790601968",
        ["scan-face2"] = "rbxassetid://109959345069668",
        ["scan-heart"] = "rbxassetid://106280819776142",
        ["scan-line2"] = "rbxassetid://126544908146540",
        ["scan-qr-code"] = "rbxassetid://105409149549927",
        ["scan-search"] = "rbxassetid://80009010551347",
        ["scan-text"] = "rbxassetid://73702396787766",
        ["scan2"] = "rbxassetid://123104789658180",
        ["school"] = "rbxassetid://76351530290068",
        ["scissors-line-dashed"] = "rbxassetid://122237447974173",
        ["scissors2"] = "rbxassetid://118665510911274",
        ["screen-share-off2"] = "rbxassetid://107677572669805",
        ["screen-share2"] = "rbxassetid://85137895705653",
        ["scroll-text"] = "rbxassetid://97321022666868",
        ["scroll2"] = "rbxassetid://74072101474951",
        ["search-check"] = "rbxassetid://75442076191356",
        ["search-code"] = "rbxassetid://117114794592802",
        ["search-slash"] = "rbxassetid://96483932261041",
        ["search-x"] = "rbxassetid://137319957522951",
        ["search2"] = "rbxassetid://121018724060431",
        ["section"] = "rbxassetid://91732188298948",
        ["send-horizontal"] = "rbxassetid://111734392411664",
        ["send-to-back"] = "rbxassetid://75340312862253",
        ["send2"] = "rbxassetid://127751956873796",
        ["separator-horizontal2"] = "rbxassetid://84864453699927",
        ["separator-vertical2"] = "rbxassetid://84031801478581",
        ["server-cog2"] = "rbxassetid://138470287250966",
        ["server-crash2"] = "rbxassetid://132810618000212",
        ["server-off2"] = "rbxassetid://114048751507723",
        ["server2"] = "rbxassetid://92188766517878",
        ["settings-22"] = "rbxassetid://135684703553372",
        ["settings2"] = "rbxassetid://80758916183665",
        ["shapes"] = "rbxassetid://129989433311409",
        ["share-22"] = "rbxassetid://71210767962065",
        ["share2"] = "rbxassetid://87340985053299",
        ["sheet2"] = "rbxassetid://134902122480171",
        ["shell"] = "rbxassetid://140212943563599",
        ["shield-alert2"] = "rbxassetid://114995877719925",
        ["shield-ban"] = "rbxassetid://108765041044649",
        ["shield-check2"] = "rbxassetid://87354736164608",
        ["shield-ellipsis"] = "rbxassetid://114794739892123",
        ["shield-half"] = "rbxassetid://117842634172647",
        ["shield-minus"] = "rbxassetid://89965059528921",
        ["shield-off2"] = "rbxassetid://133426959132690",
        ["shield-plus"] = "rbxassetid://100664857995498",
        ["shield-question-mark"] = "rbxassetid://135722075265150",
        ["shield-user"] = "rbxassetid://124832775645347",
        ["shield-x"] = "rbxassetid://73370117343811",
        ["shield2"] = "rbxassetid://110987169760162",
        ["ship-wheel"] = "rbxassetid://130797795829448",
        ["ship"] = "rbxassetid://83995100553930",
        ["shirt2"] = "rbxassetid://106579555405966",
        ["shopping-bag2"] = "rbxassetid://71885477293226",
        ["shopping-basket"] = "rbxassetid://138646411956433",
        ["shopping-cart2"] = "rbxassetid://128420521375441",
        ["shovel2"] = "rbxassetid://102465000512056",
        ["shower-head2"] = "rbxassetid://75884944024117",
        ["shredder"] = "rbxassetid://122125164414463",
        ["shrimp"] = "rbxassetid://102625900815307",
        ["shrink2"] = "rbxassetid://90953687918880",
        ["shrub2"] = "rbxassetid://127326280714343",
        ["shuffle2"] = "rbxassetid://132382786975101",
        ["sigma2"] = "rbxassetid://126884244870899",
        ["signal-high2"] = "rbxassetid://130436670012270",
        ["signal-low2"] = "rbxassetid://73674683500458",
        ["signal-medium2"] = "rbxassetid://125003021367019",
        ["signal-zero2"] = "rbxassetid://130045332414754",
        ["signal2"] = "rbxassetid://78424889355261",
        ["signature"] = "rbxassetid://114402748013000",
        ["signpost-big"] = "rbxassetid://115780185675001",
        ["signpost"] = "rbxassetid://106584743791433",
        ["siren2"] = "rbxassetid://134210267818039",
        ["skip-back2"] = "rbxassetid://70466132711334",
        ["skip-forward2"] = "rbxassetid://124844823753990",
        ["skull2"] = "rbxassetid://137726256442333",
        ["slack2"] = "rbxassetid://96089719516736",
        ["slash2"] = "rbxassetid://117792185664263",
        ["slice2"] = "rbxassetid://95810504278179",
        ["sliders-horizontal2"] = "rbxassetid://85538382643347",
        ["sliders-vertical"] = "rbxassetid://101190569086853",
        ["smartphone-charging2"] = "rbxassetid://102837532613995",
        ["smartphone-nfc"] = "rbxassetid://82326425754446",
        ["smartphone2"] = "rbxassetid://96623008834511",
        ["smile-plus2"] = "rbxassetid://131981881472144",
        ["smile2"] = "rbxassetid://105880397565283",
        ["snail"] = "rbxassetid://70904536548363",
        ["snowflake2"] = "rbxassetid://101235206534566",
        ["soap-dispenser-droplet"] = "rbxassetid://77258480479465",
        ["sofa2"] = "rbxassetid://114427687218324",
        ["solar-panel"] = "rbxassetid://132448188047921",
        ["soup"] = "rbxassetid://115092551871618",
        ["space"] = "rbxassetid://87072088914178",
        ["spade"] = "rbxassetid://131444449466462",
        ["sparkle"] = "rbxassetid://111044800239623",
        ["sparkles"] = "rbxassetid://138635884129147",
        ["speaker2"] = "rbxassetid://96227183003618",
        ["speech"] = "rbxassetid://87013139446349",
        ["spell-check-2"] = "rbxassetid://81556731785534",
        ["spell-check"] = "rbxassetid://91913483031334",
        ["spline-pointer"] = "rbxassetid://84842840956804",
        ["spline"] = "rbxassetid://129406685807412",
        ["split"] = "rbxassetid://105112438805988",
        ["spool"] = "rbxassetid://124541981347743",
        ["spotlight"] = "rbxassetid://77571742539344",
        ["spray-can"] = "rbxassetid://128372039366326",
        ["sprout2"] = "rbxassetid://100091687832508",
        ["square-activity"] = "rbxassetid://89496630185293",
        ["square-arrow-down-left"] = "rbxassetid://108194680296901",
        ["square-arrow-down-right"] = "rbxassetid://99403846801050",
        ["square-arrow-down"] = "rbxassetid://135962519626588",
        ["square-arrow-left"] = "rbxassetid://111671474549238",
        ["square-arrow-out-down-left"] = "rbxassetid://125714881756353",
        ["square-arrow-out-down-right"] = "rbxassetid://89971003001390",
        ["square-arrow-out-up-left"] = "rbxassetid://103759986579087",
        ["square-arrow-out-up-right"] = "rbxassetid://91221896066807",
        ["square-arrow-right"] = "rbxassetid://113920471701361",
        ["square-arrow-up-left"] = "rbxassetid://112424670290693",
        ["square-arrow-up-right"] = "rbxassetid://76602291406940",
        ["square-arrow-up"] = "rbxassetid://106998604646718",
        ["square-asterisk"] = "rbxassetid://89186832353625",
        ["square-bottom-dashed-scissors"] = "rbxassetid://79076980104803",
        ["square-chart-gantt"] = "rbxassetid://104034017316411",
        ["square-check-big"] = "rbxassetid://115320390907184",
        ["square-check"] = "rbxassetid://134682053539509",
        ["square-chevron-down"] = "rbxassetid://91032307924592",
        ["square-chevron-left"] = "rbxassetid://73143404829510",
        ["square-chevron-right"] = "rbxassetid://90612077729930",
        ["square-chevron-up"] = "rbxassetid://85565910197337",
        ["square-code"] = "rbxassetid://81604576616881",
        ["square-dashed-bottom-code"] = "rbxassetid://100354801563230",
        ["square-dashed-bottom"] = "rbxassetid://101102319625624",
        ["square-dashed-kanban"] = "rbxassetid://90388067649847",
        ["square-dashed-mouse-pointer"] = "rbxassetid://121016142178467",
        ["square-dashed-top-solid"] = "rbxassetid://117157577548540",
        ["square-dashed"] = "rbxassetid://136905537847606",
        ["square-divide"] = "rbxassetid://99894657101970",
        ["square-dot"] = "rbxassetid://116613421354866",
        ["square-equal"] = "rbxassetid://110283363706707",
        ["square-function"] = "rbxassetid://86075219551088",
        ["square-kanban"] = "rbxassetid://114537101260131",
        ["square-library"] = "rbxassetid://73810931222081",
        ["square-m"] = "rbxassetid://117662700410577",
        ["square-menu"] = "rbxassetid://104067089444415",
        ["square-minus"] = "rbxassetid://116764432015770",
        ["square-mouse-pointer"] = "rbxassetid://76141850603920",
        ["square-parking-off"] = "rbxassetid://100857293535141",
        ["square-parking"] = "rbxassetid://133116656122387",
        ["square-pause"] = "rbxassetid://86608552787615",
        ["square-pen"] = "rbxassetid://120239476110475",
        ["square-percent"] = "rbxassetid://87111930314567",
        ["square-pi"] = "rbxassetid://75383328781618",
        ["square-pilcrow"] = "rbxassetid://131854284699367",
        ["square-play"] = "rbxassetid://108186325238481",
        ["square-plus"] = "rbxassetid://114713264461873",
        ["square-power"] = "rbxassetid://129240437805187",
        ["square-radical"] = "rbxassetid://132645931868292",
        ["square-round-corner"] = "rbxassetid://104592745113567",
        ["square-scissors"] = "rbxassetid://110601255612411",
        ["square-sigma"] = "rbxassetid://113231244246816",
        ["square-slash"] = "rbxassetid://105477013908757",
        ["square-split-horizontal"] = "rbxassetid://76095370148660",
        ["square-split-vertical"] = "rbxassetid://88589192032058",
        ["square-square"] = "rbxassetid://136555087357875",
        ["square-stack"] = "rbxassetid://100463396619394",
        ["square-star"] = "rbxassetid://94506958703720",
        ["square-stop"] = "rbxassetid://80018708472943",
        ["square-terminal"] = "rbxassetid://83969264476798",
        ["square-user-round"] = "rbxassetid://86484997229302",
        ["square-user"] = "rbxassetid://70771214183445",
        ["square-x"] = "rbxassetid://125136183850190",
        ["square2"] = "rbxassetid://86304921356806",
        ["squares-exclude"] = "rbxassetid://102345385822324",
        ["squares-intersect"] = "rbxassetid://120869602570119",
        ["squares-subtract"] = "rbxassetid://131484650948795",
        ["squares-unite"] = "rbxassetid://96673080107843",
        ["squircle-dashed"] = "rbxassetid://129936702532522",
        ["squircle"] = "rbxassetid://82426632573807",
        ["squirrel"] = "rbxassetid://112864252085343",
        ["stamp"] = "rbxassetid://92370779813368",
        ["star-half2"] = "rbxassetid://117449275562979",
        ["star-off2"] = "rbxassetid://75742832732503",
        ["star2"] = "rbxassetid://136141469398409",
        ["step-back"] = "rbxassetid://108672750005121",
        ["step-forward"] = "rbxassetid://126131872136145",
        ["stethoscope2"] = "rbxassetid://122331031702148",
        ["sticker2"] = "rbxassetid://79938203791608",
        ["sticky-note2"] = "rbxassetid://111894074643919",
        ["store"] = "rbxassetid://90338129673705",
        ["stretch-horizontal2"] = "rbxassetid://87665042192343",
        ["stretch-vertical2"] = "rbxassetid://95265463417122",
        ["strikethrough2"] = "rbxassetid://103417324549613",
        ["subscript2"] = "rbxassetid://74553514785183",
        ["sun-dim2"] = "rbxassetid://129141645592715",
        ["sun-medium2"] = "rbxassetid://130278807964710",
        ["sun-moon2"] = "rbxassetid://75752898854559",
        ["sun-snow2"] = "rbxassetid://112791898014579",
        ["sun2"] = "rbxassetid://110150589884127",
        ["sunrise2"] = "rbxassetid://134705665494098",
        ["sunset2"] = "rbxassetid://75904872203588",
        ["superscript2"] = "rbxassetid://96887696590118",
        ["swatch-book"] = "rbxassetid://126786244872453",
        ["swiss-franc2"] = "rbxassetid://113497920041625",
        ["switch-camera2"] = "rbxassetid://76841154349737",
        ["sword2"] = "rbxassetid://124448418211665",
        ["swords2"] = "rbxassetid://81872698913435",
        ["syringe2"] = "rbxassetid://123891270479254",
        ["table-22"] = "rbxassetid://95751552281545",
        ["table-cells-merge"] = "rbxassetid://95363715175258",
        ["table-cells-split"] = "rbxassetid://114799086088649",
        ["table-columns-split"] = "rbxassetid://111011625447949",
        ["table-of-contents"] = "rbxassetid://135044763275414",
        ["table-properties"] = "rbxassetid://125062886015372",
        ["table-rows-split"] = "rbxassetid://96443733673997",
        ["table2"] = "rbxassetid://109109148250737",
        ["tablet-smartphone"] = "rbxassetid://133680859813404",
        ["tablet2"] = "rbxassetid://128403991264386",
        ["tablets"] = "rbxassetid://80835787970735",
        ["tag2"] = "rbxassetid://129104970103940",
        ["tags2"] = "rbxassetid://107179263080798",
        ["tally-1"] = "rbxassetid://115301298241643",
        ["tally-2"] = "rbxassetid://110363186864027",
        ["tally-3"] = "rbxassetid://97655344572540",
        ["tally-4"] = "rbxassetid://102633494371890",
        ["tally-5"] = "rbxassetid://88031817475886",
        ["tangent"] = "rbxassetid://123263132981724",
        ["target2"] = "rbxassetid://87563802520297",
        ["telescope"] = "rbxassetid://91755049143647",
        ["tent-tree"] = "rbxassetid://76698322463977",
        ["tent2"] = "rbxassetid://109779587826330",
        ["terminal2"] = "rbxassetid://106783148545356",
        ["test-tube-diagonal"] = "rbxassetid://75662704378840",
        ["test-tube"] = "rbxassetid://98801015650164",
        ["test-tubes"] = "rbxassetid://92555361447433",
        ["text-align-center"] = "rbxassetid://84051028246390",
        ["text-align-end"] = "rbxassetid://130041738343555",
        ["text-align-justify"] = "rbxassetid://80279880143030",
        ["text-align-start"] = "rbxassetid://134489585487649",
        ["text-cursor-input2"] = "rbxassetid://107551944047171",
        ["text-cursor2"] = "rbxassetid://115984654447300",
        ["text-initial"] = "rbxassetid://129458097472087",
        ["text-quote"] = "rbxassetid://139278366448736",
        ["text-search"] = "rbxassetid://92345384671606",
        ["text-select"] = "rbxassetid://117087320884956",
        ["text-wrap"] = "rbxassetid://114804318314018",
        ["theater"] = "rbxassetid://108558145549163",
        ["thermometer-snowflake2"] = "rbxassetid://121876188028425",
        ["thermometer-sun2"] = "rbxassetid://106693240074310",
        ["thermometer2"] = "rbxassetid://106546011492311",
        ["thumbs-down2"] = "rbxassetid://87794009914015",
        ["thumbs-up2"] = "rbxassetid://111137070767020",
        ["ticket-check"] = "rbxassetid://105428777212507",
        ["ticket-minus"] = "rbxassetid://78966299769328",
        ["ticket-percent"] = "rbxassetid://80834774406405",
        ["ticket-plus"] = "rbxassetid://110086734392189",
        ["ticket-slash"] = "rbxassetid://89045681172265",
        ["ticket-x"] = "rbxassetid://88674114109926",
        ["ticket2"] = "rbxassetid://126527071492145",
        ["tickets-plane"] = "rbxassetid://100367018248695",
        ["tickets"] = "rbxassetid://135268612687833",
        ["timer-off2"] = "rbxassetid://110916370767271",
        ["timer-reset2"] = "rbxassetid://110052125369932",
        ["timer2"] = "rbxassetid://85473888890506",
        ["toggle-left2"] = "rbxassetid://85887872573050",
        ["toggle-right2"] = "rbxassetid://90411952142550",
        ["toilet"] = "rbxassetid://80930782432931",
        ["tool-case"] = "rbxassetid://87533537832522",
        ["tornado2"] = "rbxassetid://88358291515768",
        ["torus"] = "rbxassetid://70855707283051",
        ["touchpad-off"] = "rbxassetid://78784008075456",
        ["touchpad"] = "rbxassetid://74882354908014",
        ["tower-control"] = "rbxassetid://95937619060532",
        ["toy-brick2"] = "rbxassetid://86293483924633",
        ["tractor"] = "rbxassetid://103376704722051",
        ["traffic-cone"] = "rbxassetid://74110220470369",
        ["train-front-tunnel"] = "rbxassetid://105194827005114",
        ["train-front"] = "rbxassetid://125237934215370",
        ["train-track"] = "rbxassetid://77451032453723",
        ["tram-front"] = "rbxassetid://93315182364998",
        ["transgender"] = "rbxassetid://135530817673639",
        ["trash-22"] = "rbxassetid://109843431391323",
        ["trash2"] = "rbxassetid://106723740584310",
        ["tree-deciduous2"] = "rbxassetid://123124389219004",
        ["tree-palm"] = "rbxassetid://103846705893963",
        ["tree-pine2"] = "rbxassetid://124662547202594",
        ["trees2"] = "rbxassetid://121203841375919",
        ["trello"] = "rbxassetid://130987241149527",
        ["trending-down2"] = "rbxassetid://139309232226438",
        ["trending-up-down"] = "rbxassetid://85083293981691",
        ["trending-up2"] = "rbxassetid://81819858538839",
        ["triangle-alert"] = "rbxassetid://125920361880643",
        ["triangle-dashed"] = "rbxassetid://124324079103935",
        ["triangle-right"] = "rbxassetid://116930791412791",
        ["triangle2"] = "rbxassetid://126330486745540",
        ["trophy2"] = "rbxassetid://131545003268773",
        ["truck-electric"] = "rbxassetid://111873446387359",
        ["truck2"] = "rbxassetid://86662707764771",
        ["turkish-lira"] = "rbxassetid://114589876174070",
        ["turntable"] = "rbxassetid://129870346487856",
        ["turtle"] = "rbxassetid://118295081560334",
        ["tv-minimal-play"] = "rbxassetid://99201833426972",
        ["tv-minimal"] = "rbxassetid://100382201729427",
        ["tv2"] = "rbxassetid://135687724791776",
        ["twitch"] = "rbxassetid://71383308134888",
        ["twitter"] = "rbxassetid://88791703276842",
        ["type-outline"] = "rbxassetid://80108627791690",
        ["type2"] = "rbxassetid://133543553793564",
        ["umbrella-off"] = "rbxassetid://72395143739955",
        ["umbrella2"] = "rbxassetid://127502210274589",
        ["underline2"] = "rbxassetid://123709229216544",
        ["undo-22"] = "rbxassetid://113885292059932",
        ["undo-dot"] = "rbxassetid://132055277744844",
        ["undo2"] = "rbxassetid://111258459077271",
        ["unfold-horizontal"] = "rbxassetid://117128358526398",
        ["unfold-vertical"] = "rbxassetid://116593025265499",
        ["ungroup"] = "rbxassetid://106674800451003",
        ["university"] = "rbxassetid://84652528263642",
        ["unlink-22"] = "rbxassetid://128131898892572",
        ["unlink2"] = "rbxassetid://139835795227752",
        ["unplug"] = "rbxassetid://90171381619874",
        ["upload2"] = "rbxassetid://138212042425501",
        ["usb2"] = "rbxassetid://117230058949613",
        ["user-check2"] = "rbxassetid://81775205032725",
        ["user-cog2"] = "rbxassetid://92795491530865",
        ["user-lock"] = "rbxassetid://78892639693821",
        ["user-minus2"] = "rbxassetid://126976941957511",
        ["user-pen"] = "rbxassetid://87445472574836",
        ["user-plus2"] = "rbxassetid://118514469915884",
        ["user-round-check"] = "rbxassetid://118794737621941",
        ["user-round-cog"] = "rbxassetid://78239503290053",
        ["user-round-minus"] = "rbxassetid://98944176636447",
        ["user-round-pen"] = "rbxassetid://108155244324878",
        ["user-round-plus"] = "rbxassetid://113301899567470",
        ["user-round-search"] = "rbxassetid://71565774381870",
        ["user-round-x"] = "rbxassetid://122367980560930",
        ["user-round"] = "rbxassetid://136485052187963",
        ["user-search"] = "rbxassetid://101335649828115",
        ["user-star"] = "rbxassetid://98777846316000",
        ["user-x2"] = "rbxassetid://139748155894754",
        ["user2"] = "rbxassetid://81589895647169",
        ["users-round"] = "rbxassetid://103005444008339",
        ["users2"] = "rbxassetid://115398113982385",
        ["utensils-crossed2"] = "rbxassetid://109520762270383",
        ["utensils2"] = "rbxassetid://139952569804235",
        ["utility-pole"] = "rbxassetid://101965541238242",
        ["variable"] = "rbxassetid://104743088438151",
        ["vault"] = "rbxassetid://108049164599845",
        ["vector-square"] = "rbxassetid://86713728565344",
        ["vegan"] = "rbxassetid://119489190688082",
        ["venetian-mask2"] = "rbxassetid://102636443033920",
        ["venus-and-mars"] = "rbxassetid://120227752103771",
        ["venus"] = "rbxassetid://82891342220859",
        ["vibrate-off2"] = "rbxassetid://113446447326246",
        ["vibrate2"] = "rbxassetid://108330910738733",
        ["video-off2"] = "rbxassetid://132239189859305",
        ["video2"] = "rbxassetid://107587444636945",
        ["videotape"] = "rbxassetid://114816894323398",
        ["view2"] = "rbxassetid://118717253976805",
        ["voicemail2"] = "rbxassetid://134313454010227",
        ["volleyball"] = "rbxassetid://83889351124153",
        ["volume-12"] = "rbxassetid://98514588731639",
        ["volume-22"] = "rbxassetid://89344380902620",
        ["volume-off"] = "rbxassetid://103047478058767",
        ["volume-x2"] = "rbxassetid://139252359189540",
        ["volume2"] = "rbxassetid://103236289817396",
        ["vote"] = "rbxassetid://89409762851246",
        ["wallet-cards"] = "rbxassetid://129728715308337",
        ["wallet-minimal"] = "rbxassetid://137800448816116",
        ["wallet2"] = "rbxassetid://132331555762628",
        ["wallpaper"] = "rbxassetid://74682121235494",
        ["wand-sparkles"] = "rbxassetid://82546429942392",
        ["wand2"] = "rbxassetid://114580617777835",
        ["warehouse"] = "rbxassetid://78388887451080",
        ["washing-machine"] = "rbxassetid://104194127573858",
        ["watch2"] = "rbxassetid://130544621618405",
        ["waves-ladder"] = "rbxassetid://101808619355514",
        ["waves2"] = "rbxassetid://96340135183647",
        ["waypoints"] = "rbxassetid://102450133666017",
        ["webcam2"] = "rbxassetid://104148487911129",
        ["webhook-off"] = "rbxassetid://96370548093471",
        ["webhook"] = "rbxassetid://112812457747322",
        ["weight"] = "rbxassetid://103860559844854",
        ["wheat-off"] = "rbxassetid://133294844612307",
        ["wheat"] = "rbxassetid://85261952080359",
        ["whole-word"] = "rbxassetid://90111083954485",
        ["wifi-cog"] = "rbxassetid://110500263326209",
        ["wifi-high"] = "rbxassetid://81954601342139",
        ["wifi-low"] = "rbxassetid://138217335635913",
        ["wifi-off2"] = "rbxassetid://74113634330106",
        ["wifi-pen"] = "rbxassetid://91290205064712",
        ["wifi-sync"] = "rbxassetid://84043971055177",
        ["wifi-zero"] = "rbxassetid://124286465246123",
        ["wifi2"] = "rbxassetid://104669375183960",
        ["wind-arrow-down"] = "rbxassetid://127753987414870",
        ["wind2"] = "rbxassetid://114551690399915",
        ["wine-off"] = "rbxassetid://108294164302317",
        ["wine"] = "rbxassetid://115743721332829",
        ["workflow"] = "rbxassetid://99186544029189",
        ["worm"] = "rbxassetid://115752311548091",
        ["wrench2"] = "rbxassetid://112148279212860",
        ["x2"] = "rbxassetid://110786993356448",
        ["youtube"] = "rbxassetid://123663668456341",
        ["zap-off"] = "rbxassetid://81385483183652",
        ["zap"] = "rbxassetid://130551565616516",
        ["zoom-in2"] = "rbxassetid://127956924984803",
        ["zoom-out2"] = "rbxassetid://108334162607319",
        ["balloon"] = "rbxassetid://97489111621526",
        ["beef-off"] = "rbxassetid://99869959725200",
        ["book-search"] = "rbxassetid://132585409504950",
        ["calendars"] = "rbxassetid://130944763042289",
        ["cannabis-off"] = "rbxassetid://101938500363812",
        ["cctv-off"] = "rbxassetid://75925370187295",
        ["cigarette"] = "rbxassetid://137149549886852",
        ["circle-pile"] = "rbxassetid://116353155251541",
        ["cloud-backup"] = "rbxassetid://111649579696132",
        ["cloud-sync"] = "rbxassetid://79393911188593",
        ["database-search"] = "rbxassetid://92017137080138",
        ["ellipse"] = "rbxassetid://71559658267482",
        ["fingerprint-pattern"] = "rbxassetid://80934710831288",
        ["fishing-hook"] = "rbxassetid://121038780855899",
        ["fishing-rod"] = "rbxassetid://71754848048049",
        ["form"] = "rbxassetid://72999643971000",
        ["git-merge-conflict"] = "rbxassetid://85677801675703",
        ["globe-off"] = "rbxassetid://77775243585824",
        ["globe-x"] = "rbxassetid://109268097029296",
        ["hd"] = "rbxassetid://71682790698278",
        ["image2"] = "rbxassetid://112751259236831",
        ["layers-plus"] = "rbxassetid://77587765623057",
        ["lens-concave"] = "rbxassetid://94819631937027",
        ["lens-convex"] = "rbxassetid://74736504195474",
        ["line-dot-right-horizontal"] = "rbxassetid://104718593155221",
        ["line-style"] = "rbxassetid://90176717785772",
        ["map-pin-search"] = "rbxassetid://89065012915078",
        ["message-circle-check"] = "rbxassetid://132772297689418",
        ["message-square-check"] = "rbxassetid://125789987055668",
        ["metronome"] = "rbxassetid://101991829345965",
        ["mirror-rectangular"] = "rbxassetid://109046769760336",
        ["mirror-round"] = "rbxassetid://121534049429097",
        ["mouse-left"] = "rbxassetid://99144293708743",
        ["mouse-right"] = "rbxassetid://88331710212594",
        ["printer-x"] = "rbxassetid://103002721801548",
        ["radio-off"] = "rbxassetid://80359258046586",
        ["road"] = "rbxassetid://120251329173530",
        ["scooter"] = "rbxassetid://100035452787934",
        ["search-alert"] = "rbxassetid://127597984617505",
        ["shelving-unit"] = "rbxassetid://80116568514793",
        ["shield-cog-corner"] = "rbxassetid://111694066132698",
        ["shield-cog"] = "rbxassetid://129235695057857",
        ["sport-shoe"] = "rbxassetid://120495992692630",
        ["square-arrow-right-enter"] = "rbxassetid://138867831495334",
        ["square-arrow-right-exit"] = "rbxassetid://133688575845430",
        ["square-centerline-dashed-horizontal"] = "rbxassetid://77780104374341",
        ["square-centerline-dashed-vertical"] = "rbxassetid://107878435803525",
        ["stone"] = "rbxassetid://135161057497830",
        ["toolbox"] = "rbxassetid://85341033903792",
        ["towel-rack"] = "rbxassetid://125223915620991",
        ["user-key"] = "rbxassetid://105403041782190",
        ["user-round-key"] = "rbxassetid://124547549008939",
        ["van"] = "rbxassetid://122066377022942",
        ["waves-arrow-down"] = "rbxassetid://129215220911792",
        ["waves-arrow-up"] = "rbxassetid://102314705716217",
        ["weight-tilde"] = "rbxassetid://112081212176951",
        ["x-line-top"] = "rbxassetid://140592656289509",
        ["zodiac-aquarius"] = "rbxassetid://74560047770362",
        ["zodiac-aries"] = "rbxassetid://73255859670234",
        ["zodiac-cancer"] = "rbxassetid://131985162532947",
        ["zodiac-capricorn"] = "rbxassetid://97859568140652",
        ["zodiac-gemini"] = "rbxassetid://80997588122992",
        ["zodiac-leo"] = "rbxassetid://75509406718106",
        ["zodiac-libra"] = "rbxassetid://113222735060218",
        ["zodiac-ophiuchus"] = "rbxassetid://129180108892480",
        ["zodiac-pisces"] = "rbxassetid://95845819440327",
        ["zodiac-sagittarius"] = "rbxassetid://82651026742181",
        ["zodiac-scorpio"] = "rbxassetid://113640924054631",
        ["zodiac-taurus"] = "rbxassetid://123053219704400",
        ["zodiac-virgo"] = "rbxassetid://99462994613661",
    },
}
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
    context.metadata = { version = "1.3.5-valhalla.11", apiVersion = 3 }
    context.INTRO_ICON = "https://diser.me/nextui/next.png"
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
    function NextUI:_Prune()
        local function keep(list, get)
            local w = 0
            for i = 1, #list do
                local e = list[i]
                local inst = get(e)
                if inst and inst:IsDescendantOf(game) then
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
            if not p[2] or p[2]:IsDescendantOf(game) then
                pw = pw + 1
                ps[pw] = p
            end
        end
        for i = #ps, pw + 1, -1 do
            ps[i] = nil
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
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(NextUI._conns, c)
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

local function part(parent, w, h, x, y, rot, color, from, delay)
    local frame = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.fromOffset(x, y),
        Rotation = rot or 0,
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = parent,
    }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
    if from then
        local goalSize = UDim2.fromOffset(w, h)
        if from == "pop" then
            frame.Size = UDim2.fromOffset(0, 0)
            TweenService:Create(
                frame,
                TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay or 0),
                { Size = goalSize }
            ):Play()
        else
            local r = math.rad(rot or 0)
            local sign = from == "top" and 1 or -1
            frame.Size = UDim2.fromOffset(w, 0)
            frame.Position = UDim2.fromOffset(x + math.sin(r) * h / 2 * sign, y - math.cos(r) * h / 2 * sign)
            TweenService:Create(
                frame,
                TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0),
                { Size = goalSize, Position = UDim2.fromOffset(x, y) }
            ):Play()
        end
    end
    return frame
end

local function buildGlyph(parent, kind, color, animate)
    local a = animate == true
    if kind == "Success" then
        part(parent, 3, 6, 12, 18, -45, color, a and "top", 0.2)
        part(parent, 3, 13, 19, 15.5, 45, color, a and "bottom", 0.36)
    elseif kind == "Error" then
        part(parent, 3, 14, 16, 16, 45, color, a and "top", 0.2)
        part(parent, 3, 14, 16, 16, -45, color, a and "top", 0.34)
    elseif kind == "Warning" then
        part(parent, 3, 11, 16, 12.5, 0, color, a and "top", 0.2)
        part(parent, 3, 3, 16, 22, 0, color, a and "pop", 0.42)
    else
        part(parent, 3, 10, 16, 19, 0, color, a and "top", 0.2)
        part(parent, 3, 3, 16, 10, 0, color, a and "pop", 0.4)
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
                    if child:IsA("Frame") then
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
    return function(watermark)
        function watermark:AddExecutor(options)
            options = options or {}
            local item = self:Add(nil, function()
                local info = nextUI:GetExecutorInfo()
                if not info.name then
                    return options.UnknownText or nextUI:Localize("executorUnknown", "Not detected")
                end
                local version = info.version and (" · " .. info.version) or ""
                return info.name .. version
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
                if not e.frame:IsDescendantOf(game) then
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
        function wm:AddTime()
            return self:Add(nil, function()
                return os.date("%H:%M:%S")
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
    }

    local function Badge(parent, spec, solid)
        if not spec or spec == "" then
            return nil
        end
        local text, col = spec, nil
        if type(spec) == "table" then
            text, col = spec.Text or spec.Title or "", spec.Color
        end
        text = TC(string.lower(tostring(text)))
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
        Text(frame, text, {
            Position = UDim2.fromOffset(0, -1),
            Size = UDim2.fromScale(1, 1),
            Font = T.FontBold,
            TextSize = 9,
            TextColor3 = col or "$Accent",
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
        })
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
        label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
        place()
    end

    context.Badge = Badge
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

__modules["rendering.InfoGridLayout"] = function(require)
-- Propósito: Calcula la distribución responsive de una imagen y sus tarjetas de datos.
local InfoGridLayout = {}

function InfoGridLayout.compute(width, count, fieldHeight)
    width = math.max(1, width)
    local gap, imageSize = 8, 124
    local side = width >= 440
    local gridX = side and imageSize + gap or 0
    local gridWidth = math.max(1, width - gridX)
    local columns = gridWidth >= 308 and 2 or 1
    local height = math.max(58, fieldHeight or 58)
    local gridHeight = math.ceil(count / columns) * (height + gap) - gap
    local gridY = side and 0 or imageSize + gap
    return {
        gap = gap,
        columns = columns,
        gridX = gridX,
        gridY = gridY,
        fieldWidth = (gridWidth - gap * (columns - 1)) / columns,
        fieldHeight = height,
        photoWidth = side and imageSize or width,
        photoHeight = side and math.max(imageSize, gridHeight) or imageSize,
        imageSize = math.min(imageSize, width),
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
        local gui = panelGui()
        self._panels = self._panels or {}
        self._panelZ = (self._panelZ or 0) + 1
        startLive()

        local sz = typeof(o.Size) == "Vector2" and o.Size or nil
        local headerH = 40
        local w = math.max(tonumber(o.Width) or (sz and sz.X) or 300, 140)
        local h = math.max(tonumber(o.Height) or (sz and sz.Y) or 180, 90)
        local resizable = o.Resizable ~= false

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
            local a, s2, vp = main.AbsolutePosition, main.AbsoluteSize, gui.AbsoluteSize
            local dx = math.clamp(a.X, 80 - s2.X, math.max(vp.X - 80, 80 - s2.X)) - a.X
            local dy = math.clamp(a.Y, 0, math.max(vp.Y - headerH, 0)) - a.Y
            if dx ~= 0 or dy ~= 0 then
                local p0 = main.Position
                main.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx, p0.Y.Scale, p0.Y.Offset + dy)
            end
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
            while not panel._dead and main:IsDescendantOf(game) do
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

__modules["windows.Frame"] = function(require)
-- Propósito: Compone cabecera, área de contenido y pie de la ventana.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    local IconAssets = context.IconAssets
    local New = context.New
    local Corner = context.Corner
    local GlassLayer = context.GlassLayer
    local Tween = context.Tween
    local Text = context.Text
    local Icon = context.Icon
    return function(scope)
        local o = scope.o
        local win = scope.win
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
        local function titleSize(searchWidth)
            return UDim2.new(1, -(titleX + titleRightPadding + (searchWidth > 0 and searchWidth + 8 or 0)), 1, 0)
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
            Tween(headerTitle, { Size = titleSize(width) }, 0.22)
        end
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
            local cname
            for _, n in ipairs({ "panel-left", "sidebar", "menu", "align-justify" }) do
                if IconAssets["lucide-" .. n] or IconAssets[n] then
                    cname = n
                    break
                end
            end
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
        local footerAlignments = {
            Left = Enum.TextXAlignment.Left,
            Center = Enum.TextXAlignment.Center,
            Right = Enum.TextXAlignment.Right,
        }
        local footerPadding = math.max(0, tonumber(o.FooterPadding) or 0)
        local footerSubtitleLabel = Text(footer, context.optionText(o, "SubTitle", ""), {
            Position = UDim2.fromOffset(footerPadding, 0),
            Size = UDim2.new(1, -2 * footerPadding, 1, 0),
            TextXAlignment = footerAlignments[o.FooterAlignment] or Enum.TextXAlignment.Center,
            TextColor3 = "$Sub",
            TextSize = 12,
        })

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
        -- Nota: Actualiza el pie sin recrear la ventana al cambiar el idioma.
        function win:SetSubTitle(title)
            footerSubtitleLabel.Text = TC(title or "")
        end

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
        local IntroFallbackIcons = { "lucide-sparkles", "lucide-zap", "lucide-star", "sparkles", "zap", "star" }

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
                local mic = Icon(mbtn, cfg.Icon or "menu", math.floor(bsize * 0.5), "OnAccent", {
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
            local sec = {}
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
            }, { List(6), Pad(16, 12, 16, 14) })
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
            }, { List(14), Pad(20, 18, 20, 20) })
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
            local function layoutColumns()
                local compact = o.Responsive ~= false and page.AbsoluteSize.X / math.max(uiScaleOf(main), 0.01) < 600
                local layout = cols:FindFirstChildOfClass("UIListLayout")
                layout.FillDirection = compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
                colL.Size = compact and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -7, 0, 0)
                colR.Size = colL.Size
                for _, entry in ipairs(columnCards) do
                    entry.card.Parent = compact and colL or entry.column
                end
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
                label.Text = tipEntry.cut and firstChar or plainText
                tipEntry.text = plainText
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
                    local tw = math.ceil(textWidth(TC(text), fs(13), T.FontBold))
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
                    local lbl = Text(b, TC(text), {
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
                            addBarItem(
                                tab,
                                (type(a) == "table" and a.MainName) or "Main",
                                type(a) == "table" and a.MainIcon or nil
                            )
                        end
                    end
                    local sub = win:AddTab(sa, sicon, tab)
                    table.insert(subs, sub)
                    addBarItem(sub, sub._name, sub._icon, sub._badge)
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
                        if e.ctx.win == win and e.frame.Parent and e.visible ~= false then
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
                local pGlass = switchRow(pop, "layers", NextUI:Message("ui.glass", "Glass"), 2, function()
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
                    "message-square",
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
                "layers",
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
        local searchBox
        local disconnectLocalization = NextUI:On("LocalizationChanged", function()
            if searchBox and searchBox.Parent then
                searchBox.PlaceholderText = NextUI:Localize("searchPlaceholder", "Search...")
            end
        end)
        connect(main.Destroying, disconnectLocalization)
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
                Parent = header,
            }, { Corner(6), boxStroke })
            Icon(box, "search", 14, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
            searchBox = New("TextBox", {
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -58, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                PlaceholderText = NextUI:Localize("searchPlaceholder", "Search..."),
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
                local want = hovering or searchBox:IsFocused() or searchBox.Text ~= ""
                if want ~= expanded then
                    expanded = want
                    scope.setHeaderSearchWidth(expanded and searchW or collapsedW)
                    Tween(box, { Size = UDim2.fromOffset(expanded and searchW or collapsedW, 30) }, 0.22)
                end
                searchBox.PlaceholderText = expanded and NextUI:Localize("searchPlaceholder", "Search...") or ""
                clear.Visible = expanded and searchBox.Text ~= ""
                hint.Visible = expanded and searchBox.Text == "" and not searchBox:IsFocused()
            end
            updateAux()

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
                local low, out, pos = text:lower(), {}, 1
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
                local q = raw:lower():match("^%s*(.-)%s*$")
                results.Visible = q ~= ""
                content:SetAttribute("Covered", results.Visible)
                if q == "" then
                    return
                end
                NextUI._toggleDrop(nil)
                local n = 0
                for _, e in ipairs(NextUI._index) do
                    if e.ctx.win == win and e.frame.Parent and e.visible ~= false then
                        local hay = (e.title .. " " .. tostring(e.desc or "")):lower()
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
                            local descHit = e.desc and tostring(e.desc):lower():find(q, 1, true)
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
            main.Size = UDim2.fromOffset(math.min(current.X.Offset, fit.X), math.min(current.Y.Offset, fit.Y))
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
