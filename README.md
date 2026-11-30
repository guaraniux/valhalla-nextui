# Valhalla NextUI

Standalone, locally maintained NextUI fork for Valhalla. This repository contains only the UI library, its required source dependencies, and the bundler. It does not contain Valhalla application code.

The source is based on NextUI `1.3.5`. Local extensions include runtime localization hooks, title updates, `AddButtonGroup`, and visibility controls.

## Build

Run from the repository root:

```powershell
python tools/build.py
```

The build writes `dist/nextui.lua`, a single Lua module that returns the NextUI API and includes the icon catalog and notification module.

## Versioned CDN URL

Use a Git tag to pin the library version:

```text
https://cdn.jsdelivr.net/gh/guaraniux/valhalla-nextui@v1.3.5-valhalla.1/dist/nextui.lua
```

Update the tag after publishing each reviewed release.
