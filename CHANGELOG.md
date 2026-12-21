# Cambios

## 1.3.5-valhalla.47

- SetFooterStatus(texto/Message/nil): espacio genérico de texto dinámico entre el crédito y el ejecutor, localizado y sin iconos. Nil oculta el espacio y devuelve su ancho.
- Conserva geometría anterior cuando el espacio no se utiliza y evita solapamientos con textos largos en anchos reducidos.
- Añade keyframes y cloud-data-connection desde el commit Tabler fijado. Se reutiliza clock y permanecen idénticos los otros 48 recursos.
- API 4, 50 iconos, 26 suites locales aprobadas.


## 1.3.5-valhalla.46

- Corrige el hover de ButtonGroup con SelectionWhen: una opción guardada no queda resaltada tras pasar el cursor si su selección visual está suprimida.
- Conserva API 4, columnas, controles, paletas y valores guardados. Las 26 suites pasan, incluida la regresión de hover apagado.


## 1.3.5-valhalla.45

- AddColumns: composición genérica de controles arbitrarios en columnas transparentes con alto común y limpieza de observadores.
- ButtonGroup.SelectionWhen: controla únicamente el resaltado, sin perder el valor guardado ni bloquear pulsaciones.
- ToggleRow admite Card por elemento sin requerir una superficie de tarjeta; columnas transparentes sin borde.
- NumberInput expone Gui. API 4, paletas y controles anteriores conservados.
- 26 suites locales aprobadas.


## 1.3.5-valhalla.44

- Añade exclusivamente los iconos Tabler id, man y eye-bolt al catálogo mínimo, que contiene 48 recursos.
- InfoGrid admite Compact para mantener imagen y datos en contenedores independientes, con imagen de 48 píxeles dentro de una tarjeta de 64 y separación de 8.
- SetFieldTitle actualiza etiquetas localizables sin reconstruir tarjetas. Dimmable habilita SetDimmed para atenuar el conjunto mediante CanvasGroup, reservando los bordes.
- Conserva valores predeterminados, temas, perfiles y API 4. Veinticinco suites locales verifican los contratos y el nuevo formato.

## 1.3.5-valhalla.43

- PriorityList admite `Reorderable = false` para conservar exclusiones sin botones de orden manual.
- `SetDisplayOrder(ids)` aplica un orden visual sin modificar el orden guardado ni emitir cambios de perfil.
- `ShowDetails = true` presenta detalles traducibles junto al puesto o a la marca de exclusión.
- Regresiones PC/móvil comprueban orden visual, ausencia de flechas y persistencia independiente. API 4 permanece.

## 1.3.5-valhalla.42

- Dropdown expone `IsOpen()` y el callback opcional `OnClose` para coordinar actualizaciones sin interrumpir la navegación.
- Conserva el comportamiento de los setters existentes; cada aplicación decide qué actualizaciones diferir.

## 1.3.5-valhalla.41

- Corrige el foco nativo huérfano: Roblox puede devolver un TextBox sin padre después de destruir una GUI. Ese foco no bloquea el atajo.
- Conserva la protección del chat y de campos visibles; incluye regresión del caso observado en Madium.

## 1.3.5-valhalla.40

- Libera el foco al ocultar la ventana y permite recuperar el acceso ante un TextBox propio oculto.
- Cancela la captura de teclas al perder foco, ocultar su propietario o destruirlo; conserva el atajo guardado al recrear la UI.
- Las conexiones globales de Keybind y NumberInput terminan con su control; el registro depura conexiones desconectadas.
- Evita repetir animaciones de selección idénticas sin perder el color de los temas.
- Regresión de 1000 cambios de visibilidad, perfil con tecla personalizada y 150 controles temporales. API 4 permanece.

## 1.3.5-valhalla.39

- Normaliza URLs conocidas de assets Roblox al cargador nativo; evita HttpGet sin autenticación para esos IDs.
- Extiende la reserva por miniatura a rbxassetid y URLs reconocidas; conserva descargas HTTP para imágenes externas.
- ResolveIcon comparte esa normalización. No añade iconos ni modifica paletas, contraste, tamaños o geometría.
- Pasan 23 suites, incluida la regresión RobloxImages. API 4 permanece.

## 1.3.5-valhalla.38

- Corrige la pérdida de enlaces de tema, vidrio y búsqueda cuando `gethui()` devuelve un contenedor fuera de `game`.
- Comparte la comprobación de instancias vivas con la lista de teclas y el refresco de ventanas auxiliares.
- Mantiene API 4, iconos, paletas, contraste y geometría originales.
- La nueva regresión recorre los temas con y sin animación en PC y móvil, incluye cambios rápidos, ventanas ocultas, vidrio, teclas, paneles y limpieza.

## 1.3.5-valhalla.37

- Añade Badge por elemento de listas con tono Success y espacio reservado para el texto; actualiza y retira la insignia sin afectar selección.
- Añade VisibleWhen y SetVisible a secciones, InfoGrid y listas; búsqueda y favoritos respetan ancestros ocultos y se actualizan abiertos.
- Oculta contenedores de columnas vacías para evitar huecos; conserva geometría y colores de los controles.
- Mantiene API 4, 45 iconos y tipografía. Pasan 21 suites; el fixture de composición cambia solo la visibilidad de contenedores vacíos.

## 1.3.5-valhalla.36

- Añade DetailsPosition a las listas para situar detalles debajo del nombre cuando el consumidor lo elija.
- Conserva el orden previo por defecto, API 4, 45 iconos, paleta, fuentes y centrado.
- Las 20 suites cubren PC/móvil, selección, perfiles, geometría, temas y cierre.

## 1.3.5-valhalla.35

- Añade ContentSpacing a secciones; el valor predeterminado sigue siendo 6 y conserva los márgenes nativos.
- Añade ValueDetails y SetValueDetails a Dropdown Cards para detalles por ID en la selección y la galería.
- SelectionCard centra título, nombre y detalle mediante la tipografía y medición compartidas.
- Mantiene API 4, los 45 iconos y la paleta. Las 20 suites cubren PC/móvil, idiomas, perfiles, geometría y cierre.

## 1.3.5-valhalla.34

- Añade Columns=1/2 a InfoGrid como límite de columnas; conserva distribución responsive e imagen por defecto.
- Añade ReadOnly a listas para impedir cambios manuales sin la capa de bloqueo del contenedor.
- Highlighted resalta varios elementos sin seleccionarlos; Dimmed atenúa solo la tarjeta indicada.
- Mantiene paleta, tipografía, espacios nativos y comportamiento al omitir las opciones. API 4, 45 iconos y 20 suites.

## 1.3.5-valhalla.33

- Añade ImageAspectRatio a Tiles: miniatura al ancho interior, recorte proporcional y alto de fila adaptado.
- Añade AutoHeight a ventanas fijas: altura del contenido con márgenes nativos, crecimiento y reducción; FitViewport limita el tamaño y conserva el scroll.
- Mantiene los estilos anteriores al omitir las opciones, API 4 y 45 iconos. Pasan 20 suites; el ajuste de altura también se verificó con el módulo real y GUI nativa aislada.

## 1.3.5-valhalla.32

- Añade Layout=Tiles a AddChoiceCards con imagen superior y textos limitados a dos líneas.
- Columns permite fijar entre una y seis columnas en las tarjetas de selección; se conserva la distribución responsive al omitirlo.
- Las filas Tiles adaptan su altura al texto desde 136 px; miniaturas de 48, tipografía y superficies nativas sin cambios.
- Conserva estilos normales/compactos, API 4 y 45 iconos. Pasan 20 suites, incluidas tres tarjetas horizontales en PC/móvil.

## 1.3.5-valhalla.31

- Añade Compact=true a ChoiceCards/PriorityList: una columna, tarjetas de 48 px, imágenes de 32 y texto nativo sin desbordar.
- AddWindow admite Overlay=true sobre la superficie principal y FitViewport=true para ajustar tamaño/posición de ventanas fijas con margen de 12 px y recuperar el máximo configurado.
- Las ventanas auxiliares conservan controles, temas, imágenes, localización, arrastre y cierre nativos. La ventana principal puede ocultarse sin ocultar el panel.
- Conserva API 4, 45 iconos, paleta y comportamiento anterior cuando se omiten las opciones. Pasan 19 suites.

## 1.3.5-valhalla.30

- Añade AddChoiceCards y AddPriorityList con tarjetas compartidas, selección por ID, prioridades, exclusiones, perfil y textos reactivos.
- Los callbacks de estas listas no se ejecutan al aplicar perfiles; sus flags sí se actualizan. SetItems conserva las preferencias y los IDs guardados.
- Centraliza ScrollGeometry: contenido a 20 px a izquierda/derecha y barra a 3 px del borde derecho, igual a las páginas principales. La galería desplaza una superficie de ancho completo y conserva columnas enteras.
- Conserva selector tradicional, API 4, 45 iconos y tokens de apariencia. Pasan 18 suites de biblioteca.

## 1.3.5-valhalla.29

- Ajusta la distancia entre tarjetas de galería y scroll al ancho/desplazamiento real del thumb nativo.
- Distribuye anchos enteros y asigna el resto a la última columna; evita perder píxeles y dejar margen sobrante.
- Regresión de instancias y escala: un píxel lógico entre tarjeta y thumb, PC/móvil. Medición nativa con el cálculo aplicado temporalmente: de tres a uno, sin cambiar flags.
- 17 suites de biblioteca; conserva API 4, tipografía, bordes, temas, selección e iconos 45.


## 1.3.5-valhalla.28

- Corrige el recorte del trazo de SelectionCard por la fila del dropdown y reserva un píxel dentro del scroll de la galería.
- Unifica margen/separación de la galería en ocho y margen/separación de miniatura/texto en diez. Retira bordes rectangulares de imagen no usados por el diseño.
- Reutiliza InfoCard.placeText para el centrado vertical de etiqueta y valor; conserva tipografías, radios, colores, contraste y comportamiento tradicional.
- 17 suites, con regresión que falla en .27 y pasa en .28, PC/móvil, doce temas, límites, perfiles, imágenes y cierre. API 4 e iconos 45 sin cambios. Revisión visual real pendiente del consumidor.


## 1.3.5-valhalla.27

- Añade Style="Cards", ValueImages, PlaceholderIcon y SetValueImages al dropdown de selección única. Expone Gui también para la variante tradicional.
- Tarjeta compacta con miniatura de 48 píxeles y galería de una/dos columnas, búsqueda, borde de selección y límites de ventana.
- SelectionCard comparte InfoCard e ImageFallback: reserva exclusiva, cargas anteriores descartadas y observadores liberados al cerrar.
- Conserva flags por ID, localización, temas y bloqueo; un botón de un popup cerrado no cambia la selección. El cierre del propietario elimina popups y registros de apertura.
- 17 suites, incluyendo PC/móvil, doce temas, filtros, imagen, perfiles, límites y cierre. API 4 y 45 iconos sin cambios. La revisión visual en Roblox real queda pendiente del consumidor.


## 1.3.5-valhalla.26

- Añade Caption/CaptionKey/CaptionValues a tarjetas: etiqueta simple encima de la acción, con el formato de InfoGrid.
- Comparte etiqueta, medición y distribución de texto mediante InfoCard; conserva la escala nativa y los tonos originales.
- Hereda el margen X del interruptor normal: 4 píxeles, eliminando el valor particular de 10. Mantiene centrado vertical, visibilidad y perfiles.
- Conserva API 4, catálogo de 45 iconos y soporte genérico de insignias explícitas.

## 1.3.5-valhalla.25

- Corrige el margen real de tarjetas: Switch y Checkbox exponen su instancia como segundo resultado interno; ToggleCard distribuye el control visible a 10 píxeles y lo centra al envolver texto.
- Añade BadgeKey/BadgeValues y un bloque centrado de título e insignia en tarjetas. Conserva título nativo de 13 píxeles, superficies y paletas.
- Dropdown admite ValueLabels y SetValueLabels, con búsqueda por etiqueta o ID; las flags conservan IDs estables.
- Label:Set admite descriptores reactivos sin acumular observadores.
- Incorpora únicamente crown, package y refresh de Tabler. Total: 45 iconos; API 4.

## 1.3.5-valhalla.24

- ToggleCard deja de forzar títulos a 11 píxeles y hereda los 13 píxeles y la fuente del Toggle nativo.
- Título, insignia y switch comparten el centro vertical. El switch queda a la derecha con margen de 10 píxeles y el texto reserva su ancho.
- Se conservan superficie InfoCard, altura adaptable, dos columnas, API 4, flags, catálogo de 42 iconos y estilos de las estadísticas.

## 1.3.5-valhalla.23

- Cards=true en AddToggleRow presenta cada control con el mismo formato visual de InfoGrid.
- Rendering/InfoCard comparte superficie e insignia; rendering/ToggleCard distribuye título e interruptor y adapta el alto al texto.
- Flags, callbacks, visibilidad, perfiles y switches se reutilizan sin duplicar su lógica. Se conservan API 4, los 42 iconos y los estilos predeterminados de controles existentes.

## 1.3.5-valhalla.22

- AddToggleRow compone interruptores nativos en columnas con visibilidad compartida, flags independientes y títulos de varias líneas.
- AddToggle admite Icon opcional de 16 píxeles, WrapTitle y Gui. Los controles existentes conservan sus valores predeterminados y geometría.
- Slice y shield desde el commit Tabler fijado; se retira crosshair sin uso. Catálogo de 42 recursos verificados, API 4 y perfiles sin cambios.

## 1.3.5-valhalla.21

- Tres iconos Tabler solicitados: coins, time-duration-45 y time-duration-60. SVG fijados al commit existente y PNG blancos de 48×48 con hashes verificados.
- Se retiran gauge y chart-line al quedar sin consumidores. Catálogo seleccionado de 41 recursos.
- API 4, tamaños de presentación, controles y layout de InfoGrid conservan sus implementaciones. El orden de los campos pertenece al consumidor.

## 1.3.5-valhalla.20

- El catálogo seleccionado sustituye magnet por tractor, elegido desde Tabler Icons. Se conservan 40 recursos y no se mantiene un alias del icono retirado.
- Tractor usa el mismo commit fijado, renderer resvg 2.6.2, PNG blanco de 48×48 y hashes SVG/PNG verificados.
- API 4, controles, medidas de iconos, temas y cuadrículas conservan sus implementaciones. Los consumidores de esta release deben usar tractor.
- Contratos e iconos verificados; las etiquetas publicadas anteriores no se modifican.

## 1.3.5-valhalla.19

- AddInfoGrid admite ShowImage=false: solo tarjetas, sin imagen, reserva ni carga de recursos visuales de portada.
- La cuadrícula utiliza todo el ancho y un único dato ocupa la fila completa; las dos columnas se mantienen desde 308 píxeles disponibles.
- ShowImage omitido conserva la presentación existente con imagen; API 4 y perfiles no cambian.
- Dos iconos Tabler outline fijados al mismo commit: gauge y chart-line. El catálogo contiene 40 recursos.
- Pruebas de PC/móvil, doce temas, idiomas, medidas, carga ausente y limpieza para ambas variantes.

## 1.3.5-valhalla.18

- Cuatro iconos Tabler contextuales: magnet, chart-bar, shopping-bag-check y crosshair; catálogo mínimo de 38 recursos.
- SVG fijados al commit existente, PNG blancos de 48×48 y hashes de origen y render verificados.
- Se conservan API 4, tamaños visuales nativos, paletas y referencia de composición `.17`.
- Se documentan las opciones existentes TabWidth/CollapsedWidth y su relación con Size; la biblioteca no impone las dimensiones de Valhalla.

## 1.3.5-valhalla.17

- Títulos completos al expandir el sidebar tras cambiar idioma o renombrar una pestaña; creación inicialmente colapsada incluida.
- Subpestañas reactivas con actualización de etiqueta, ancho e insignia; MainNameKey y etiqueta nativa Principal/Main.
- Búsqueda colapsada sin texto ni placeholder, campo sin anchos negativos y expansión limitada al espacio de cabecera.
- Apertura mediante toque/clic, además del foco y atajo existentes; comparación de mayúsculas acentuadas con resaltado UTF-8 estable.
- Tres suites nuevas de regresión; referencia de composición `.17` revisada contra `.16`, con doce cambios de tamaño esperados en seis escenarios.
- API 4 conservada; no cambia la serialización de perfiles.

## 1.3.5-valhalla.16

- AddTime admite Name como texto o mensaje localizado para presentar una etiqueta junto a la hora.
- Se conservan Format, el formato predeterminado y la ausencia de etiqueta cuando Name se omite.
- API 4, tamaños de iconos, geometría de ventanas y referencia de composición `.14` conservados.

## 1.3.5-valhalla.15

- Resizable=false conserva la ventana en el máximo configurado que cabe en el área segura.
- Al cambiar resolución u orientación recupera su ancho y alto disponibles, hasta Size, sin permitir redimensionado manual.
- Se conserva el comportamiento de ventanas redimensionables, API 4 y referencia de composición `.14`.
- Prueba de tamaño fijo en PC/móvil, ausencia del control de resize y recuperación tras volver a una pantalla mayor.

## 1.3.5-valhalla.14

- FooterText centra crédito y ejecutor en los 23 píxeles útiles bajo el divisor del pie.
- FooterExecutor y SetFooterExecutorVisible permiten presentar identidad y versión a la derecha, con espacio reservado y truncamiento.
- ExecutorText comparte el formato entre footer y watermark; detección y traducciones siguen siendo nativas.
- La biblioteca recibe valores externos mediante sus elementos genéricos; no conoce servicios de presencia ni sus credenciales.
- API 4 conservada. Referencia de composición `.14` contrastada con `.13`: solo cambian posición y alto del texto del footer en seis escenarios.

## 1.3.5-valhalla.13

- InfoGrid utiliza una reserva exclusivamente cuando falta la imagen o falla su carga; nunca la superpone a una imagen válida.
- ImageFallback administra estados, confirmación de carga, respuestas antiguas y cierre; ImageLoader valida también la precarga de URL.
- Iconos de datos de 16 píxeles, coherentes con las secciones; reservas de 24 píxeles.
- AddTime admite Format, conservando el formato predeterminado y API 4.
- Pruebas de estados de imagen, fallos de URL, cierre e integración; paletas y referencia de composición `.10` conservadas.

## 1.3.5-valhalla.12

- API 4: catálogo mínimo de 34 iconos Tabler en lugar de los 2533 registros anteriores, sin alias Lucide.
- Materialización PNG bajo demanda, rutas configurables, caché verificada y avisos localizados agrupados.
- Fuentes SVG fijadas, hashes SVG/PNG, generación reproducible y validación de referencias nativas.
- Notificaciones con el mismo catálogo y retirada de glifos geométricos y logo remoto predeterminado.
- Paletas y referencia de composición `.10` conservadas; pruebas de PNG, caché, notificaciones y falta de capacidades.

## 1.3.5-valhalla.11

- Nuevo control genérico `AddInfoGrid` con imagen y tarjetas de icono, etiqueta y valor.
- Distribución responsive, medidas de texto, temas y vidrio nativos, sin lecturas de identidad ni datos de juego.
- Localización de etiquetas y valores, actualizaciones atómicas, placeholder y descarte de imágenes antiguas.
- Limpieza por propietario y valores de presentación excluidos de perfiles.
- API 3 y referencia de composición `.10` conservadas; pruebas de doce temas y geometrías PC/móvil.

## 1.3.5-valhalla.10

- Restaurado el título de la pestaña o subpestaña activa junto al control de la barra lateral.
- Actualización al seleccionar vistas, renombrarlas o cambiar el idioma, sin observar el scroll ni añadir nombres de secciones.
- Espacio del título coordinado con el buscador y los botones de cabecera; texto literal con truncamiento nativo.
- API 3 conservada. Referencia de composición `.10` revisada contra `.9`: solo se agrega el título en seis capturas.
- Pruebas de títulos, idioma, navegación, estabilidad al desplazar contenido y geometría PC/móvil.

## 1.3.5-valhalla.9

- API 3: retirada de la tarjeta nativa de usuario y de la opción `Profile`.
- Eliminados avatar, nombre, identificador, tooltips y lógica de colapso asociados a esa tarjeta.
- Retirados `Watermark:AddPlayer`, el elemento `Player` y los valores automáticos `{user}` / `{username}` de ventanas auxiliares.
- Los datos explícitos siguen disponibles mediante `Watermark:Add`, `Variables` y `SetVariable`.
- Navegación lateral sin los 56 píxeles reservados para la tarjeta; referencia de composición `.9` contrastada con `.8`.
- Pruebas PC/móvil que rechazan lecturas automáticas de identidad y verifican valores proporcionados por la aplicación.

## 1.3.5-valhalla.8

- Alineación nativa del footer mediante `FooterAlignment` y margen horizontal mediante `FooterPadding`.
- Texto del pie compatible con las claves y parámetros de localización existentes.
- Presentación predeterminada, API 2 y referencia de composición `.7` conservadas.

## 1.3.5-valhalla.7

- Versión junto al nombre en la barra lateral, visible solo cuando está expandida.
- Logo y textos de introducción configurables por ventana.
- Fondo opcional con recorte y tinte adaptado al tema.
- Eliminación de breadcrumbs y observadores de scroll asociados; búsqueda y favoritos conservan sus contextos.
- Secuencia y curvas de introducción contrastadas con una traza de `.6`.
- Referencia de composición `.7` revisada contra `.6`, con cambios limitados a etiquetas retiradas y nombres de nodos de logo.
- Pruebas locales de presentación en PC/móvil y los doce temas.
- API 2 conservada; los recursos privados de las aplicaciones se reciben mediante opciones.

## 1.3.5-valhalla.6

- Proveedor compartido mediante `SetLocalization`, compatible con `SetLocalizer`.
- Catálogos nativos español e inglés separados del producto, sin descargas adicionales.
- Claves declarativas y descriptores reactivos en controles, navegación, pie, diálogos y paneles.
- Actualización de búsqueda y tooltips sin modificar flags ni ejecutar callbacks de negocio.
- IDs estables y migración de favoritos de controles localizados.
- Traducción de ConfigManager, placeholders, estados vacíos, favoritos y modos visuales nativos.
- Registro de vínculos ordenado, errores aislados y limpieza de owners separados de la GUI.
- Pruebas de cobertura de claves, parámetros, cambio de idioma y paneles abiertos.
- API 2 y referencia de composición PC/móvil anterior conservadas.

## 1.3.5-valhalla.5

- Detección nativa de nombre y versión del ejecutor con `GetExecutorInfo`, alternativas protegidas y caché.
- Elemento `AddExecutor` del watermark con traducción inmediata y liberación de suscripciones.
- Condiciones declarativas `VisibleWhen` reutilizables en controles de fila y grupos de botones.
- Cambios centralizados mediante `SetFlag` y evento `FlagChanged`, incluidos setters silenciosos y carga de perfiles.
- Valores y búsqueda coherentes al ocultar controles; las preferencias individuales se conservan.
- Pruebas de identidad, UTF-8, idioma, perfiles y limpieza; referencia de composición PC/móvil conservada.
- Extensiones compatibles con API 2; los indicadores predeterminados no cambian.

## 1.3.5-valhalla.4

- Entrada dedicada a composición; paleta, metadatos, instancia, traductor y formato de títulos separados.
- Primitivas separadas en construcción visual, insignias, imágenes, entrada, tooltips, callbacks y feedback.
- Ventana principal compuesta por viewport, barra lateral, marco, estrellas, interacción, botones y visibilidad.
- Buscador, navegación, secciones y popups independientes y reutilizables por ventana.
- Prueba de composición PC/móvil con referencia de `.3`; jerarquía, propiedades comparadas y perfiles equivalentes.
- Contrato API 2, aspecto y comportamiento público conservados.

## 1.3.5-valhalla.3

- Exportación completa de rangos y validación de tipos en configuraciones.
- Reporte de errores de callbacks y rechazo de cargas recursivas.
- Validación de keybinds cargados desde perfiles.
- Cierre independiente por recurso y reintentos ante fallos.
- Actualización de textos nativos de búsqueda y atajos.
- Acceso público a paneles de estilo y favoritos.
- Formato uniforme, aliases innecesarios eliminados y verificaciones reproducibles.

## 1.3.5-valhalla.2

- Fuentes separadas por responsabilidad y controles reutilizables; distribución en un solo bundle.
- Eventos públicos y cierre idempotente con `OnDestroy`.
- API de apariencia, flags neutrales y silenciamiento de notificaciones.
- Exportación y aplicación de configuraciones independientes de los archivos, con reporte de fallos.
- Serialización de enums compatible con perfiles antiguos y tablas anidadas.
- Tecla de menú configurable sin forzar Insert.
- Ajuste de la ventana principal al área segura y columna única en espacios estrechos.
- Corrección de `GothamSemibold` a `GothamMedium`, disponible en Roblox.
- Eliminación de bloques duplicados de limpieza y funciones de desenfoque sin uso.
- Documentación propia y pruebas de contratos con servicios simulados.

## 1.3.5-valhalla.1

- Primer bundle independiente con iconos, NextNotify, hooks de localización, actualización de títulos, visibilidad de toggles y grupos de botones.
