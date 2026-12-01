-- Propósito: Muestra la respuesta visual de un error de control.
return function(context)
    local Tween = context.Tween
    local ERROR_RED = Color3.fromRGB(255, 92, 92)
    local function flashError(frame, rest)
        if not frame or not frame.Parent then
            return
        end
        frame.BackgroundColor3 = ERROR_RED
        Tween(frame, { BackgroundColor3 = rest() }, 0.5)
    end

    context.flashError = flashError
end
