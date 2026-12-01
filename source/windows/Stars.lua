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
