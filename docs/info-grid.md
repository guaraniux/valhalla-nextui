# Cuadrícula de información

## Visibilidad desde .37

AddInfoGrid acepta VisibleWhen y expone SetVisible. La visibilidad manual se combina con la condición de flag sin borrar campos o imagen. Ocultar una sección contenedora afecta a su presentación y a sus controles buscables; volver a mostrarla conserva datos y distribución.

Desde `1.3.5-valhalla.11`, `AddInfoGrid(options)` presenta una imagen y tarjetas con icono, etiqueta y valor. Desde `.12` utiliza los nombres Tabler de API 4. Recibe datos explícitos, sin consultar jugadores, juegos o servicios de identidad.

```lua
local grid = section:AddInfoGrid({
    Name = "ExampleInfo",
    PlaceholderIcon = "photo",
    Image = "rbxassetid://42",
    Fields = {
        { Id = "name", TitleKey = "app.example.name", Icon = "info-circle", Value = "Example" },
        { Id = "count", Title = "Count", Icon = "hash", Value = 0, Monospace = true },
    },
})
grid:Set("name", "Updated example")
grid:SetValues({ name = "Another example", count = 2 })
grid:SetImage("rbxassetid://43")
grid:Destroy()
```

`Fields` requiere al menos un campo con `Id` único. `Title`, `TitleKey`, `TitleValues` y descriptores `Message` reutilizan la localización existente. Los valores pueden ser números, booleanos, texto o mensajes localizados; `nil` se presenta como una raya. `false` y `0` se conservan.

`Set(id, value)` actualiza un valor; devuelve `false` si el campo no existe o el control se cerró. `SetValues(values)` valida todos los IDs antes de modificar datos y realiza una sola actualización de medidas. Las etiquetas y los mensajes se traducen al cambiar el idioma. Los nombres y valores se muestran como texto literal, sin interpretar RichText.

`SetImage(source)` admite los formatos del cargador de imágenes. Una fuente vacía recupera el icono de reserva. Repetir la misma fuente no reinicia su carga. Desde `.13`, `assets/ImageFallback` mantiene estados de carga, imagen válida y fallo. Mientras carga no superpone el icono; lo presenta únicamente ante una fuente ausente o un fallo. La señal IsLoaded y la confirmación de precarga permiten mostrar la imagen válida. Las cargas usan una imagen temporal y una generación: una respuesta anterior o posterior al cierre no sobrescribe la fuente actual. La precarga de URL comprueba su resultado. El propietario decide qué recurso representa la imagen.

## Distribución y responsabilidades

Desde 440 píxeles lógicos, la imagen queda a la izquierda. Con menos ancho aparece arriba. La cuadrícula utiliza dos columnas cuando dispone de al menos 308 píxeles; en el resto usa una. La imagen mide hasta 124 píxeles; el alto de las filas se adapta al texto y a la tipografía. Los textos largos se envuelven en líneas. El control no incorpora una marquesina ni lógica de dominio.

`controls/InfoGrid` construye tarjetas, traduce textos, presenta valores y libera sus conexiones. `rendering/InfoGridLayout` calcula únicamente geometría; `assets/ImageFallback` posee el estado visual y su suscripción, y `ImageLoader` resuelve y valida recursos. La fábrica de controles instala la API en los contenedores existentes. Los iconos de datos miden 16 píxeles, como los de sección; las reservas miden 24. Se utilizan los tokens de tema y vidrio de NextUI; los valores no crean flags ni se incluyen en los perfiles.

`tests/InfoGrid.luau` cubre ancho reducido, una o varias filas, textos largos, doce temas, idiomas, valores false/0, validación atómica, imágenes antiguas y cierre. `tests/ImageFallback.luau` verifica estados exclusivos, precarga confirmada, fallos, respuestas antiguas y desconexión. La referencia de composición `.14` permanece válida para interfaces que no añaden este control. Las pruebas usan servicios simulados.

Referencia de carga: [ImageLabel.IsLoaded](https://create.roblox.com/docs/reference/engine/classes/ImageLabel#IsLoaded) y [ContentProvider.PreloadAsync](https://create.roblox.com/docs/reference/engine/classes/ContentProvider#PreloadAsync).

## Variante sin imagen desde .19

ShowImage=false omite ImageCard, Image, Placeholder y cualquier carga de imagen, incluso si el consumidor proporciona Image por error. SetImage devuelve false. Los iconos de cada dato continúan visibles y miden 16 píxeles. Un dato ocupa la fila entera; varios usan dos columnas cuando hay al menos 308 píxeles disponibles y una columna en anchos menores. La altura incluye únicamente las filas de datos. SetValues mantiene actualización atómica, localización y ajuste al texto.

ShowImage omitido o true conserva la variante anterior y sus umbrales de imagen, sin cambios en Inicio. InfoGrid.luau verifica ambas variantes en PC/móvil, doce temas e idiomas, sin trabajos de carga en la variante desactivada, filas dentro de límites y limpieza. Las pruebas usan servicios simulados.


## Columna de datos única desde .34

Columns admite 1 o 2 y limita las columnas de las tarjetas de datos. Columns=1 coloca cada campo debajo del anterior, con la separación nativa de 8 píxeles. La imagen mantiene su distribución responsive: a la izquierda desde 440 píxeles lógicos y arriba con menos ancho. Con dos campos breves, dos tarjetas de 58 píxeles más su separación suman los 124 píxeles de la imagen. Los textos largos pueden aumentar el alto de las filas sin recortarse.

Omitir Columns mantiene el cálculo anterior; Columns=2 también conserva la reducción a una columna si falta ancho. Otros valores se rechazan antes de crear componentes. InfoGridLayout calcula la geometría y InfoGrid valida y presenta. Las pruebas cubren anchos 240, 440 y 600, límites, alturas, separación, validación y los contratos anteriores. No cambian colores, márgenes ni campos de otros consumidores.
