# API propia de NextUI

## Tarjetas de identidad compactas desde .44

AddInfoGrid({Compact=true,Columns=1,Fields=...}) mantiene el contenedor de imagen a la izquierda, también con poco ancho. La tarjeta de imagen mide 64 píxeles de ancho; la imagen interior mide 48. El intervalo entre imagen y datos es 8; ambos contenedores comparten el alto necesario desde 64 píxeles. El comportamiento predeterminado y los otros modos no cambian.

SetFieldTitle(id,value) actualiza una etiqueta existente, aceptando texto o Message, y vuelve a medirla; devuelve false para IDs desconocidos o controles destruidos. No altera valores ni preferencias.

Dimmable=true construye una superficie CanvasGroup. SetDimmed(true) aplica GroupTransparency=0.5 al conjunto; false lo restaura a cero. Reserva un píxel alrededor de las tarjetas para evitar recortar sus trazos. Sin Dimmable, SetDimmed devuelve false. La biblioteca no decide si una identidad está activa, muerta o ausente: la aplicación entrega esa condición. API 4 permanece.

## Imágenes Roblox desde .39

Los controles de imagen aceptan IDs numéricos, rbxassetid y URLs conocidas de assetdelivery.roblox.com/v1/asset, roblox.com/asset y miniaturas legacy. La biblioteca normaliza esas URLs al cargador nativo, sin descargar esos assets mediante HttpGet ni crear archivos temporales. Si falla el asset, intenta su miniatura. Las imágenes externas mantienen su transporte HTTP y reserva visual; los hosts que solo contienen roblox.com como parte de otro dominio no se normalizan.

Los esquemas y tamaños de miniatura siguen la [documentación oficial de Roblox](https://create.roblox.com/docs/projects/assets#asset-uris). API 4 permanece y los consumidores pueden entregar el valor original del catálogo.

## Contenedores condicionales desde .37

AddSection, AddInfoGrid, AddChoiceCards y AddPriorityList aceptan VisibleWhen con el mismo contrato de las filas y exponen SetVisible. La sección también expone Gui. La condición y la visibilidad manual se combinan: ocultar manualmente impide que una flag vuelva a mostrar el contenedor. Ocultar conserva valores, flags, selección y configuración. Los controles bajo un ancestro oculto quedan fuera de búsqueda y favoritos, incluso si esos paneles ya están abiertos; las pestañas inactivas continúan siendo buscables. Los contenedores de columnas sin tarjetas visibles no dejan un hueco en la página. Las suscripciones se liberan al destruir el propietario.

Los elementos de ChoiceCards/PriorityList aceptan Badge con el formato compartido de insignias, por ejemplo { Text = "2", Tone = "Success" }. La biblioteca reserva espacio y sitúa la insignia dentro del borde superior derecho, antes de los botones de prioridad cuando existen. El texto se actualiza con SetItems y desaparece al retirar Badge; no se exporta como preferencia ni modifica el ID seleccionado. Success reutiliza el verde semántico existente.

## Espaciado y detalles de tarjetas desde .35

AddSection acepta ContentSpacing, un número finito no negativo para la separación vertical entre controles. El valor predeterminado sigue siendo 6; no cambia el padding. Un valor inválido se rechaza antes de crear la tarjeta.

AddDropdown con Style="Cards" acepta ValueDetails y expone SetValueDetails. Cada ID se relaciona con un texto o Message mostrado bajo el nombre en la selección y la galería. La localización se vuelve a resolver al cambiar de idioma. Actualizar detalles cierra la galería; IDs, búsquedas y flags se conservan. El metadato visual no se guarda en el perfil ni interpreta precios o monedas. API 4 se mantiene.

Contrato público `ApiVersion = 4`. La API original se conserva salvo los cambios de flags, identidad automática e iconos descritos aquí. Estas extensiones pertenecen al fork.

Desde `.12`, los iconos usan nombres Tabler explícitos y un registro mínimo. `IconNames` y `Icons` son de solo lectura; `GetIcon` devuelve la URI resuelta. `ConfigureStorage` acepta `IconsFolder`. Los nombres y alias antiguos se retiraron. Consulta [migración y carga de iconos](icons.md). El formato de perfiles no cambia.

## Datos de usuario desde 1.3.5-valhalla.9

La biblioteca no crea una tarjeta de usuario ni obtiene avatar, nombre visible, nombre de cuenta o ID del jugador. `CreateWindow.Profile`, `Watermark:AddPlayer`, el elemento integrado `Player` y la resolución automática de `{user}` / `{username}` se retiraron en API 3. La navegación ocupa el espacio liberado por la tarjeta.

La aplicación decide qué datos presentar y dónde. Puede usar los controles genéricos, `Watermark:Add(name, value)` o `AddWindow({ Variables = { user = "Example", username = "example" }, ... })`, además de `panel:SetVariable`. Sin valores explícitos, los marcadores `{user}` / `{username}` permanecen sin resolver. Los indicadores FPS, ping, hora y ejecutor se mantienen.

Las referencias a `LocalPlayer:WaitForChild("PlayerGui")` se conservan únicamente como alternativa técnica para alojar interfaces. No consultan identidad ni crean una sección de usuario. Este cambio no afecta la serialización de configuraciones ni los perfiles guardados por las aplicaciones.

## Eventos y cierre

`NextUI:On(eventName, callback)` devuelve una función para cancelar la suscripción. Eventos disponibles: `AppearanceChanged(appearance)`, `ConfigApplied(success, failures)`, `FlagChanged(flag, value, previous)`, `LocalizationChanged()` y `Destroying()`. `NextUI:OnDestroy(callback)` es el acceso específico a `Destroying`.

Los observadores se ejecutan de forma síncrona y aislada con `pcall`. El cierre es idempotente y tolera llamadas recursivas. Los observadores se invocan una vez, antes de liberar la UI, para permitir que la aplicación guarde el perfil. La aplicación conserva la responsabilidad de detener sus módulos.

```lua
local disconnect = NextUI:OnDestroy(function()
    -- Nota: Guarda aquí los datos propios de la aplicación.
end)
NextUI:Destroy()
disconnect()
```

## Apariencia

`GetAppearance()` devuelve `{ theme, glass, glassBlur }`. Los setters `SetTheme`, `SetGlass` y `SetGlassBlur` emiten `AppearanceChanged`. El nombre de tema conserva su ID interno aunque se traduzca la etiqueta.

Los cambios de tema conservan enlaces visuales bajo `CoreGui`, `PlayerGui` y contenedores externos de `gethui()`. Las paletas originales y el barrido animado se mantienen; la purga periódica retira instancias sin padre.

`BindAppearanceFlags()` registra `nextui.theme`, `nextui.glass` y `nextui.glassBlur`. Acepta opcionalmente `{ theme = "...", glass = "...", glassBlur = "..." }` para elegir las claves. Los valores siguen los setters nativos y se incluyen en `ExportConfig()`.

La visibilidad de la lista de atajos usa `nextui.keybindList.visible`. La aplicación debe migrar la clave anterior `valhalla.keybindList.visible` si ya guardó perfiles con ella.

## Valores y perfiles

`RegisterValue(flag, getter, setter)` registra un valor sin crear un control visual. `ExportConfig()` devuelve una tabla serializable de flags y valores actuales. Conserva `false`, colores, enums y tablas anidadas.

`ApplyConfig(data)` devuelve `success, failures`. Aplica opciones conocidas en orden de clave, ejecuta sus setters y callbacks, ignora claves desconocidas y devuelve los errores por opción. Una carga con errores puede haber aplicado otras opciones; no es transaccional. Acepta tanto enums antiguos con `e = "Enum.KeyCode"` como los nuevos con `e = "KeyCode"`.

`SaveConfig(name)` y `LoadConfig(name)` siguen disponibles para aplicaciones que quieran que la biblioteca escriba archivos. Valhalla utiliza `ExportConfig` y `ApplyConfig` y administra su propio JSON versionado.

`ConfigureStorage({ ConfigFolder, DataFolder, CacheFolder })` configura las rutas nativas y carga favoritos. La aplicación prepara directorios y migraciones antes de construir los controles. Los favoritos y la opción de omitir confirmación de cierre siguen siendo datos nativos independientes del perfil de flags.

## Notificaciones

`SetNotificationsEnabled(false)` silencia `Notify`, `Info`, `Success`, `Warning` y `Error`; los envíos silenciados devuelven `nil`. No descarta notificaciones que ya estaban visibles. La aplicación decide cuándo avisar y qué textos mostrar.

## Localización y títulos

`SetLocalization(provider)` registra los catálogos nativos `ui` en el proveedor compartido y observa su idioma. El proveedor define `registerNamespace`, `translate`, `getLanguage` y `subscribe`. Los métodos de registro y suscripción devuelven funciones de limpieza. La conexión se libera al cerrar.

`SetLocalizer(function(key, fallback, values) ... end)` conserva el contrato anterior y sustituye el proveedor conectado. `Localize(key, fallback, values)` resuelve claves nativas; `Translate(key, values, fallback)` admite claves completas del producto y la biblioteca. Los callbacks se protegen con `pcall`.

`TitleKey` y otras opciones declarativas conservan el vínculo con el catálogo. `Message(key, fallback, values)` genera descriptores para campos de texto compatibles. Los textos, tooltips, índice y resultados de búsqueda y paneles abiertos se actualizan sin cambiar valores. `BindLocalization(owner, callback)` permite enlazar metadatos adicionales; la destrucción del owner o de la biblioteca cancela el vínculo.

`TitleCase = false` conserva el texto escrito. Las claves declarativas conservan la capitalización del catálogo. Los nombres visibles de temas se traducen y sus IDs permanecen estables. El contrato completo, campos admitidos y límites están en [localización](localization.md).

## Búsqueda y navegación desde `.17`

`SearchWidth` define el ancho expandido deseado; la biblioteca lo limita al espacio disponible de cabecera y lo recalcula al cambiar tamaño o sidebar. `FocusSearch()` y `/` conservan el acceso por teclado; toque o clic sobre la lupa también enfoca. Colapsado no muestra texto ni placeholder. Las búsquedas comparan mayúsculas español/inglés, conservando acentos y resaltado original.

`tab:SetTitle(title)` actualiza navegación, cabecera activa y etiqueta de subpestaña, incluso con el sidebar colapsado. `AddSubTab({ TitleKey = ... })` conserva el vínculo de traducción y recalcula anchos e insignias. `AddTab({ MainNameKey = ..., MainNameValues = ... })` localiza la vista principal de la tira; `MainName` conserva el respaldo literal y, si se omite, se utiliza Principal/Main. API 4 permanece vigente.

## Controles

`AddButtonGroup({ Title, Values, Default, Flag, Icon, Callback })` ofrece opciones en una fila. `Values` admite textos o `{ Title, Value }`. El handle expone `Set(value, silent)`, `Get`, `SetTitle` y `SetVisible`. `Icon` utiliza el catálogo de iconos. Los toggles exponen también `SetVisible`; un toggle oculto queda fuera de la búsqueda.

`AddKeybind` acepta `Required`, `KeyboardOnly`, `ShowInList`, `ListeningText`, `ChangedCallback`, `MenuKey` y `KeepInsert`. Con `MenuKey = true` administra la tecla de menú. `KeepInsert = false` utiliza solo la tecla elegida; si se omite, conserva Insert como acceso adicional. `SetMenuKey(key, keepInsert)` ofrece el mismo comportamiento.

## Visibilidad condicional

Desde `1.3.5-valhalla.5`, `VisibleWhen = "example.enabled"` muestra una fila cuando esa flag vale `true`. La forma `{ Flag = "example.mode", Equals = "Advanced" }` permite comparar otro valor; `Equals = false` también es válido. Sin `Equals`, se compara con `true`.

```lua
section:AddToggle({ Title = "Indicator", Flag = "example.enabled", Default = true })
section:AddToggle({
    Title = "FPS",
    Flag = "example.fps",
    Default = true,
    VisibleWhen = "example.enabled",
})
```

Disponible en toggles, sliders, rangos, entradas numéricas, dropdowns, multiselects, textboxes, keybinds, ambos selectores de color, barras de progreso y grupos de botones. Desde .37 también se aplica a secciones, InfoGrid, ChoiceCards y PriorityList; las pestañas conservan su navegación independiente. En toggles y grupos de botones, `SetVisible(false)` mantiene la fila oculta aunque se cumpla la condición; `SetVisible(true)` vuelve a respetar la condición.

Las condiciones se actualizan al construir controles, usar sus setters, aplicar perfiles o llamar `NextUI:SetFlag(flag, value)`, incluso con setters silenciosos. `SetFlag` actualiza el estado y emite `FlagChanged` si cambia el valor; no ejecuta setters ni callbacks del control asociado. Para modificar ese control, usa `NextUI.Options[flag]:Set(value)`. Escribir directamente en `NextUI.Flags` no emite eventos.

Una fila oculta no aparece en la búsqueda. Su valor sigue registrado y se exporta normalmente; ocultarla no equivale a desactivarla. Los observadores se liberan al destruir la fila.

## Identidad del ejecutor

`NextUI:GetExecutorInfo(refresh)` devuelve una copia de `{ name, version }`; ambos campos pueden faltar. Prueba `identifyexecutor` y después `getexecutorname`, aceptando una tupla nombre/versión o una tabla con `Name`/`Version` o `name`/`version`. Si falta la versión, consulta `getexecutorversion`. Las llamadas están protegidas; las cadenas se normalizan y limitan a 32 caracteres de nombre y 20 de versión, respetando UTF-8.

El resultado se almacena en caché. `GetExecutorInfo(true)` fuerza una nueva detección. Si el entorno no publica estas APIs, devuelve una tabla vacía; la biblioteca no inventa nombre ni versión.

`watermark:AddExecutor({ Name, UnknownText })` agrega un elemento nativo con nombre y versión disponibles. Las opciones son opcionales. También se admite `CreateWatermark({ Items = { "FPS", "Ping", "Executor" } })`; los elementos predeterminados siguen siendo FPS y ping.

El elemento ofrece los métodos normales del indicador, incluidos `SetVisible` y `Remove`. Resuelve las claves de localización `executor` y `executorUnknown`, con respaldos `Executor` y `Not detected`; `RefreshLocalization()` actualiza ambos textos inmediatamente. `Name` y `UnknownText` permiten fijar textos propios. Retirar el elemento o destruir el indicador libera su suscripción.

`watermark:AddTime()` presenta hora local en formato `%H:%M:%S`. Desde `.13`, acepta `{ Format = "%H:%M" }` para omitir segundos; conserva el handle estándar, el refresco compartido y API 4. `Items = { "FPS", "Ping", "Executor", "Time" }` usa el formato predeterminado. La aplicación elige el orden, formato y visibilidad; la biblioteca no guarda esas preferencias por su cuenta.

Desde `.16`, `AddTime({ Format = "%H:%M", Name = message })` acepta una etiqueta literal o un descriptor Message localizado. Omitir Name conserva el reloj sin etiqueta; false también la omite. La actualización de idioma usa los vínculos del elemento genérico del indicador.

## Adaptación de la ventana principal

`CreateWindow` acepta `Responsive` (predeterminado `true`) y `SafeMargin` (predeterminado `12`). Respeta los insets de Roblox, limita el arrastre, ajusta la ventana al viewport mediante una escala exterior y conserva las animaciones interiores. En ventanas estrechas inicia la barra lateral colapsada y presenta las tarjetas por orden de creación en una columna.

`MobileButton = "Auto"` conserva el comportamiento original: aparece en dispositivos táctiles sin teclado. No se cambia la paleta de colores de los temas. Las ventanas auxiliares y overlays conservan sus opciones originales de tamaño y posición.

`Resizable = false` elimina el control de redimensionado. Desde `.15`, también mantiene el máximo de `Size` que cabe en el área segura cuando cambia resolución u orientación, y recupera ese máximo al volver a una pantalla mayor. Por ejemplo, `Size = Vector2.new(820, 520)` conserva ese límite sin permitir que el usuario cambie dimensiones. La adaptación a pantallas pequeñas permanece activa. Las ventanas redimensionables conservan su comportamiento anterior.

## Correcciones de la release 1.3.5-valhalla.3

`ExportConfig` conserva todos los valores de getters múltiples, incluidos los rangos. `ApplyConfig` comprueba tipos y reporta también errores de callbacks; rechaza aplicaciones recursivas. Los keybinds con `KeyboardOnly` o `MenuKey` rechazan teclas de ratón incluso al cargar un perfil.

Las opciones registradas cuyo valor sea `nil` usan `{ __t = "Nil" }` en el JSON. Al aplicar ese valor se elimina la asignación; esto permite guardar y restaurar atajos opcionales sin revivir una tecla antigua.

`Destroy()` devuelve `success, failures`. Libera cada recurso de forma independiente; si falla uno, permite reintentar y emite `Destroying` una sola vez. Un fallo del cierre anterior impide que una nueva instancia de la biblioteca lo sustituya.

`RefreshLocalization()` emite `LocalizationChanged` y actualiza buscador y lista de atajos. La aplicación lo llama cuando cambia su idioma. `Window:OpenStyleSettings()` y `Window:OpenFavorites()` abren los paneles nativos mediante métodos públicos sin añadir botones de cabecera.

## Presentación desde 1.3.5-valhalla.7

`CreateWindow` acepta `Version`, `Logo`, `Intro` y `Background`. La versión se oculta al colapsar la barra; la cabecera central deja de mostrar breadcrumbs. Las opciones completas y los contratos de animación están en [presentación de ventanas](branding.md). La entrega `.7` conservó API 2; desde `.9` se exige API 3.

Desde `1.3.5-valhalla.8`, `FooterAlignment` (`Left`, `Center`, `Right`) y `FooterPadding` (píxeles no negativos) controlan el pie de ventana. Los valores predeterminados son `Center` y `0`. El texto conserva las opciones reactivas `SubTitleKey` y `SubTitleValues`. La biblioteca no incorpora créditos ni eslóganes de producto.

Desde `.14`, `FooterExecutor = true` presenta nombre y versión a la derecha del pie. `window:SetFooterExecutorVisible(boolean)` cambia su visibilidad y redistribuye el espacio sin recrear la ventana. El valor inicial es false. Los textos comparten centrado vertical en el área situada bajo el divisor de un píxel; el ejecutor reserva hasta la mitad del espacio útil, con margen simétrico y truncamiento. Reacciona al idioma y al ancho. La aplicación decide si guarda esa preferencia. API 4 se conserva.

Desde `1.3.5-valhalla.10`, la cabecera muestra el título de la pestaña o subpestaña activa. `TitleKey` y `tab:SetTitle(text)` también actualizan ese título. Desplazar el contenido o colapsar secciones no lo cambia ni añade otros títulos. La geometría reserva espacio para los controles y el buscador. API 3 se mantiene; no hay un método adicional que la aplicación deba invocar.

Desde `1.3.5-valhalla.11`, `AddInfoGrid` presenta imágenes y datos explícitos mediante tarjetas responsive. Expone `Set`, `SetValues`, `SetImage`, `Destroy` y `Gui`. No obtiene datos de jugadores ni juegos, y no registra valores en perfiles. Consulta [el contrato de la cuadrícula](info-grid.md). API 3 se mantiene.

## Ancho de navegación

CreateWindow acepta TabWidth (predeterminado 200 píxeles) y CollapsedWidth (predeterminado 60). Estas opciones ya existían antes de `.18`; no son una API nueva. Para ampliar la barra sin reducir el contenido en escritorio, el consumidor incrementa Size.X y TabWidth en la misma medida. Por ejemplo, Size=Vector2.new(880,520) y TabWidth=260 conservan los 619 píxeles del contenedor de contenido de la configuración anterior 820/200, incluido el divisor de un píxel. Responsive sigue ajustando la ventana al espacio disponible y la inicia colapsada por debajo de 640 unidades lógicas. En una pantalla que no permita el ancho solicitado, el tamaño disponible limita la disposición.

## Cuadrículas sin imagen desde 1.3.5-valhalla.19

`AddInfoGrid({ ShowImage = false, Fields = ... })` construye únicamente tarjetas de datos, sin ImageCard, reserva ni trabajo de carga de imagen. `SetImage` devuelve false en esta variante. Las funciones Set, SetValues, localización, temas y cierre conservan su contrato. Un campo ocupa todo el ancho; con varios campos hay dos columnas desde 308 píxeles disponibles y una debajo. Omitir ShowImage conserva la variante con imagen. API 4 se mantiene; no hay datos del juego ni flags implícitos.

## Filas de interruptores en .22

AddToggleRow({ Name, VisibleWhen, Items }) distribuye los Items en columnas iguales, en el orden declarado y con 8 píxeles entre columnas. Cada Item utiliza AddToggle nativo y conserva Flag, Default, Callback, Style, TitleKey e Icon. La fila comparte una única regla VisibleWhen; los Items no deben declarar reglas individuales. El resultado expone Gui, Controls en el mismo orden y SetVisible. La visibilidad manual se combina con la regla compartida y también excluye los controles ocultos de la búsqueda. Ocultar no modifica valores ni flags.

Los títulos se envuelven dentro de filas de 58 píxeles, sin puntos suspensivos, conservando dos columnas para dos Items en PC y móvil. AddToggle acepta Icon opcional de 16 píxeles y WrapTitle=true, además de exponer Gui. Omitir esas opciones conserva las dimensiones existentes. La fila no registra una flag adicional ni conoce módulos del consumidor. La limpieza de las reglas se realiza al destruir sus instancias. Es una extensión aditiva de API 4.

## CDN fijado por commit para .22

La release v1.3.5-valhalla.22 corresponde al commit f088ecfa4ecc0714df9114528a7d05c8c80a6a98. El consumidor usa [el bundle de ese commit](https://cdn.jsdelivr.net/gh/guaraniux/valhalla-nextui@f088ecfa4ecc0714df9114528a7d05c8c80a6a98/dist/nextui.lua), verificado con HTTP 200 y hash idéntico a dist/nextui.lua. La ruta CDN por etiqueta devolvió 404 durante la entrega pese a que GitHub ya publicaba el archivo. Se mantiene la etiqueta inmutable y se fija la dependencia al commit completo; la versión interna continúa siendo .22 y API 4. Una actualización posterior de esta documentación no modifica los bytes de ese commit ni de la release.

## Tarjetas de interruptores en .23

AddToggleRow({ Cards = true, VisibleWhen, Items }) conserva la API de .22 y presenta cada columna con el mismo formato de InfoGrid. La insignia tiene 32×32 píxeles y su icono 16; el título usa 11 y el switch nativo ocupa el área del valor, debajo del título. Las columnas mantienen separación de 8 píxeles y comparten el alto necesario para el texto, desde 58 píxeles. Cards omitido conserva la fila simple. No se añaden etiquetas de estado ni flags nuevas.

## Tipografía y centrado de las tarjetas en .24

Cards=true hereda el título nativo de Toggle, con fuente del tema y tamaño de 13 píxeles. Se elimina la reducción a 11 de .23. Título, insignia y switch se alinean al centro vertical de la tarjeta. El switch queda a la derecha, a 10 píxeles del borde; el título reserva su ancho y un espacio adicional de 10 píxeles para evitar solapamiento. El alto se adapta a las líneas del título con un mínimo de 58 píxeles. La superficie InfoCard y el espaciado entre columnas permanecen iguales; no se modifica el tamaño de las etiquetas de estadísticas.

## Controles localizados en .25

AddToggle y AddToggleRow aceptan BadgeKey/BadgeValues. Cards=true centra título nativo e insignia como bloque y alinea la instancia del interruptor a 10 píxeles del borde derecho. AddDropdown acepta ValueLabels = { [id] = textoOMessage }; SetValueLabels actualiza etiquetas sin cambiar selección ni flags. La búsqueda acepta etiqueta o ID; la selección múltiple conserva IDs. Label:Set admite Message y conserva un solo vínculo reactivo. API 4 se mantiene.

## Etiquetas simples y margen nativo en .26

AddToggleRow({ Cards = true, Items = { { CaptionKey = "app.role", TitleKey = "app.action", Style = "Switch", Flag = "example.action" } } }) muestra Caption como etiqueta simple arriba de Title, sin insignia. Se admiten Caption, CaptionKey y CaptionValues. Se comparten los 11/13 píxeles base y la colocación de InfoGrid; TextScale se respeta. El switch conserva la separación horizontal de Factory.right, actualmente 4 píxeles, igual a los interruptores normales. La superficie, icono y visibilidad condicional conservan sus contratos. Badge/BadgeKey siguen disponibles para insignias explícitas; son una alternativa visual a Caption. API 4 se mantiene.

## Selección visual desde 1.3.5-valhalla.27

AddDropdown admite Style="Cards" para selección única, ValueImages={[id]=fuente} y PlaceholderIcon. Conserva Values, ValueLabels, Flag, Default, Search, Set/Get/Refresh/SetValueLabels, SetLocked e IsLocked. SetValueImages actualiza fuentes y cierra una galería abierta. Gui identifica el control propietario en ambas variantes. El estilo de tarjetas no admite Multi=true. El contrato completo está en [dropdown-cards.md](dropdown-cards.md). La biblioteca no obtiene imágenes, precios ni reglas del juego por su cuenta. API 4 se mantiene.

En `.28`, Style="Cards" conserva el trazo completo y los márgenes compartidos de tarjetas. No cambia la API pública ni el estilo tradicional; los detalles de geometría están en dropdown-cards.md.


## Listas de selección en .30

AddChoiceCards({Items, Flag, Default, Callback, PlaceholderIcon}) selecciona un ID. AddPriorityList admite las mismas opciones y conserva {order={id,...}, excluded={[id]=true}}. Items usa Id único, Title/TitleKey/TitleValues, Image y Details/DetailsKey/DetailsValues; ChoiceCards también respeta Locked por elemento. SetItems actualiza metadatos sin borrar preferencias. Set/Get, SetLocked/IsLocked, Gui y Destroy siguen el contrato nativo. Aplicar perfiles actualiza flags sin ejecutar estos callbacks; Set(value,true) también es silencioso. Los controles desconocen juegos, votación o compras. Consulta [selection-lists.md](selection-lists.md). API 4 se mantiene.


## Ventanas auxiliares y listas compactas en .31

AddWindow({Overlay=true}) requiere una ventana principal creada y adjunta su panel a la superficie de esa ventana con un orden superior. Ocultar el marco principal no oculta el panel. Sin Overlay se conserva la superficie auxiliar anterior. AddWindow({Resizable=false,FitViewport=true,Width=336,Height=352}) ajusta tamaño y posición al viewport con margen de 12 px, desplaza el cuerpo si hace falta y recupera el tamaño configurado al crecer la pantalla. SetSize cambia ese máximo; SetPosition y arrastre respetan los límites. Omitir FitViewport conserva el comportamiento anterior.

AddChoiceCards y AddPriorityList admiten Compact=true para filas de 48 px y miniaturas de 32, en una columna. Las APIs de valor y ciclo de vida se conservan. La biblioteca no decide cuándo mostrar un panel ni qué acciones producen sus controles; el consumidor mantiene esa política. API 4 permanece vigente.


## Tarjetas Tiles y columnas en .32

AddChoiceCards admite Layout="Tiles" para miniatura superior y textos debajo, con alto adaptativo mínimo de 136 px. Columns fija entre 1 y 6 columnas, limitado a la cantidad de opciones visibles; sin esta opción se conserva el cálculo responsive. Las filas normales y Compact mantienen sus valores anteriores por defecto. PriorityList continúa vertical. La biblioteca decide geometría y truncado; el consumidor decide datos, selección y política. API 4 permanece vigente.


## Miniaturas fluidas y altura automática en .33

AddChoiceCards({Layout="Tiles",ImageAspectRatio=16/9,...}) ajusta la imagen al ancho interior y calcula su alto con esa relación. El valor debe ser positivo y finito. Se aplica recorte proporcional; al omitirlo se conservan imagen de 48 px y ajuste completo. Columns, valores, flags y bloqueos no cambian.

AddWindow({Resizable=false,AutoHeight=true,FitViewport=true,...}) observa el alto nativo de Stack y ajusta la ventana al contenido: cabecera de 40 px, margen superior de 12 y Stack con su espaciado y relleno inferior de 16. El mínimo es 90 px. Crece y se reduce con el contenido; FitViewport impone el límite de pantalla con margen de 12 y permite scroll si hace falta. AutoHeight se aplica solo a ventanas no redimensionables; sin esa opción se conserva el alto configurado. SetSize conserva el ancho solicitado, pero la altura automática vuelve a seguir el contenido. API 4 se mantiene.


## Columnas y presentación de tarjetas en .34

AddInfoGrid({Columns=1,Fields=...}) apila únicamente los campos de datos junto a la imagen. Columns acepta 1/2; el valor 2 conserva el ajuste responsive. AddChoiceCards y AddPriorityList admiten ReadOnly=true para impedir interacción sin atenuar todo el control. Los elementos pueden declarar Highlighted=true y Dimmed=true de forma independiente; Highlighted se aplica al borde de ChoiceCards y no cambia su selección. No son flags ni datos de negocio. API 4 permanece.


## Columnas y selección visual en .45

AddColumns({ Name, Columns=2, Gap=8, Spacing=6, VisibleWhen }) devuelve Gui, Columns y SetVisible. Cada entrada de Columns es un contenedor con los constructores nativos AddToggle, AddNumberInput, AddChoiceCards y los demás. Las columnas son transparentes, de igual ancho y alineadas arriba; el alto del conjunto sigue la columna más alta mediante AutomaticSize y se redondea hacia arriba para evitar recortes. Se admiten de una a seis columnas. Destroy libera observadores propios; no se crea un bucle de renderizado.

AddButtonGroup({ SelectionWhen="feature.enabled", ... }) conserva el valor de Get, la flag y el callback aunque no lo resalte mientras esa flag sea distinta de true. Los botones siguen disponibles. Omitir SelectionWhen conserva el comportamiento anterior. Gui identifica el contenedor del selector.

AddToggleRow({ Cards=false, Items={ { Card=true, Icon="user", ... } } }) presenta el formato de icono y switch de tarjeta dentro de una columna transparente. Caption sigue disponible arriba del texto de acción. Cards=true conserva las superficies anteriores. NumberInput.Gui expone la fila propietaria para composición e inspección.


En .46, SelectionWhen también se respeta al entrar y salir con el cursor. Una opción almacenada conserva color inactivo mientras la flag sea falsa; no se modifica el valor ni el callback.


## Texto dinámico de footer en .47

window:SetFooterStatus(value) acepta texto, Message o nil. La biblioteca presenta un TextLabel sin icono, a la izquierda del ejecutor, y reserva un espacio independiente del crédito. No conoce servicios de presencia ni consulta datos. Nil oculta el texto y devuelve su ancho. Las tres zonas comparten el centro vertical y conservan FooterPadding y doce píxeles de separación. Los textos se limitan proporcionalmente y se truncan antes de solaparse. El perfil no contiene este dato efímero.

El footer posee un único enlace de localización y un observador de tamaño por ventana. Cambiar el valor no agrega listeners ni tareas. El cierre de la ventana libera sus recursos. Sin este espacio adicional, se conserva la geometría anterior del ejecutor y del crédito.
