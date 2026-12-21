# Iconos desde API 4

En .47 el catálogo mínimo contiene 50 iconos. Se añaden keyframes y cloud-data-connection para el consumidor; clock se reutiliza. Los dos SVG outline proceden del mismo commit fijado en el manifiesto y se renderizan a PNG de 48×48 con resvg 2.6.2. Los hashes de los 48 recursos anteriores no cambian. En controles se mantienen iconos de 16 dentro de contenedores de 32; no se modifica ninguna paleta. Las secciones siguientes son históricas.


En .44 el catálogo contiene 48 recursos: se añaden id, man y eye-bolt solicitados por el consumidor. Proceden del mismo commit Tabler fijado y renderer resvg 2.6.2. Se conservan los tamaños nativos, trazo y paleta; no se añade el catálogo completo. Los recuentos de las secciones siguientes describen versiones históricas.

NextUI `1.3.5-valhalla.25` utiliza un catálogo mínimo de 45 iconos Tabler outline. Se retiraron los registros y alias anteriores. Los consumidores deben usar nombres Tabler: por ejemplo, `device-gamepad-2`, `device-floppy`, `at`, `info-circle`, `photo` e `id-badge-2`.

`NextUI:GetIcon(name)` conserva el resultado URI o nil. `NextUI.IconNames` expone la lista registrada y `NextUI.Icons[name]` resuelve una URI bajo demanda. Ambas superficies del catálogo son de solo lectura; para añadir iconos se modifica el manifiesto y se compila una versión nueva. `PreloadAllIcons()` prepara únicamente los iconos registrados.

`ConfigureStorage({ IconsFolder = "Valhalla/assets/icons" })` debe preceder a la construcción de la UI. Sin configurar carpeta se utiliza NextUI/assets/icons. Los PNG se incluyen en el bundle y se materializan mediante writefile y getcustomasset/getsynasset. Se admiten las funciones del entorno global o de getgenv. Una capacidad ausente produce un aviso localizado agrupado y permite continuar con las alternativas visuales existentes.

`assets/IconStore` administra archivos y URIs, sin descargar pictogramas en runtime. `core/Assets` resuelve nombres y coordina preload. `core/IconAssets` declara el manifiesto; `tools/icon_assets.py` valida fuentes, PNG y referencias e incrusta datos binarios escapados, sin decodificador Base64 adicional. `tools/icons/generate.cjs` renderiza exclusivamente los SVG fijados con resvg 2.6.2.

Las notificaciones usan el mismo catálogo mediante un resolver de imágenes inyectado en NextNotify. Info, Success, Warning y Error utilizan info-circle, circle-check, alert-triangle y circle-x. Se retiraron sus glifos geométricos anteriores; colores, disposición y efectos del contenedor se mantienen. El logo remoto predeterminado de NextUI se retiró; la introducción admite el logo explícito de la aplicación y sparkles como alternativa.

Las paletas y geometrías de controles se conservan. La referencia de composición `.14` continúa aprobada; no compara píxeles de iconos. `tests/Icons.luau` comprueba los 42 PNG, rutas, materialización diferida, reparación de caché, tipos de notificación, rechazo de nombres antiguos y falta de APIs. La comprobación visual en un ejecutor real sigue siendo necesaria.

La escala visual distingue funciones: marcas compactas de 12 píxeles, ayudas y flechas secundarias de 14, acciones y secciones de 16 y navegación principal de 18. Desde `.13`, los datos de InfoGrid utilizan también 16 y las reservas de imagen 24; se retiran los tamaños desproporcionados de 20 y 32 de ese control. Los logotipos y las imágenes de contenido conservan sus medidas propias. La paleta y el grosor original de los SVG Tabler no cambian.

La procedencia, licencia y ampliación del catálogo están en [sus fuentes](../assets/icons/tabler/README.md). API 4 afecta nombres y registro de iconos; las flags y los perfiles conservan sus formatos.

## Comparación de tamaños conservados

La primera revisión local, 23055bd5, conserva la fuente original 1.3.5 en source/nextui.lua. Los iconos de pestañas medían 18 píxeles; los de sección y cabecera, 16; los auxiliares, normalmente 12–14, con un cierre compacto de 10. Esos tamaños se aplicaban al contenedor de imagen y no al tamaño nominal del recurso.

InfoGrid se incorporó posteriormente: la release `.11` utilizaba 20 píxeles para datos y 32 para reservas; `.13` los redujo a 16 y 24. Las pestañas y cabeceras conservaron sus tamaños. La release `.16` ajusta etiquetas del reloj, sin cambiar iconos. Esta comparación se verificó mediante git show sobre 23055bd5, v1.3.5-valhalla.11 y la fuente actual.

## Ampliación contextual en `.18`

Se añaden únicamente magnet, chart-bar, shopping-bag-check y crosshair, utilizados por la pestaña de recolección y sus tarjetas de controles y estadísticas. Conservan el commit Tabler fijado, el render blanco de 48×48 y los tamaños nativos de presentación: navegación a 18 píxeles y cabeceras a 16. No cambian las paletas, los trazos ni la composición de referencia `.17`.

La release `.19` añade gauge y chart-line al catálogo mínimo, manteniendo los 38 nombres anteriores. Los dos SVG usan el commit fijado y se convierten a PNG de 48×48 con resvg 2.6.2; manifiesto y pruebas verifican los 40 hashes y recursos.

## Tractor en .20

El consumidor seleccionó [tractor](https://tabler.io/icons?icon=tractor) para reemplazar magnet. Se incorpora el SVG outline desde el commit fijado 61253b1946364dd4bb187b423eb43ff5b52ed8fd, con URL y hash en el manifiesto. Se regenera su PNG blanco de 48×48 mediante resvg 2.6.2. Los SVG y PNG de magnet se retiran del catálogo y del bundle; no queda un alias. El registro mantiene 40 nombres. Las medidas continúan definidas por el contexto: 18 en navegación y 16 en sección. Las etiquetas antiguas del CDN conservan su propio catálogo.

## Iconos de estadísticas en .21

Se añaden [coins](https://tabler.io/icons?icon=coins), [time-duration-45](https://tabler.io/icons?icon=time-duration-45) y [time-duration-60](https://tabler.io/icons?icon=time-duration-60), elegidos por el consumidor para total y tasas. Los SVG outline provienen del commit fijado 61253b1946364dd4bb187b423eb43ff5b52ed8fd; resvg 2.6.2 genera PNG blancos de 48×48. Los hashes de procedencia y render se registran en manifest.json. No cambian las medidas de presentación.

Se eliminan SVG, PNG y nombres de gauge y chart-line porque ninguna fuente de biblioteca o aplicación los usa. Hash y device-gamepad-2 se conservan para Inicio. El catálogo suma 41 recursos y no mantiene alias de los nombres retirados. Las etiquetas anteriores permanecen inmutables. AddInfoGrid no cambia: el consumidor reúne seis campos en una sola cuadrícula y decide su orden.

## Iconos de controles en .22

Slice y shield se incorporan por selección explícita del consumidor para los dos interruptores. Sus SVG outline usan el commit fijado 61253b1946364dd4bb187b423eb43ff5b52ed8fd y se renderizan mediante resvg 2.6.2 como PNG blancos transparentes de 48×48. Los hashes se registran en el manifiesto. Los controles presentan estos iconos a 16 píxeles. Crosshair se retira con sus SVG y PNG al quedar sin consumidores; no se añade un alias. El catálogo contiene 42 recursos y las etiquetas anteriores conservan sus catálogos inmutables.

La release .23 comparte la insignia de las tarjetas y conserva el catálogo de 42 recursos; no añade ni elimina iconos.

La release .24 mantiene los 42 recursos y los iconos de 16 píxeles; cambia exclusivamente la tipografía y alineación del contenido de ToggleCard.

## Ampliación mínima en .25

Se incorporan crown, package y refresh para progreso, inventario y reconexión. El catálogo contiene 45 iconos verificados del mismo commit Tabler y renderer fijados. Se conservan tamaños nativos y paletas.
