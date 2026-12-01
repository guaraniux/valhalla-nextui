-- Propósito: Compone categorías, pestañas y recorrido de navegación.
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
        require("windows.navigation.Breadcrumbs")(context)(scope)
        require("windows.navigation.Categories")(context)(scope)
        require("windows.navigation.Tabs")(context)(scope)
    end
end
