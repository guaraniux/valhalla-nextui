-- Propósito: Calcula la distribución responsive de una imagen y sus tarjetas de datos.
local InfoGridLayout = {}

function InfoGridLayout.compute(width, count, fieldHeight)
    width = math.max(1, width)
    local gap, imageSize = 8, 124
    local side = width >= 440
    local gridX = side and imageSize + gap or 0
    local gridWidth = math.max(1, width - gridX)
    local columns = gridWidth >= 308 and 2 or 1
    local height = math.max(58, fieldHeight or 58)
    local gridHeight = math.ceil(count / columns) * (height + gap) - gap
    local gridY = side and 0 or imageSize + gap
    return {
        gap = gap,
        columns = columns,
        gridX = gridX,
        gridY = gridY,
        fieldWidth = (gridWidth - gap * (columns - 1)) / columns,
        fieldHeight = height,
        photoWidth = side and imageSize or width,
        photoHeight = side and math.max(imageSize, gridHeight) or imageSize,
        imageSize = math.min(imageSize, width),
        height = side and math.max(imageSize, gridHeight) or gridY + gridHeight,
    }
end

return InfoGridLayout
