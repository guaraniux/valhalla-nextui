# Cuadrícula de información

Desde `1.3.5-valhalla.11`, `AddInfoGrid(options)` presenta una imagen y tarjetas con icono, etiqueta y valor. Es un control genérico de API 3: recibe datos explícitos, sin consultar jugadores, juegos o servicios de identidad.

```lua
local grid = section:AddInfoGrid({
    Name = "ExampleInfo",
    PlaceholderIcon = "image",
    Image = "rbxassetid://42",
    Fields = {
        { Id = "name", TitleKey = "app.example.name", Icon = "info", Value = "Example" },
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

`SetImage(source)` admite los formatos del cargador de imágenes. Una fuente vacía recupera el icono de reserva. Repetir la misma fuente no reinicia su carga. Las URL usan el cargador existente y una imagen temporal; una respuesta anterior o posterior al cierre no sobrescribe la fuente actual. El estado `IsLoaded` controla el placeholder. El propietario decide qué recurso representa la imagen.

## Distribución y responsabilidades

Desde 440 píxeles lógicos, la imagen queda a la izquierda. Con menos ancho aparece arriba. La cuadrícula utiliza dos columnas cuando dispone de al menos 308 píxeles; en el resto usa una. La imagen mide hasta 124 píxeles; el alto de las filas se adapta al texto y a la tipografía. Los textos largos se envuelven en líneas. El control no incorpora una marquesina ni lógica de dominio.

`controls/InfoGrid` construye tarjetas, traduce textos, presenta valores e imágenes y libera sus conexiones. `rendering/InfoGridLayout` calcula únicamente geometría. La fábrica de controles instala la API en los contenedores existentes. Se utilizan los tokens de tema y vidrio de NextUI; los valores no crean flags ni se incluyen en los perfiles.

`tests/InfoGrid.luau` cubre ancho reducido, una o varias filas, textos largos, doce temas, idiomas, valores false/0, validación atómica, imágenes antiguas y cierre. La referencia de composición `.10` permanece válida para interfaces que no añaden este control. Las pruebas usan servicios simulados.
