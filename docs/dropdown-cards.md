# Selector visual de tarjetas

## Detalles por opción desde .35

ValueDetails relaciona cada ID con un texto o Message. SetValueDetails reemplaza el mapa y actualiza la selección; cierra una galería abierta como los setters de imágenes y etiquetas. La galería muestra el detalle bajo el nombre con la tipografía y medición compartidas de SelectionCard. Los detalles no modifican IDs, búsquedas, flags ni valores persistidos. Omitirlos conserva la presentación anterior. La biblioteca no interpreta precios o monedas; el consumidor proporciona el texto.

## Contrato

Desde 1.3.5-valhalla.27, AddDropdown permite Style="Cards" en selección única. Values contiene los IDs; ValueLabels ofrece nombres o Message; ValueImages relaciona esos mismos IDs con fuentes de imagen. Flag persiste solo el ID, nunca la imagen. Default, Search y PlaceholderIcon siguen los contratos nativos. Multi=true se rechaza en esta variante; el dropdown tradicional no cambia su presentación.

```lua
local choice = section:AddDropdown({
    Title = "Item",
    Style = "Cards",
    Flag = "example.item",
    Values = { "one", "two" },
    ValueLabels = { one = "First", two = "Second" },
    ValueImages = { one = "rbxassetid://42", two = "rbxassetid://43" },
    Default = "one",
    Search = true,
    PlaceholderIcon = "photo",
})
choice:SetValueImages({ one = "rbxassetid://44" })
choice:SetLocked(true)
```

## Presentación y ciclo de vida

La tarjeta cerrada mide 80 píxeles lógicos y su miniatura, 48. La galería usa dos columnas desde 360 píxeles lógicos y una en anchos menores. Presenta hasta tres filas y limita la altura a la ventana; el resto se desplaza. La búsqueda acepta el nombre visible o el ID, compacta las posiciones de los resultados y conserva la selección. Un borde con Accent indica el elemento elegido. Se mantienen los tokens existentes y la tipografía nativa; el estilo no añade colores propios ni iconos al catálogo.

Set/Get/Refresh/SetValueLabels y SetValueImages mantienen los IDs y actualizan la presentación. Actualizar etiquetas, imágenes o valores cierra la galería abierta. SetLocked cierra e impide abrirla. Un botón de una galería cerrada no puede cambiar la selección. Gui expone el propietario, tanto en Style="Cards" como en la variante tradicional.

SelectionCard reutiliza InfoCard e ImageFallback. Las imágenes ausentes o fallidas muestran únicamente el icono de reserva. Durante la carga no se superpone ese icono; generaciones anteriores y trabajos posteriores al cierre no sobrescriben la fuente actual. El cierre del propietario elimina sus popups y registro de apertura y destruye las suscripciones de sus tarjetas.

## Verificación

DropdownCards.luau comprueba miniaturas, selección por botón, IDs del perfil, filtros por ID, actualización de imágenes y etiquetas, caption localizado, doce temas, cierre, bloqueo, botones obsoletos y límites de popup en PC/móvil y ancho de una columna. ImageFallback.luau cubre éxito, fallo y respuestas antiguas. Las pruebas utilizan servicios simulados; la revisión visual y de gestos en el cliente Roblox real permanece a cargo del consumidor.

## Coherencia de bordes desde .28

La fila propietaria de Style="Cards" no recorta descendientes, para que el UIStroke de la superficie compartida sea visible entero. La galería reserva un píxel alrededor de las tarjetas dentro del scroll y usa ocho píxeles de margen externo y separación entre filas/columnas. La miniatura de 48 tiene margen izquierdo de diez y el texto comienza en 68, manteniendo diez de separación; el borde derecho de la flecha usa diez. Las imágenes y su contenedor no añaden un borde rectangular propio.

SelectionCard mide el texto y reutiliza InfoCard.placeText con desplazamiento opcional. Los consumidores existentes de InfoCard mantienen 52 por defecto. Etiqueta y valor conservan la separación de cuatro y el mismo centrado vertical que las estadísticas. El cambio no altera paleta, contraste, radios ni selección. DropdownCards verifica estas condiciones, límites y limpieza en PC/móvil y doce temas.

## Separación de la barra desde .29

La galería usa ancho y desplazamiento del thumb de Scroller para reservar su espacio, con un píxel lógico entre borde de tarjeta y barra. Los anchos de columnas son enteros y la última recibe el resto, conservando la separación también en anchos impares. Se mantiene el píxel para el trazo en el origen y la separación de ocho entre columnas. Se sustituye la reserva fija, que dejaba margen adicional tras el redondeo de Roblox.

DropdownCards compara la separación de las instancias con su escala en PC/móvil; falla en .28 y pasa con la corrección. La medición nativa de la galería anterior dio tres píxeles; el cálculo nuevo aplicado temporalmente dio uno y el popup se cerró restaurando su bloqueo. Esta medición valida la geometría, sin afirmar que se ejecutó una nueva instancia completa de la biblioteca.


## Márgenes compartidos desde .30

Esta referencia sustituye los márgenes externos de .28 y el criterio de un píxel entre tarjetas y barra de .29. ScrollGeometry centraliza left/right=20, top=18, bottom=20, gap=8, thumbWidth=4 y thumbInset=3. Las páginas principales conservan sus medidas; la galería mueve el ScrollingFrame al ancho completo del popup, coloca su contenido y búsqueda a 20 px del borde y permite que la barra llegue a 3 px del extremo derecho. La altura mantiene el píxel vertical del trazo y las columnas distribuyen el resto entero. El selector tradicional conserva sus márgenes de 6 px. DropdownCards verifica el margen físico con escala en PC/móvil, filtro y una columna. La biblioteca no añade reglas de cajas o juegos.
