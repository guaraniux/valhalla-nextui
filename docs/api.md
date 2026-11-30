# API propia de NextUI

Contrato público `ApiVersion = 2`. La API original se conserva salvo los cambios de flags descritos aquí. Estas extensiones pertenecen al fork.

## Eventos y cierre

`NextUI:On(eventName, callback)` devuelve una función para cancelar la suscripción. Eventos disponibles: `AppearanceChanged(appearance)`, `ConfigApplied(success, failures)` y `Destroying()`. `NextUI:OnDestroy(callback)` es el acceso específico a `Destroying`.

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

`SetLocalizer(function(key, fallback) ... end)` conecta los catálogos de la aplicación. `Localize(key, fallback)` protege el traductor y conserva el texto de respaldo ante errores. Los menús nativos de temas, estilos y cierre resuelven sus textos al construirse. El callback puede consultar el idioma activo.

`TitleCase = false` conserva el texto escrito. `SetTitle` existe en pestañas, secciones, botones, toggles, dropdowns, keybinds y grupos de botones; `Window:SetSubTitle` actualiza el pie. La aplicación actualiza sus etiquetas cuando cambia el idioma. La biblioteca no incluye catálogos del producto.

## Controles

`AddButtonGroup({ Title, Values, Default, Flag, Icon, Callback })` ofrece opciones en una fila. `Values` admite textos o `{ Title, Value }`. El handle expone `Set(value, silent)`, `Get`, `SetTitle` y `SetVisible`. `Icon` utiliza el catálogo de iconos. Los toggles exponen también `SetVisible`; un toggle oculto queda fuera de la búsqueda.

`AddKeybind` acepta `Required`, `KeyboardOnly`, `ShowInList`, `ListeningText`, `ChangedCallback`, `MenuKey` y `KeepInsert`. Con `MenuKey = true` administra la tecla de menú. `KeepInsert = false` utiliza solo la tecla elegida; si se omite, conserva Insert como acceso adicional. `SetMenuKey(key, keepInsert)` ofrece el mismo comportamiento.

## Adaptación de la ventana principal

`CreateWindow` acepta `Responsive` (predeterminado `true`) y `SafeMargin` (predeterminado `12`). Respeta los insets de Roblox, limita el arrastre, ajusta la ventana al viewport mediante una escala exterior y conserva las animaciones interiores. En ventanas estrechas inicia la barra lateral colapsada y presenta las tarjetas por orden de creación en una columna.

`MobileButton = "Auto"` conserva el comportamiento original: aparece en dispositivos táctiles sin teclado. No se cambia la paleta de colores de los temas. Las ventanas auxiliares y overlays conservan sus opciones originales de tamaño y posición.
