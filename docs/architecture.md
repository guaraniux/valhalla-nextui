# Responsabilidades y composición

## Espaciado y detalles genéricos en .35

Sections valida ContentSpacing y configura la separación del contenedor; mantiene sus márgenes. Dropdown conserva ValueDetails por ID, resuelve su localización y actualiza ambas presentaciones. SelectionCard posee la etiqueta de detalle opcional y distribuye sus textos con InfoCard. La biblioteca no consulta proveedores de valores, elige monedas ni completa colecciones. Las opciones son aditivas; se conserva el diseño previo al omitirlas.

Versión `1.3.5-valhalla.39`, contrato público `4`. El punto de entrada obtiene el contexto y ejecuta instaladores; no contiene lógica de paletas, traducción ni construcción de ventanas.

ImageLoader posee la normalización de IDs, URIs y URLs conocidas de Roblox. Los consumidores entregan los datos del catálogo; no deben convertir imágenes de Roblox en descargas HTTP. Las URLs de assetdelivery, asset y miniaturas conocidas usan rbxassetid o rbxthumb, con respaldo por miniatura para IDs de asset. Solo imágenes externas siguen por urlAsset y su caché local. ResolveIcon reutiliza la normalización sin consultar datos del juego.

El registro visual comprueba la existencia del padre de cada instancia. Un contenedor válido de `gethui()` puede estar fuera del DataModel: su ausencia dentro de `game` no indica destrucción. Esta regla se comparte entre purga, temas, vidrio, lista de teclas y refresco de ventanas auxiliares. `Destroy()` sigue liberando registros y recursos de la biblioteca.

## Herramientas compartidas

| Módulo | Responsabilidad |
| --- | --- |
| `core/Services` | Obtener servicios Roblox |
| `core/Metadata` | Centralizar versión, contrato y presentación |
| `core/Instance` | Crear la instancia pública y cerrar la anterior |
| `core/Events` | Suscribir y notificar observadores |
| `state/Flags` | Publicar cambios de flags mediante `SetFlag` |
| `state/Visibility` | Combinar visibilidad manual y condiciones de flags |
| `runtime/ExecutorInfo` | Detectar, normalizar y almacenar en caché la identidad del ejecutor |
| `runtime/ExecutorText` | Formatear identidad para footer y watermark |
| `overlays/ExecutorItem` | Componer y localizar el elemento nativo del ejecutor |
| `core/Registry` | Retirar referencias visuales destruidas |
| `core/Lifecycle` | Liberar recursos y permitir reintentos de cierre |
| `appearance/Palette` | Definir colores, orden y fuentes iniciales |
| `localization/Localizer` | Conectar el proveedor y proteger la resolución de textos |
| `localization/SearchText` | Comparar búsquedas español/inglés conservando offsets UTF-8 de resaltado |
| `localization/Bindings` | Enlazar propiedades y metadatos y liberar sus observadores |
| `locales/es`, `locales/en` | Definir los textos nativos por idioma |
| `text/TitleFormatter` | Aplicar la política de capitalización |
| `text/Metrics` | Medir texto |
| `rendering/Instances` | Construir instancias visuales enlazadas al tema |
| `rendering/Badges` | Construir y posicionar insignias |
| `rendering/Tooltips` | Mostrar ayudas de texto |
| `rendering/Feedback` | Mostrar errores visuales de controles |
| `assets/ImageLoader` | Cargar imágenes y sus alternativas |
| `input/Connections` | Registrar conexiones para el cierre |
| `input/Pointer` | Interpretar toques, puntero y hit testing |
| `input/Keybinds` | Interpretar teclas y configurar el atajo del menú |
| `core/Callbacks` | Aislar callbacks y registrar sus errores |

`core/Primitives` conserva su ruta interna y compone estas herramientas; sus implementaciones viven en los módulos especializados. Los controles reutilizan ese contexto mediante `controls/Factory`.

`VisibleWhen` observa `FlagChanged` sin sondeo. La fábrica enlaza filas y búsqueda con una condición; el grupo de botones reutiliza el mismo enlace. La conexión se retira al destruir el control. Ocultar una fila no cambia su valor ni modifica su perfil. `overlays/Watermark` compone el elemento del ejecutor y libera sus suscripciones al retirarlo. La aplicación elige qué elementos mostrar y aporta sus traducciones.

## Ventana principal

`windows/MainWindow` conserva `NextUI:CreateWindow(options)` y compone componentes especializados. Cada instalador recibe dependencias explícitas desde el contexto compartido. Al crear una ventana se asigna un `scope` propio con sus instancias y operaciones. Los componentes no guardan el scope en variables globales.

| Módulo | Responsabilidad |
| --- | --- |
| `windows/Gui` | Crear la superficie y preparar tooltips |
| `windows/Viewport` | Ajustar escala, tamaño y área segura |
| `windows/Sidebar` | Construir y colapsar la barra lateral con nombre, versión y logo |
| `windows/Background` | Dibujar un fondo decorativo adaptado al tema |
| `windows/Frame` | Construir cabecera, contenido y pie |
| `windows/Stars` | Animar y configurar el fondo |
| `windows/Interaction` | Gestionar arrastre y redimensionamiento |
| `windows/HeaderButtons` | Construir accesos de cabecera |
| `windows/Visibility` | Mostrar, ocultar y conectar el atajo de acceso |
| `windows/Search` | Buscar controles y navegar resultados |
| `windows/MobileButton` | Gestionar el acceso flotante táctil |
| `windows/Intro` | Presentar la introducción y abrir la ventana |
| `windows/Navigation` | Componer la navegación y su orden |
| `windows/navigation/Categories` | Construir categorías laterales |
| `windows/navigation/Tabs` | Construir pestañas y subpestañas |
| `windows/navigation/Sections` | Construir tarjetas y su estado colapsable |
| `windows/popups/Host` | Coordinar apertura y cierre de popups |
| `windows/popups/ThemePicker` | Construir el selector de temas y vidrio |
| `windows/popups/StyleSettings` | Construir las preferencias nativas |
| `windows/popups/Favorites` | Buscar y editar favoritos |

El scope comparte referencias estables a GUI, contenedores y funciones. El estado mutable de cada componente permanece en su cierre: la barra lateral expone `isCollapsed` y `setCollapsed`; el host de popups conserva su overlay. La barra lateral obtiene cabecera y contenido al aplicar su estado, después de componer el marco. Cada pestaña crea una fábrica de secciones independiente.

## Verificación del comportamiento

`tests/WindowComposition.luau` crea la UI real del bundle con servicios simulados para resoluciones `1280×720` y `390×844`. Ejercita pestañas, subpestañas, secciones, controles, barra lateral, estrellas, atajo de teclado, botón móvil, estilos, favoritos y cierre. La referencia `tests/fixtures/window-composition.json` contiene el hash canónico de jerarquía, propiedades y configuración de esos escenarios, actualizado a `.17` tras comparar doce cambios de tamaño del buscador y su cabecera móvil contra `.16`, sin diferencias en las demás propiedades capturadas.

`python tools/check.py` verifica que el bundle corresponda a las fuentes y ejecuta las pruebas de contratos y composición. La referencia no representa una captura de píxeles ni sustituye una revisión en ejecutores reales. Un cambio visual intencional debe revisar y actualizar la referencia de forma explícita.

`tests/NativeFeatures.luau` verifica APIs de identidad, alternativas ante fallos, texto UTF-8, caché, traducción inmediata del indicador, condiciones verdaderas y falsas, setters silenciosos, perfiles, búsqueda y liberación de observadores. Estas pruebas mantienen los contratos de identidad y visibilidad.

## Localización reactiva

La aplicación conserva la autoridad de idioma desde el arranque. La biblioteca registra sus catálogos en el proveedor y construye vínculos declarativos. Las primitivas visuales resuelven descriptores; los componentes mantienen metadatos de búsqueda, ayudas y navegación. Las claves de favoritos de controles declarativos usan identidad estable. Los textos de marca y cierre del producto se reciben mediante opciones de diálogo. El contrato se detalla en [localización](localization.md).

## Presentación de marca

La biblioteca recibe imágenes y textos mediante opciones de ventana. Los recursos privados de la aplicación no se incluyen en este repositorio. La versión acompaña al nombre solo cuando la barra lateral está expandida. La cabecera central no tiene observadores de scroll ni lógica de breadcrumbs. Los contextos de sección conservan nombres e IDs para búsqueda y favoritos, sin mantener geometrías para rastrear encabezados. Consulta [presentación de ventanas](branding.md).

La cabecera de `.10` conserva responsabilidades separadas: Frame crea el título y calcula su espacio; Tabs entrega el texto de la vista activa; Search informa el ancho ocupado. Las traducciones reutilizan SetTitle. No hay módulo de breadcrumbs ni observadores de scroll para el título.

`controls/InfoGrid` presenta imágenes y valores explícitos y posee sus conexiones. `rendering/InfoGridLayout` calcula exclusivamente geometría. La fábrica instala el control en los contenedores existentes. La localización utiliza el proveedor común; los datos no son flags ni se persisten. El componente no consulta identidad ni servicios de negocio.

El catálogo de API 4 pertenece a la biblioteca: IconStore materializa PNG y resuelve URIs; core/Assets coordina nombres y preload; el build valida el manifiesto y sus hashes. Las notificaciones reciben un resolver común. Los SVG y PNG verificados se excluyen del grafo como recursos duplicados; código, procedencia y contratos se indexan. La detección de mapas no pertenece a NextUI.

Desde `.13`, assets/ImageFallback administra imagen, reserva, generación vigente y desconexión; InfoGrid delega esa responsabilidad y conserva composición y valores. ImageLoader confirma también el resultado de las URL mediante ContentProvider. Watermark acepta el formato del reloj; selección, orden y persistencia de indicadores siguen en la aplicación.

Desde `.14`, windows/FooterText posee los textos del pie, centrado vertical y reserva de ancho. windows/Frame conserva la composición de contenedores. runtime/ExecutorText evita duplicar el formato entre footer y overlays/ExecutorItem. FooterExecutor es optativo y no necesita un watermark. Los agregados externos se reciben mediante Watermark:Add; sus consultas HTTP, sesiones y persistencia pertenecen a cada aplicación. La referencia `.14` documentó esos cambios; la referencia vigente es `.17`.

Desde `.15`, windows/Viewport restablece el máximo ajustado cuando Resizable=false; windows/Interaction omite el control de resize. La aplicación decide tamaño y política; la biblioteca conserva áreas seguras, escala y adaptación a orientación. No se alteran los límites de ventanas redimensionables.

Desde `.17`, Frame calcula el ancho disponible entre el botón lateral y las acciones, y Search aplica ese límite al cambiar foco, idioma o tamaño de cabecera. El estado expandido controla texto, placeholder y auxiliares. Tabs restaura el título completo de pestañas con icono y conserva iniciales únicamente en pestañas sin icono colapsadas. Cada subpestaña actualiza su etiqueta y geometría mediante su setter; MainNameKey reutiliza el proveedor. SearchText concentra la comparación de mayúsculas ASCII y Latin-1, manteniendo posiciones de bytes para resaltar el texto original.

## InfoGrid opcional sin imagen en .19

El consumidor elige ShowImage=false. controls/InfoGrid omite la creación y el ciclo de vida de ImageFallback cuando no existe imagen. rendering/InfoGridLayout calcula el ancho completo sin desplazamiento ni altura reservados para una portada; un único campo usa una columna completa. Se reutilizan las mismas tarjetas, medidas, iconos, temas y vínculos de localización. Esta opción no incorpora estadísticas ni reglas de juego a la biblioteca.

## Composición de interruptores en .22

controls/ToggleRow administra únicamente columnas y visibilidad compartida. Cada columna obtiene Elements con el contexto de sección heredado y construye AddToggle nativo; no duplica flags, callbacks, perfiles, búsqueda ni lógica de pulsación. controls/Factory admite el icono opcional y la etiqueta envuelta en el encabezado común. controls/Toggle conserva el comportamiento y centra el interruptor cuando se solicita WrapTitle. El consumidor elige iconos, condiciones y significados; no existe lógica de juegos o filtrado temporal de estados en la biblioteca.

## Superficie compartida de tarjetas en .23

Rendering/InfoCard crea exclusivamente la superficie y la insignia de icono. InfoGrid conserva sus datos y su distribución; ToggleRow usa esa misma superficie para las columnas cuando Cards=true. Toggle sigue administrando flags, callbacks y pulsaciones. Rendering/ToggleCard solo mide y distribuye título, icono e interruptor, y desconecta sus observadores al destruirse. Se conserva el formato visual de las estadísticas sin duplicar la lógica de los controles ni incorporar estados del juego a la biblioteca.

## Alineación de controles en .24

Rendering/ToggleCard conserva la tipografía recibida del encabezado nativo. Su única responsabilidad sigue siendo la medida y distribución de título, insignia y switch: mide el texto con el espacio real disponible, reserva el switch derecho y centra los tres elementos. InfoCard, InfoGrid y las políticas de la aplicación no cambian. Los estilos y controles ajenos a Cards=true conservan sus implementaciones.

## Instancias e insignias en .25

Primitives conserva el callback de pintura como primer resultado de Switch/Checkbox y expone la instancia GUI como segundo resultado. Toggle entrega esa instancia a ToggleCard: modificar la antigua tabla de propiedades no movía el control ya construido. Badges posee traducción y ancho; Factory reserva espacio en cabeceras; ToggleCard centra el bloque de título e insignia y aplica el margen efectivo. Dropdown resuelve etiquetas genéricas sin cambiar IDs. Label posee un único descriptor reactivo. Políticas de reconexión, prestigio, gasto y remotes permanecen fuera de la biblioteca.

## Formato compartido de tarjetas en .26

InfoCard posee caption, measure y placeText, reutilizados por InfoGrid y ToggleCard. Caption es una etiqueta simple encima del valor o acción: 11 píxeles Sub, 4 de separación y valor nativo de 13 píxeles Text, respetando TextScale. Toggle conserva el desplazamiento X de Factory.right y ToggleCard solo centra Y; se elimina el margen particular de 10 píxeles. La aplicación declara claves de rol y acción; NextUI no conoce roles ni armas. Se conservan paletas, superficies, iconos y callbacks.

## Selección visual en .27

controls/Dropdown mantiene la selección por ID, flags, etiquetas localizadas, búsqueda, apertura, bloqueo y ciclo de vida del selector tradicional y Style="Cards". rendering/SelectionCard se limita a miniatura, etiqueta y borde, reutilizando rendering/InfoCard y assets/ImageFallback. Las imágenes llegan por ValueImages/SetValueImages; datos y decisiones de dominio pertenecen al consumidor. Los popups se destruyen con su propietario y los clics de popups cerrados se ignoran. No se añade lógica específica de inventarios o juegos a la biblioteca.

En `.28`, Dropdown reserva margen para el trazo de la galería y permite el trazo exterior de la fila visual. SelectionCard mide y centra sus textos mediante InfoCard.placeText, cuyo desplazamiento opcional mantiene intacto el valor 52 de los demás consumidores. El renderer conserva diez de margen y separación interna; los observadores de tamaño se liberan con la tarjeta. No se modifica la paleta global.


## Listas y geometría en .30

controls/SelectionList compone AddChoiceCards y AddPriorityList sobre rendering/SelectionCard e InfoCard. Los datos, imágenes e IDs son explícitos; el consumidor decide políticas y efectos. La carga de imágenes continúa en ImageFallback. Las listas administran elección, orden, exclusión y flags, localización y limpieza. rendering/ScrollGeometry comparte las medidas de página y galería con Dropdown, Primitives y navegación/Tabs: contenido horizontal 20 px y scroll a 3 px del borde. No hay lectores de MM2 ni control de personajes en la biblioteca.


## Paneles auxiliares y densidad en .31

windows/ExtraWindow sigue siendo propietario de las ventanas auxiliares: Overlay selecciona la superficie principal y su jerarquía; FitViewport adapta y limita ventanas fijas, arrastre y recuperación del tamaño. Elements construye los controles y el cuerpo conserva su scroll nativo. SelectionList elige densidad y SelectionCard dispone miniatura y textos compactos sin cambiar los tokens de apariencia. El consumidor decide visibilidad, datos, preferencias y efectos; los módulos de juego permanecen fuera de la biblioteca.


## Geometría de Tiles en .32

SelectionCard dispone y mide imagen superior y textos acotados. SelectionList resuelve columnas y comparte el mayor alto de las tarjetas de una fila. Las medidas se expresan en unidades lógicas y se respetan los tokens existentes. No hay relojes, estados de votación ni lectores de GUI del juego en estos componentes genéricos.


## Imágenes fluidas y ajuste al contenido en .33

SelectionCard calcula imagen proporcional y alto mínimo desde ImageAspectRatio; SelectionList valida la opción y comparte el alto por fila. ExtraWindow posee AutoHeight, la observación de la medida automática nativa de Stack, conversión de escala, redondeo a píxeles y límites de viewport. El consumidor decide contenido y traducciones; no calcula manualmente el espacio del panel ni introduce geometría privada de ventanas. No hay lógica de juegos en la biblioteca.

AuxiliaryWindows simula únicamente la medida de salida de AutomaticSize, ya que el entorno de regresión no implementa ese motor. Una prueba adicional del módulo de producción con GUI nativa invisible confirmó crecimiento a 244 px y reducción a 100 px al retirar contenido. La superficie y conexiones de prueba se destruyeron; no se modificó el personaje ni una interfaz del juego.


## Distribución y estados visuales de tarjetas en .34

InfoGrid valida Columns y delega el límite de columnas a InfoGridLayout; la aplicación elige la disposición. SelectionList controla ReadOnly y aplica los metadatos visuales sin asignar selección ni conocer su significado. SelectionCard conserva el borde nativo y posee la capa Dimmed, creada bajo demanda por tarjeta. Se reutilizan superficies, medidas y limpieza; Primitives.lockable no cambia y sigue reservado al bloqueo global solicitado. No se interpreta inventario ni se modifica la paleta.


## Cantidades y contenedores en .37

Badges comparte formato, tono y firma de metadatos. SelectionCard posee la insignia opcional, reserva ancho y libera su observador al reemplazarla o destruirse; SelectionList pasa Badge sin interpretar su significado. Visibility combina condición/manual y resuelve ancestros explícitos, compartido por Sections/InfoGrid/SelectionList y filas. Search y Favorites consumen esa consulta y escuchan cambios solo durante su propietario. Tabs mantiene los grupos vacíos fuera del layout. La biblioteca no consulta identidades, cantidades ni flags de negocio por su cuenta.
