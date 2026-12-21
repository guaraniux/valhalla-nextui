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
