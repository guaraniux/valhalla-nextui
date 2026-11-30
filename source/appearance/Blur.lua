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
