# Listas de selección

## Orden visual calculado desde .43

PriorityList admite Reorderable=false: oculta las flechas y conserva el botón de inclusión/exclusión. ShowDetails=true añade Details o DetailsKey junto al puesto o a la marca de exclusión. SetDisplayOrder(ids) establece un orden visual independiente: copia IDs únicos conocidos, completa los restantes con el respaldo y no modifica Get(), flags o perfil. SetDisplayOrder(nil) vuelve al orden guardado. La aplicación calcula el orden; la biblioteca conserva geometría, traducciones e interacción. El espacio derecho se ajusta al único botón restante.

## Insignias y visibilidad desde .37

Cada Item puede proporcionar Badge={Text="2",Tone="Success"}. SelectionCard comparte el constructor de insignias, reserva ancho para evitar solapar el nombre y la coloca a 10 píxeles del borde superior/derecho en ChoiceCards. PriorityList reserva además sus botones. Se conserva la cifra sin abreviarla. Cambiar el metadato actualiza la insignia; retirarlo destruye su frame y observador de tamaño. Los estados Dimmed/Highlighted, imágenes y selección son independientes. La aplicación decide qué cantidad mostrar; la biblioteca no interpreta inventarios.

VisibleWhen y SetVisible ocultan la lista sin cambiar su ID, prioridades ni exclusiones. Los detalles de visibilidad de ancestros, búsqueda y favoritos están en docs/api.md. SelectionList y ContainerVisibility prueban actualizaciones, retirada, geometría, flags, PC y móvil.

## Orden del texto desde .36

DetailsPosition="Below" muestra el nombre antes de los detalles en tarjetas normales y compactas de ChoiceCards y PriorityList. "Above" y el valor omitido conservan la etiqueta superior. Tiles mantiene su nombre encima de los detalles. Un valor distinto se rechaza antes de crear la lista. La opción solo cambia geometría: conserva fuentes 13/11, separación de 4, centrado, imágenes, flags y estados visuales. SelectionList y la integración del consumidor comprueban el orden vertical en PC y móvil.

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


## Tarjetas con imagen superior desde .32

AddChoiceCards({Layout="Tiles",Columns=3,Items=...}) mantiene tres opciones en una misma fila, incluso con viewport estrecho. Columns es opcional, entero de 1 a 6, y puede fijar también las columnas de las tarjetas normales. PriorityList mantiene una columna. Sin Columns, las selecciones conservan su distribución responsive; Compact continúa en una columna por defecto.

Tiles coloca una imagen de 48 px centrada arriba, título y detalles debajo, con márgenes de 10. Conserva los tamaños de texto de 13/11, admite hasta dos líneas por texto y trunca el exceso. SelectionCard mide un alto mínimo; SelectionList comparte el mayor alto de la fila, desde 136 px. Se mantienen los IDs, selección, flags, imágenes, bloqueos, temas y destrucción de .30. Compact se subordina a Tiles cuando se declaran juntos. SelectionTiles.luau verifica tres opciones horizontales, texto acotado, selección y doce temas en PC/móvil.


## Miniaturas fluidas desde .33

En Layout=Tiles, ImageAspectRatio es un número finito mayor que cero. Por ejemplo, ImageAspectRatio=16/9 usa todo el ancho de tarjeta salvo los márgenes nativos de 10 px; calcula la altura proporcional y aplica ScaleType.Crop. SelectionCard incorpora esa medida al alto mínimo y SelectionList conserva un alto común por fila. Sin el parámetro, la imagen mantiene sus 48 px y ScaleType.Fit. Las filas normales, compactas y PriorityList no cambian.

Si los elementos omiten Details, la etiqueta secundaria permanece oculta. El consumidor puede mostrar únicamente imagen y nombre. SelectionTiles verifica ambas variantes, márgenes, proporción, textos, selección y doce temas en PC/móvil.


## Solo lectura y estados visuales desde .34

ReadOnly=true impide selección manual, ordenación e inclusión/exclusión sin mostrar la capa atenuada de SetLocked. Los setters programáticos siguen disponibles. El bloqueo interactivo y el aspecto visual permanecen separados: ReadOnly no modifica el ID guardado ni dispara callbacks.

Un elemento con Highlighted=true usa el borde Accent, igual al estado visual seleccionado, pero no se convierte en la selección. Se pueden resaltar varios elementos. Dimmed=true muestra una capa Card con transparencia 0,45 dentro de esa tarjeta y esquinas de 6 píxeles. Es la atenuación nativa de bloqueo aplicada por elemento; no cubre los espacios entre tarjetas. La capa se crea cuando se necesita y se destruye con la tarjeta. No se modifica la transparencia de la imagen ni sus señales de carga.

Estos estados no se guardan en el perfil: son metadatos proporcionados por el consumidor mediante SetItems. Actualizar metadatos vuelve a pintar el mismo registro, conservando imágenes, geometría y limpieza. Las opciones omitidas mantienen los controles existentes. Las pruebas verifican varios estados, actualización, ausencia de selección o callbacks, temas, bloqueo global separado y solo lectura en PriorityList y ChoiceCards.
