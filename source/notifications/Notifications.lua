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
