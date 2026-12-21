# Valhalla NextUI

## Versión actual .47 / API 4

.47 incorpora SetFooterStatus para texto dinámico explícito, sin icono y con espacio propio entre crédito y ejecutor. Mantiene el centrado vertical, los márgenes y la localización sin solapamientos en anchos reducidos. Añade exclusivamente keyframes y cloud-data-connection; clock ya estaba registrado. El catálogo contiene 50 iconos y conserva los hashes de los 48 anteriores. Las 26 suites locales pasan.

AddColumns compone controles nativos distintos en columnas transparentes con separación de ocho y altura compartida. AddButtonGroup acepta SelectionWhen para ocultar su selección visual mientras una flag sea falsa, conservando el valor y la posibilidad de pulsar otro botón. ToggleRow permite Card=true por elemento con Cards=false para mantener icono, etiqueta y switch sin superficie exterior. NumberInput expone Gui como los demás controles. No cambian temas ni contratos existentes.

Las 26 suites locales comprueban regresiones, columnas mixtas PC/móvil, altura, selección condicionada y el formato de iconos sin tarjetas. En la simulación se publica explícitamente el resultado de AutomaticSize; la prueba visual real queda en manos del consumidor. La biblioteca no conoce métodos de recolección, roles ni reglas de juego.


Fork de NextUI basado en `1.3.5`. Versión propia `1.3.5-valhalla.47`, contrato público `ApiVersion = 4`.

Este repositorio es la única fuente editable de la biblioteca. Contiene UI, iconos, NextNotify, herramientas y pruebas de contratos.

## Responsabilidades

La biblioteca administra controles, dependencias de visibilidad, ventanas, temas, Glass, comportamiento táctil, detección del ejecutor, traducciones internas mediante un traductor inyectado y limpieza de sus recursos. Expone valores genéricos para que cada aplicación pueda persistirlos. Los textos de producto, selección de indicadores, políticas, rutas, migraciones y ciclo de vida del hub pertenecen a la aplicación.

## Estructura

```text
source/
  nextui.lua              # Punto de entrada y composición
  appearance/             # Tema, Glass, desenfoque y preferencias
  assets/                 # Carga de imágenes
  controls/               # Un constructor por control y herramientas comunes
  core/                   # Servicios, metadatos, instancia, composición y cierre
  input/                  # Conexiones, puntero y teclas
  localization/           # Proveedor compartido y vínculos reactivos
  locales/                # Catálogos nativos español e inglés
  notifications/          # API de notificaciones y NextNotify
  overlays/               # Watermark y lista de atajos
  persistence/            # Serialización, archivos opcionales y datos nativos
  rendering/              # Primitivas visuales, insignias, tooltips y feedback
  runtime/                # Detección de identidad del ejecutor
  state/                  # Cambios de flags y dependencias de visibilidad
  text/                   # Medición y capitalización
  windows/                # Composición y componentes de ventanas
    navigation/           # Categorías, pestañas y secciones
    popups/               # Host, temas, estilos y favoritos
tests/Branding.luau
tests/Contract.luau
tests/Footer.luau
tests/FixedWindow.luau
tests/HeaderTitle.luau
tests/InfoGrid.luau
tests/ImageFallback.luau
tests/Icons.luau
tests/Localization.luau
tests/NativeFeatures.luau
tests/NavigationLocalization.luau
tests/Search.luau
tests/SearchText.luau
tests/UserData.luau
tests/WindowComposition.luau
tools/build.py
dist/nextui.lua
```

Los instaladores internos reciben un contexto con dependencias explícitas. Los controles reciben además el contexto de su contenedor. Todo se empaqueta en un solo archivo; el ejecutor no necesita `require` de archivos externos.

## Compilación y verificación

```powershell
python tools/build.py
python tools/check.py
```

Las pruebas inician el bundle real con servicios simulados y comprueban contratos y composición de ventanas. La composición se compara con la referencia `.17`, revisada contra `.16`: se comprobaron doce cambios de tamaño en seis escenarios, limitados al campo de búsqueda y al espacio de su cabecera en móvil. Comprueba geometrías PC/móvil, controles, pestañas, estilos, favoritos y cierre. La introducción conserva una traza de animación de `.6`. La disposición y los gestos deben revisarse también en Roblox real.

## CDN versionado

```text
https://cdn.jsdelivr.net/gh/guaraniux/valhalla-nextui@v1.3.5-valhalla.25/dist/nextui.lua
```

Cada cambio publicado usa una etiqueta nueva. La aplicación fija la URL y valida `ApiVersion` antes de crear la interfaz. La biblioteca no descarga código remoto: incluye NextNotify e iconos; solo descarga imágenes externas cuando se solicitan.

Consulta [la API propia](docs/api.md), [el proceso de release](docs/releases.md) y [los cambios](CHANGELOG.md). La documentación original está en [diser.me/nextui](https://diser.me/nextui/) y anuncia `1.3.4`; este fork parte de la fuente `1.3.5`.

La distribución de responsabilidades y los contratos internos de composición están en [arquitectura](docs/architecture.md). La versión propia se centraliza en `source/core/Metadata.lua`; el encabezado original conserva su atribución.

## Convenciones

Los módulos usan PascalCase, los directorios minúsculas y kebab-case y la entrada conserva `nextui.lua`. Las APIs de NextUI/Roblox y los identificadores heredados conservan sus nombres. El código propio usa camelCase; Python usa snake_case. Comentarios nuevos en español con `Propósito:` y `Nota:`. EditorConfig y StyLua 2.6.0 fijan cuatro espacios y LF. Ejecuta `stylua --check source tests` para comprobar el formato.

La auditoría verifica regresiones de perfiles, rangos, validación de teclas y cierre recuperable. Las pruebas usan servicios simulados; queda pendiente la comprobación visual en un ejecutor PC y móvil.

La localización utiliza un proveedor compartido y catálogos propios de la biblioteca. Consulta [el contrato de traducciones](docs/localization.md) para claves declarativas, parámetros, paneles abiertos y limpieza.

Las opciones `Version`, `Logo`, `Intro` y `Background` permiten presentar la marca de la aplicación. `FooterAlignment` y `FooterPadding` controlan la alineación y el margen del pie sin cambiar los valores predeterminados. La versión solo aparece con la barra expandida y la cabecera central muestra el título activo sin añadir secciones al hacer scroll. Consulta [presentación de ventanas](docs/branding.md).

Desde `.9` (API 3), no hay tarjeta lateral de usuario, `Watermark:AddPlayer` ni identidad automática en variables de ventanas auxiliares. La aplicación aporta sus datos mediante controles y variables genéricas. Los perfiles de configuración y los indicadores del ejecutor conservan sus responsabilidades. Consulta la migración en [la API](docs/api.md).

Desde `.11`, `AddInfoGrid` compone una imagen y tarjetas responsive con iconos, etiquetas y valores explícitos. La aplicación sigue siendo responsable de obtener y actualizar sus datos. Consulta [la cuadrícula de información](docs/info-grid.md).

Desde `.13`, las reservas de InfoGrid aparecen únicamente ante una fuente ausente o una carga fallida. Los iconos de datos miden 16 píxeles y las reservas 24. `watermark:AddTime({ Format = "%H:%M" })` permite mostrar hora local de 24 horas; sin opciones conserva `%H:%M:%S`. La selección, el orden y las preferencias de indicadores corresponden a la aplicación.

API 4 reemplaza el catálogo anterior por 34 pictogramas Tabler. El bundle incluye sus PNG verificados y los materializa bajo demanda; la aplicación configura IconsFolder. Las notificaciones utilizan el mismo catálogo. Consulta [iconos y migración](docs/icons.md). Para regenerar fuentes, ejecutar primero `npm ci --prefix tools/icons --ignore-scripts` y `npm run build --prefix tools/icons`.

Desde `.14`, FooterExecutor y SetFooterExecutorVisible presentan identidad nativa a la derecha del footer. Los textos comparten centrado vertical y reserva de espacio; ExecutorText evita duplicar formato. Los servicios de presencia y sus credenciales pertenecen a cada aplicación, que puede presentar sus agregados mediante Watermark:Add.

Desde `.15`, Resizable=false mantiene el máximo de Size que cabe en el área segura, incluso al cambiar orientación o volver a una pantalla mayor. No crea control de resize. La referencia .14 y el comportamiento de ventanas redimensionables se conservan.

Desde `.16`, AddTime acepta Name como etiqueta literal o mensaje localizado, junto con Format. El valor omitido conserva el reloj sin etiqueta. El historial de tamaños originales y de InfoGrid se detalla en docs/icons.md.

Desde `.17`, los títulos sobreviven a cambios de idioma con el sidebar colapsado; las subpestañas actualizan texto, ancho e insignias. El buscador oculta su texto al colapsarse, ajusta su ancho al espacio de cabecera, abre con toque/clic y compara mayúsculas acentuadas del español sin alterar el resaltado. API 4 y esquema de perfiles conservados.

Desde `.18`, el catálogo incluye 38 iconos Tabler verificados. Se añaden magnet, chart-bar, shopping-bag-check y crosshair para consumidores de recolección. La biblioteca conserva geometría, API 4 y referencia de composición `.17`. TabWidth permite configurar el ancho lateral; la aplicación decide las medidas de su ventana.

Desde `.19`, `AddInfoGrid({ ShowImage = false, Fields = ... })` presenta únicamente tarjetas. No reserva ni carga una imagen. Un campo ocupa todo el ancho y varios campos utilizan dos columnas desde 308 píxeles disponibles; debajo se adapta a una. Se mantienen 16 píxeles para iconos de datos, localización y estilos nativos. La opción omitida conserva la composición con imagen. El catálogo mínimo añade gauge y chart-line, para un total de 40 iconos fijados.

Desde `.20`, el catálogo versionado utiliza tractor en lugar de magnet. Se retiran los dos recursos del imán y se incorpora únicamente el tractor de Tabler al mismo commit fijado. El total continúa en 40 iconos. Los consumidores de `.20` utilizan el nombre tractor; la API de resolución y los tamaños de presentación no cambian.

La release .21 añade coins, time-duration-45 y time-duration-60 para las estadísticas del consumidor y retira gauge y chart-line sin uso. El catálogo contiene 41 recursos. AddInfoGrid conserva su implementación y distribuye los campos según el orden declarado por la aplicación.

La release .22 incorpora AddToggleRow: compone interruptores nativos en columnas, con visibilidad y búsqueda condicionadas por una flag compartida. AddToggle admite Icon y WrapTitle; sus valores predeterminados conservan la presentación anterior. Se añaden slice y shield y se retira crosshair sin consumidores, quedando 42 recursos. API 4 se conserva.

La release .23 añade Cards=true a AddToggleRow. InfoGrid y las columnas de controles comparten rendering/InfoCard para su superficie e insignia. El interruptor conserva su implementación nativa; rendering/ToggleCard distribuye título e interruptor dentro de ese formato. API 4, catálogo de 42 iconos y variante de fila simple se conservan.

Referencia histórica de .22: https://cdn.jsdelivr.net/gh/guaraniux/valhalla-nextui@f088ecfa4ecc0714df9114528a7d05c8c80a6a98/dist/nextui.lua . La release vigente de las tarjetas es .23.

La release .24 devuelve a los títulos de ToggleCard la fuente y el tamaño nativos de 13 píxeles. Título, insignia y switch quedan centrados verticalmente; el switch se ubica a la derecha y su espacio se reserva al medir el texto. Se mantienen las superficies de tarjeta, los valores de las opciones y los tamaños de las estadísticas.

Desde .26, las tarjetas de interruptores admiten CaptionKey para una etiqueta simple sobre la acción, con la tipografía y distribución compartidas de InfoGrid. El margen del switch se hereda del control nativo, sin un valor distinto por tarjeta. BadgeKey continúa disponible para insignias explícitas. API 4 y catálogo de 45 iconos se conservan.

Desde `.27`, `AddDropdown({ Style = "Cards", ValueImages = ... })` muestra una selección compacta con miniatura y galería responsive. Conserva IDs, flags, filtros, traducciones y bloqueos nativos; `SetValueImages` actualiza las fuentes. Las imágenes y reglas de selección del consumidor son explícitas. Consulta [el contrato de tarjetas](docs/dropdown-cards.md). API 4 y 45 iconos sin cambios.

Desde `.28`, el selector visual conserva el trazo completo y usa los márgenes y centrado de las tarjetas existentes. La galería reserva un píxel para el borde, con margen y separación de ocho; miniatura y texto usan diez. InfoCard.placeText comparte el centrado de etiqueta/valor, con un desplazamiento interno opcional. La paleta y API 4 permanecen.

Desde `.29`, la galería calcula su ancho según el thumb nativo y distribuye píxeles enteros entre columnas, conservando un píxel lógico de separación sin perder el resto por redondeo. API 4 y comportamiento de selección permanecen.


Desde `.30`, AddChoiceCards y AddPriorityList ofrecen tarjetas inline para seleccionar un ID o editar prioridades y exclusiones. La biblioteca conserva únicamente presentación, imágenes, flags y localización. ScrollGeometry unifica páginas y galerías con contenido a 20 px y barra a 3 px del borde derecho. API 4, 45 iconos y 18 suites; contrato en [selection-lists.md](docs/selection-lists.md).


Desde `.31`, las listas admiten Compact=true: una columna, tarjeta de 48 px y miniatura de 32, con tipografía nativa. AddWindow acepta Overlay=true para una superficie sobre la ventana principal y FitViewport=true para ajustar ventanas fijas al viewport y recuperar su tamaño. Se conservan API 4, 45 iconos y los estilos anteriores; pasan 19 suites.


Desde `.32`, AddChoiceCards admite Layout=Tiles y Columns para miniaturas superiores y tarjetas en una fila explícita. Conserva los estilos anteriores, tokens, imágenes, flags y bloqueos. El alto de las tarjetas se adapta al texto, desde 136 px. API 4, 45 iconos y 20 suites.


Desde `.33`, Tiles admite ImageAspectRatio para ampliar la miniatura al ancho útil con recorte proporcional. AddWindow({Resizable=false,AutoHeight=true}) ajusta su altura al contenido y conserva el límite de FitViewport. Ambas opciones son genéricas y optativas; API 4, 45 iconos y 20 suites se conservan.


Desde `.34`, InfoGrid admite Columns=1 para apilar tarjetas de datos sin cambiar la disposición de la imagen. Las listas admiten ReadOnly para bloquear interacción sin atenuar el contenedor; cada elemento puede usar Highlighted y Dimmed de forma independiente. Son estados visuales genéricos: la biblioteca no conoce inventarios ni decide qué objetos están adquiridos. Se mantienen espacios, tamaños, tipografía, paleta, API 4 y 45 iconos. Pasan 20 suites.
