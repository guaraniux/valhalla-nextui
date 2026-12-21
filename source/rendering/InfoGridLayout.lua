-- Propósito: Calcula la distribución responsive de una imagen y sus tarjetas de datos.
local InfoGridLayout = {}

function InfoGridLayout.compute(width, count, fieldHeight, showImage, maximumColumns, compact)
    width = math.max(1, width)
    showImage = showImage ~= false
    local gap, imageSize = 8, compact and 64 or 124
    local side = showImage and (compact or width >= 440)
    local gridX = side and imageSize + gap or 0
    local gridWidth = math.max(1, width - gridX)
    local columns = gridWidth >= 308 and (maximumColumns or 2) or 1
    if not showImage then
        columns = math.min(count, columns)
    end
    local height = math.max(compact and 64 or 58, fieldHeight or 58)
    local gridHeight = math.ceil(count / columns) * (height + gap) - gap
    local gridY = (not showImage or side) and 0 or imageSize + gap
    return {
        gap = gap,
        columns = columns,
        gridX = gridX,
        gridY = gridY,
        fieldWidth = (gridWidth - gap * (columns - 1)) / columns,
        fieldHeight = height,
        photoWidth = showImage and (side and imageSize or width) or 0,
        photoHeight = showImage and (side and math.max(imageSize, gridHeight) or imageSize) or 0,
        imageSize = showImage and math.min(compact and imageSize - 16 or imageSize, width) or 0,
        height = side and math.max(imageSize, gridHeight) or gridY + gridHeight,
    }
end

return InfoGridLayout
