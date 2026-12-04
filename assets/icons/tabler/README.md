# Catálogo Tabler mínimo

El catálogo actual contiene 45 iconos outline de [Tabler Icons](https://github.com/tabler/tabler-icons), fijados al commit `61253b1946364dd4bb187b423eb43ff5b52ed8fd`. Sustituye los 2533 registros anteriores. Solo se incluyen pictogramas utilizados por la aplicación o por controles y alternativas nativas actuales.

`manifest.json` conserva nombre, URL exacta, hash SVG, hash PNG y versión del renderer. `source/` contiene los SVG originales y `png/` sus PNG blancos de 48×48, con transparencia y trazo original. ImageColor3 aplica el tema. El aviso original se conserva en LICENSE.txt.

```powershell
npm ci --prefix tools/icons --ignore-scripts
npm run build --prefix tools/icons
python tools/build.py
python tools/check.py
```

Para incorporar otro icono, elegirlo explícitamente en Tabler, añadir su SVG y procedencia al manifiesto fijado, regenerar PNG y actualizar los consumidores y la prueba del tamaño del catálogo. El build rechaza hashes incorrectos, archivos ajenos al manifiesto y referencias nativas sin icono. No se descarga el catálogo completo ni se conservan alias Lucide.

El bundle incrusta únicamente los PNG declarados. IconStore escribe cada recurso cuando se solicita, con nombre `<icono>-<hash>.png`; reutiliza bytes válidos y reconstruye archivos dañados. La aplicación configura `IconsFolder = "Valhalla/assets/icons"`. Los SVG y las herramientas no se copian al Workspace del ejecutor. El logo de marca y las imágenes de contenido no forman parte de este catálogo de pictogramas.

Graphify indexa código, manifiesto referido y esta documentación. Los SVG y PNG de origen se excluyen como recursos de terceros verificados y representaciones duplicadas del catálogo; sus hashes y cobertura se verifican en las pruebas de assets.

La release `.18` añade magnet, chart-bar, shopping-bag-check y crosshair para recolección, estadísticas, bolsa llena y pistola. Se mantienen el mismo commit y renderer fijados; cada SVG y PNG tiene hash independiente.

La release `.19` incorpora gauge y chart-line. Conserva los nombres existentes, incluido crosshair para acciones de combate, y alcanza 40 recursos. No se incorpora el catálogo completo.

En `.20`, tractor sustituye a magnet por selección explícita del consumidor. Se conserva el mismo commit y renderer, y los hashes de ambos formatos se verifican en el build. Los recursos de magnet se retiran; el conjunto permanece en 40 iconos.

La release .21 incorpora coins, time-duration-45 y time-duration-60 desde el mismo commit fijado. Se retiran gauge y chart-line por falta de consumidores. El manifiesto registra los 41 recursos restantes, sus fuentes y hashes. No se modifican el renderer ni los tamaños de presentación.

La release .22 añade slice y shield desde el mismo commit y renderer fijados. Se retira crosshair porque su sección consumidora fue eliminada. El manifiesto contiene 42 nombres con hashes SVG y PNG. Los iconos de controles miden 16 píxeles en pantalla.

La release .25 incorpora crown, package y refresh, usados por progreso, inventario y sesión. El catálogo vigente contiene 45 recursos verificados y ningún alias adicional.
