# Valhalla NextUI

Fork de NextUI basado en `1.3.5`. Versión propia `1.3.5-valhalla.3`, contrato público `ApiVersion = 2`.

Este repositorio es la única fuente editable de la biblioteca. Contiene UI, iconos, NextNotify, herramientas y pruebas de contratos.

## Responsabilidades

La biblioteca administra controles, ventanas, temas, Glass, comportamiento táctil, traducciones internas mediante un traductor inyectado y limpieza de sus recursos. Expone valores genéricos para que cada aplicación pueda persistirlos. Los textos de producto, políticas, rutas, migraciones, identidad del ejecutor y ciclo de vida del hub pertenecen a la aplicación.

## Estructura

```text
source/
  nextui.lua              # Punto de entrada y composición
  appearance/             # Tema, Glass, desenfoque y preferencias
  controls/               # Un constructor por control y herramientas comunes
  core/                   # Eventos, primitivas, iconos y cierre
  notifications/          # API de notificaciones y NextNotify
  overlays/               # Watermark y lista de atajos
  persistence/            # Serialización, archivos opcionales y datos nativos
  windows/                # Ventana principal y ventanas auxiliares
tests/Contract.luau
tools/build.py
dist/nextui.lua
```

Los instaladores internos reciben un contexto con dependencias explícitas. Los controles reciben además el contexto de su contenedor. Todo se empaqueta en un solo archivo; el ejecutor no necesita `require` de archivos externos.

## Compilación y verificación

```powershell
python tools/build.py
python tools/check.py
```

La prueba inicia el bundle real con servicios simulados y comprueba eventos, apariencia, localización, serialización, teclas, silenciamiento y cierre repetido. La disposición y los gestos deben revisarse también en Roblox con PC y móvil.

## CDN versionado

```text
https://cdn.jsdelivr.net/gh/guaraniux/valhalla-nextui@v1.3.5-valhalla.3/dist/nextui.lua
```

Cada cambio publicado usa una etiqueta nueva. La aplicación fija la URL y valida `ApiVersion` antes de crear la interfaz. La biblioteca no descarga código remoto: incluye NextNotify e iconos; solo descarga imágenes externas cuando se solicitan.

Consulta [la API propia](docs/api.md), [el proceso de release](docs/releases.md) y [los cambios](CHANGELOG.md). La documentación original está en [diser.me/nextui](https://diser.me/nextui/) y anuncia `1.3.4`; este fork parte de la fuente `1.3.5`.

## Convenciones

Los módulos usan PascalCase, los directorios minúsculas y kebab-case y la entrada conserva `nextui.lua`. Las APIs de NextUI/Roblox y los identificadores heredados conservan sus nombres. El código propio usa camelCase; Python usa snake_case. Comentarios nuevos en español con `Propósito:` y `Nota:`. EditorConfig y StyLua 2.6.0 fijan cuatro espacios y LF. Ejecuta `stylua --check source tests` para comprobar el formato.

La auditoría verifica regresiones de perfiles, rangos, validación de teclas y cierre recuperable. Las pruebas usan servicios simulados; queda pendiente la comprobación visual en un ejecutor PC y móvil.
