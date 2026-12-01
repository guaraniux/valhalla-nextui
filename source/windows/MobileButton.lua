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
