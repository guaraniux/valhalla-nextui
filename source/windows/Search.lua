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
