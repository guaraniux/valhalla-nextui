-- Propósito: Actualiza el recorrido de pestaña y sección activa.
return function(context)
    local NextUI = context.NextUI
    local TC = context.TC
    local T = context.T
    return function(scope)
        local win = scope.win
        local scale = scope.scale
        local headerTitle = scope.headerTitle
        local function richEsc(x)
            return (tostring(x):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
        end
        local crumbTab, crumbSec = "", nil
        local function renderCrumb()
            if crumbSec then
                local sub, txt = "#" .. T.Sub:ToHex(), "#" .. T.Text:ToHex()
                headerTitle.Text = string.format(
                    '<font color="%s">%s  &gt;</font>  <font color="%s">%s</font>',
                    sub,
                    richEsc(TC(crumbTab)),
                    txt,
                    richEsc(TC(crumbSec))
                )
            else
                headerTitle.Text = richEsc(TC(crumbTab))
            end
        end
        NextUI:_AddPaint(renderCrumb, headerTitle)
        local function setCrumb(tabName, secName)
            crumbTab, crumbSec = tabName, secName
            renderCrumb()
        end
        local function updateCrumb(tab)
            if win._current ~= tab or not tab._sections then
                return
            end
            local top = tab._page.AbsolutePosition.Y + 6 * scale.Scale
            local best, bestY
            for _, sct in ipairs(tab._sections) do
                local fr = sct.frame
                if fr.Parent then
                    local y = fr.AbsolutePosition.Y
                    if y <= top and y + fr.AbsoluteSize.Y > top and (not bestY or y > bestY) then
                        best, bestY = sct, y
                    end
                end
            end
            local name = best and best.title or nil
            if name ~= crumbSec then
                setCrumb(crumbTab, name)
            end
        end

        scope.setCrumb = setCrumb
        scope.updateCrumb = updateCrumb
    end
end
