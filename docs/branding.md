# Presentación de ventanas

Desde `1.3.5-valhalla.7`, la barra lateral admite versión y logo configurables. Desde `.10`, la cabecera del contenido vuelve a mostrar el título de la pestaña o subpestaña activa junto al control lateral. El título cambia con la navegación y el idioma, sin mostrar nombres de secciones ni observar el scroll. Los contextos de sección se conservan únicamente para búsqueda, traducciones y favoritos.

## Opciones

```lua
local window = NextUI:CreateWindow({
    Title = "Example",
    Version = "1.0.0",
    Logo = "rbxasset://local-logo.png",
    SubTitle = "Developed by Example",
    FooterAlignment = "Left",
    FooterPadding = 18,
    FooterExecutor = true,
    Intro = {
        Title = "Example",
        SubTitle = "Custom subtitle",
        Icon = "rbxasset://local-logo.png",
        Tint = "$Accent",
    },
    Background = {
        Image = "rbxasset://local-background.png",
        Opacity = 0.22,
    },
})
```

`Version` aparece como `v1.0.0` junto al título y solo es visible con la barra expandida. Si se omite o vale `false`, no se crea esa etiqueta. Su distribución mide las fuentes escaladas y reserva espacio para la versión. Al colapsar se muestra el logo disponible; si no puede cargarse, se conserva la inicial del título.

`Logo` admite las fuentes existentes del cargador: URI, ID o URL. `Logo = false` evita el recurso predeterminado. La aplicación resuelve sus archivos locales mediante las APIs de su entorno y entrega una URI a la biblioteca; NextUI no escribe ni publica esos recursos propios.

`Intro.Title` y `SubTitle` aceptan texto o descriptores `Message`. `Icon` reemplaza la imagen; `Icon = false` conserva la alternativa de iconos integrada. `Tint` admite un color o token de tema. `Enabled = false` omite la introducción. Los valores omitidos conservan la presentación predeterminada. La anchura considera título y subtítulo para evitar recortar el texto nuevo. La secuencia de efectos, tiempos y curvas se mantiene.

`Background.Image` crea una capa decorativa detrás de los contenidos. Usa `Crop`, no captura entrada y respeta el recorte del contenedor. `Opacity` se limita al intervalo 0–1 y vale `0.18` por defecto. `Tint` vale `$Accent` por defecto y se actualiza con el tema. La imagen no modifica los tokens de la paleta ni las propiedades de los controles. Sin `Background.Image`, no se crea la capa.

## Responsabilidades y verificación

Desde `1.3.5-valhalla.8`, `FooterAlignment` admite `Left`, `Center` o `Right`; los valores omitidos o desconocidos conservan `Center`. `FooterPadding` define el margen horizontal en píxeles, vale `0` por defecto y limita valores negativos a `0`. La etiqueta reserva el mismo margen a ambos lados. Se mantienen `SubTitle`, `SubTitleKey`, `SubTitleValues` y `SetSubTitle`; los textos localizados cambian sin recrear la ventana ni alterar la alineación.

Desde `.14`, `FooterExecutor` presenta identidad nativa a la derecha. `SetFooterExecutorVisible` muestra u oculta ese elemento independientemente del watermark. FooterText reserva espacio para ambos textos, limita el ejecutor a la mitad del ancho útil y trunca nombres largos. El divisor ocupa el primer píxel de los 24 del footer; ambos textos usan centrado vertical explícito en los 23 restantes. ExecutorText formatea la identidad para footer y watermark, sin duplicar detección. El nuevo componente posee su observación de tamaño y libera el vínculo al destruirse.

La referencia `.14` se comparó con `.13` en seis capturas: únicamente cambian la posición vertical y el alto del texto del footer. `tests/Footer.luau` verifica ancho reducido, alineación común, ausencia de solapamiento, visibilidad, idioma y cierre. La biblioteca no obtiene datos de presencia ni incorpora URLs de aplicaciones.

Desde `.15`, una ventana con `Resizable = false` recupera el máximo configurado al cambiar de resolución u orientación; `Size` sigue siendo su límite. El control de resize no se crea. `tests/FixedWindow.luau` verifica PC/móvil, área segura y recuperación de 820 × 520 después de una pantalla estrecha. La referencia `.14` permanece vigente para la configuración predeterminada.

`windows/Sidebar` compone nombre, versión y logo; `windows/Intro` presenta las opciones mediante sus efectos existentes; `windows/Background` dibuja la imagen adaptada al tema; `windows/Frame` compone cabecera, contenido y contenedor del footer; `windows/FooterText` administra textos, alineación y márgenes. `windows/navigation/Tabs` y `Sections` mantienen contextos de búsqueda sin rastrear secciones por scroll.

`tests/Branding.luau` comprueba PC/móvil, visibilidad al colapsar, fondo en los doce temas y una traza de tweens obtenida de `.6`. La traza conserva clases de objetos, propiedades animadas, duración y curvas. La referencia de composición `.7` se revisó contra `.6`: solo cambian las etiquetas retiradas de breadcrumbs y el nombre interno de los nodos de logo. Las pruebas son locales y utilizan servicios simulados.

Desde `.9`, la barra lateral no contiene tarjeta de usuario ni reserva espacio para ella. La navegación recupera 56 píxeles. La referencia de composición `.9` se contrastó con `.8` en seis escenarios: esas son las únicas diferencias. `tests/UserData.luau` impide lecturas automáticas de identidad y verifica que las ventanas auxiliares acepten variables explícitas de la aplicación.

En `.10`, `windows/Frame` presenta el título y reserva espacio para los botones y el ancho actual del buscador. `windows/navigation/Tabs` aporta el texto de la vista activa, también después de `SetTitle` o de una traducción. El texto usa el color y tamaño originales, desactiva RichText y se trunca si falta espacio. La referencia `.10` se comparó con `.9`: solo se agregó la etiqueta del título en seis capturas. `tests/HeaderTitle.luau` verifica pestañas, subpestañas, renombrado, controles opcionales, scroll estable y geometría PC/móvil.
