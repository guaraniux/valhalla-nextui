# Localización compartida

Desde `1.3.5-valhalla.6`, la biblioteca incorpora catálogos `source/locales/es.lua` y `en.lua`. Sus textos cubren controles y paneles genéricos. La aplicación conserva sus propios mensajes, marca y reglas de persistencia.

## Proveedor

`NextUI:SetLocalization(provider)` conecta un objeto con estos métodos:

| Método | Contrato |
| --- | --- |
| `registerNamespace(name, catalogs)` | Registra tablas por idioma y devuelve una función de limpieza |
| `translate(key, values, fallback)` | Devuelve el texto resuelto; `values` contiene parámetros nombrados |
| `getLanguage()` | Devuelve el código activo |
| `subscribe(callback)` | Notifica cambios de idioma y devuelve una función de limpieza |

NextUI registra el namespace `ui`. El proveedor controla idioma, respaldo y diagnósticos. Debe existir antes de construir los controles. La biblioteca acepta un proveedor compartido con logs y otros servicios de la aplicación; no importa módulos del producto ni accede a sus archivos.

Una segunda conexión al mismo proveedor no duplica observadores. Una suscripción fallida retira el catálogo recién registrado y conserva el proveedor anterior. El cierre desconecta el proveedor y retira únicamente su registro `ui`. `SetLocalizer(callback)` sigue disponible para consumidores anteriores y sustituye el proveedor conectado.

## Claves y parámetros

`NextUI:Translate(key, values, fallback)` resuelve una clave completa como `app.settings.language`. `Localize(key, fallback, values)` conserva el contrato anterior y resuelve claves internas de `ui` cuando hay proveedor. Los IDs de temas, flags, valores seleccionados y nombres de ejecutores no se traducen.

```lua
NextUI:SetLocalization(localization)
local tab = window:AddTab({ TitleKey = "app.navigation.settings", Icon = "settings" })
local section = tab:AddSection({ TitleKey = "app.settings.general", Side = "Full" })
section:AddToggle({
    TitleKey = "app.settings.watermark",
    DescriptionKey = "app.settings.watermarkDescription",
    Flag = "app.watermark.enabled",
    Default = true,
})
```

Las claves no reemplazan las opciones de texto existentes. Una fila admite `TitleKey` y `DescriptionKey`; el grupo de botones y sus opciones admiten `TitleKey`. Las pestañas y secciones admiten `TitleKey`; la vista principal de subpestañas admite `MainNameKey` y `MainNameValues`, con respaldo `MainName` y etiqueta nativa Principal/Main; el pie de ventana admite `SubTitleKey` y `SubTitleValues`. Textbox y MultiSelect admiten `PlaceholderKey`; Dropdown lo aplica a su buscador; Keybind admite `ListeningTextKey`. Paragraph admite `TitleKey` y `ContentKey`. Los parámetros se pasan mediante el sufijo `Values`, por ejemplo `TitleValues = { count = 2 }`. Los textos declarativos conservan la capitalización del catálogo.

`NextUI:Message(key, fallback, values)` devuelve un descriptor para los textos de Label, Title, Paragraph y Dialog, y las opciones `ExitDialog.Title`, `Content`, `Confirm` y `Cancel`. Un diálogo admite además `TitleKey`, `ContentKey` y `TitleKey` en botones y checkbox. Usa `TitleKey` al declarar pestañas; un descriptor no es una tabla de opciones de pestaña.

## Actualización y cierre

Los vínculos actualizan texto, ayudas e índice de búsqueda sin cambiar flags ni invocar callbacks de negocio. Se ejecutan en orden de creación sobre una instantánea y toleran desconexiones durante una notificación. Los fallos de un vínculo se registran y no interrumpen los siguientes. `RefreshLocalization()` rechaza llamadas recursivas.

Los paneles abiertos de estilos, temas y favoritos se actualizan; la búsqueda recalcula resultados con los textos actuales. Los favoritos de controles declarativos usan una identidad estable derivada de pestaña, sección y flag o clave. Las claves heredadas del idioma actual o de construcción se migran cuando se abre Favoritos; las entradas desconocidas se conservan. Los controles sin claves declarativas mantienen su identidad anterior.

`BindLocalization(owner, callback)` permite enlazar metadatos adicionales. El callback se ejecuta al registrar y al cambiar idioma; la función devuelta cancela el vínculo. La destrucción del owner o de la biblioteca libera su conexión, incluso si el owner está separado de la GUI. Las notificaciones y logs son mensajes emitidos: conservan el idioma en que se generaron.

Sin proveedor, la biblioteca conserva los respaldos de texto de la API anterior. Sus catálogos viajan en el bundle y no requieren solicitudes HTTP adicionales. La biblioteca no interpreta reglas plurales ni formatos regionales complejos; el contrato de parámetros permite extender el proveedor cuando el producto los necesite.

## Verificación

`tests/Localization.luau` comprueba paridad de claves y parámetros, cobertura de claves nativas literales, rollback de proveedor, actualización de controles y paneles abiertos, búsqueda, tooltips, favoritos y limpieza. `tests/NavigationLocalization.luau` cubre creación colapsada, traducciones, iconos, renombrado y ancho de subpestañas. `tests/Search.luau` cubre placeholder colapsado, foco, toque/clic, cabecera estrecha y búsquedas acentuadas. `tests/SearchText.luau` comprueba offsets UTF-8. `tests/WindowComposition.luau` verifica la referencia PC/móvil `.17`. Estas pruebas usan servicios simulados; la revisión visual en ejecutores reales sigue siendo necesaria.

Desde `.17`, traducir con el sidebar colapsado conserva el nombre completo para su expansión. Las subpestañas recalculan etiquetas, anchos e insignias; el placeholder del buscador solo aparece expandido. La comparación ignora diferencias entre mayúsculas ASCII y Latin-1, incluidos ÁÉÍÓÚÜÑ; conserva acentos, puntuación literal y posiciones de bytes del texto original. No realiza normalización Unicode ni elimina diacríticos.

## Insignias y selecciones en .25

BadgeKey y BadgeValues traducen insignias de controles sin alterar TitleKey. ValueLabels permite etiquetas de Dropdown basadas en Message, manteniendo IDs estables en perfiles. SetValueLabels actualiza mapas dinámicos; las etiquetas abiertas y seleccionadas reaccionan al idioma. Label:Set sustituye el descriptor actual sin crear otro observador. Los textos y datos del juego siguen perteneciendo a la aplicación.

## Etiqueta superior en .26

CaptionKey/CaptionValues resuelven una etiqueta simple y reactiva en tarjetas de interruptores, encima de TitleKey. No crean una insignia. Los nombres de roles y sus traducciones siguen en los catálogos de cada aplicación; los IDs y flags se conservan. BadgeKey permanece como opción genérica independiente.
