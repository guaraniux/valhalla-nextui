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
