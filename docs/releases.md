# Publicar una versión

1. Editar únicamente `source/` en este repositorio. Aplicar nombres en inglés y comentarios nuevos en español con `Propósito:` o `Nota:`.
2. Actualizar `Version`, changelog y ejemplos de URL. Cambiar `ApiVersion` cuando se modifique un contrato incompatible.
3. Ejecutar `python tools/build.py` y `python tools/check.py`. Revisar la interfaz en Roblox PC y móvil cuando se cambien disposición o gestos.
4. Revisar el diff, confirmar que contiene únicamente la biblioteca y publicar commit, etiqueta y release nueva. No mover etiquetas publicadas.
5. Esperar a que jsDelivr sirva la URL de esa etiqueta y comparar su SHA-256 con `dist/nextui.lua`.
6. Actualizar `NEXTUI_SOURCE_URL` y `NEXTUI_API_VERSION` en la aplicación. Ejecutar su prueba de migración y regenerar su bundle.

Las fuentes modulares y el bundle generado se publican juntos. Graphify se regenera después de cambiar código o documentación. La extracción semántica puede realizarla el agente de la sesión; no requiere configurar una clave API.

Cuando cambien iconos, actualizar explícitamente el manifiesto y sus SVG, regenerar PNG con `npm run build --prefix tools/icons` y ejecutar el build y los contratos. Conservar procedencia y hash; no incorporar el catálogo completo.
