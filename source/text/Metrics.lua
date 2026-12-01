-- Propósito: Mide texto para calcular el tamaño de componentes.
return function(context)
    local TextService = context.TextService
    local function textWidth(s, size, font)
        local ok, v = pcall(function()
            return TextService:GetTextSize(tostring(s), size, font, Vector2.new(1000, 100)).X
        end)
        return ok and v or (#tostring(s) * size * 0.56)
    end

    context.textWidth = textWidth
end
