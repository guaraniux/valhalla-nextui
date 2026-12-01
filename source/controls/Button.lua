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
