-- Propósito: Comparte las medidas de contenido y desplazamiento de páginas y galerías.
local Geometry = { left = 20, right = 20, top = 18, bottom = 20, pageGap = 14, gap = 8, thumbWidth = 4, thumbInset = 3 }
function Geometry.cell(width, index, columns, left, right)
    left, right = left or 0, right or 0
    local available = math.floor(width - left - right)
    local base = math.floor((available - (columns - 1) * Geometry.gap) / columns)
    local column = (index - 1) % columns
    local size = column == columns - 1 and available - (columns - 1) * (base + Geometry.gap) or base
    return left + column * (base + Geometry.gap), math.max(1, size)
end
return Geometry
