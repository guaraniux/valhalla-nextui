# Listas de selección

## Contrato de .30

AddChoiceCards muestra tarjetas inline y conserva un ID de texto. AddPriorityList muestra una lista vertical con botones nativos para subir, bajar e incluir/excluir; Get devuelve una copia de order y excluded. El consumidor proporciona Items con Id único, Title o TitleKey, Image y Details o DetailsKey. Se admiten TitleValues/DetailsValues. PlaceholderIcon se resuelve en el catálogo habitual y las imágenes usan ImageFallback. Las listas no consultan juegos, servicios de negocio ni catálogos remotos.

```lua
local cards = section:AddChoiceCards({
    Items = {{Id = "one", Title = "First", Image = "rbxassetid://42", Details = "Example"}},
    Flag = "example.selected", Default = "one",
    Callback = function(id) print(id) end,
})
local priorities = section:AddPriorityList({
    Items = {{Id = "one", Title = "First", Image = "rbxassetid://42"}},
    Flag = "example.preferences", Default = {order = {"one"}, excluded = {}},
})
cards:SetItems({})
priorities:Set({order = {"one"}, excluded = {one = true}}, true)
```

Set/Get, SetItems, SetLocked/IsLocked, Gui y Destroy son públicos. Set(value,true) actualiza valor y flag sin llamar al callback. ApplyConfig conserva esa ausencia de callback para estas listas y emite FlagChanged normalmente. Esto permite restaurar intención sin simular una pulsación. Un elemento ChoiceCards con Locked=true no responde a pulsaciones; un bloqueo del control afecta a todos. Los setters programáticos continúan disponibles. SetItems no borra la elección guardada si no hay elementos y conserva prioridades de IDs ausentes, añadiendo al final IDs nuevos. Items y metadatos no se exportan al perfil. Después de Destroy, Set y SetItems retornan false sin actuar.

## Presentación

SelectionCard comparte superficies, trazo, miniatura de 48 px, texto de 13 y etiqueta superior de 11 con la galería. Las tarjetas inline tienen 80 px de alto, separación de 8 y entre una y tres columnas según el espacio; una tarjeta final aislada ocupa el ancho de su fila. PriorityList usa una columna y reserva el espacio de sus tres botones. El consumidor puede situarla en una sección plegable; el desplazamiento corresponde a la página. No se introduce otro scroll dentro del editor.

## Verificación

SelectionList.luau ejercita selección manual, bloqueo, orden/exclusión, exportación/restauración de perfiles, actualizaciones de metadatos, doce temas y PC/móvil. DropdownCards verifica por separado los márgenes compartidos de la galería y la barra nativa. Las pruebas utilizan servicios simulados. La aceptación visual y los gestos en Roblox real corresponden al consumidor.


## Densidad compacta desde .31

Compact=true está disponible en AddChoiceCards y AddPriorityList. Usa una columna, filas de 48 px, miniatura de 32, icono de reserva de 16 y separación de 8. Title/Details conservan tamaños de 13/11 y una línea con truncado; los textos se centran como bloque y reservan el espacio de controles. Omitir Compact conserva las tarjetas de 80 px y miniaturas de 48. Las flags, imágenes, selección, orden, bloqueos y limpieza mantienen el contrato de .30. AuxiliaryWindows.luau verifica la composición compacta dentro de AddWindow.
