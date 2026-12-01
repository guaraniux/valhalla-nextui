"""Propósito: Valida el catálogo mínimo Tabler e incrusta sus PNG sin un decodificador runtime."""
import hashlib
import json
import re
from pathlib import Path


def build_icon_module(root: Path) -> str:
    folder = root / "assets/icons/tabler"
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    names = [icon["name"] for icon in manifest["icons"]]
    if names != sorted(set(names)):
        raise ValueError("Los iconos deben estar ordenados y no repetirse.")
    required = set()
    for path in (root / "source").rglob("*.lua"):
        source = path.read_text(encoding="utf-8")
        for expression in re.findall(r'\bIcon\([^,]+,\s*([^,]+)', source, re.S):
            required.update(re.findall(r'"([a-z0-9-]+)"', expression))
        for pattern in [
            r'\b(?:Icon|PlaceholderIcon)\s*=\s*"([a-z0-9-]+)"',
            r'\bcontrol\("([a-z0-9-]+)"',
            r'\bswitchRow\([^,]+,\s*"([a-z0-9-]+)"',
            r'\bresolveIcon\("([a-z0-9-]+)"',
            r'IconAssets\["([a-z0-9-]+)"\]',
        ]:
            required.update(re.findall(pattern, source, re.S))
        for table in re.findall(r'(?:IntroFallbackIcons|notificationIcons)\s*=\s*\{([^}]+)\}', source):
            required.update(re.findall(r'"([a-z0-9-]+)"', table))
    if required - set(names):
        raise ValueError(f"Faltan iconos usados: {sorted(required - set(names))}")
    for kind, suffix in [("source", ".svg"), ("png", ".png")]:
        if {path.stem for path in (folder / kind).glob("*" + suffix)} != set(names):
            raise ValueError("Hay iconos fuera del catálogo declarado.")
    lines = ["-- Generado desde el catálogo mínimo Tabler; no editar.", "return { assets = {"]
    for icon in manifest["icons"]:
        name = icon["name"]
        source = (folder / "source" / (name + ".svg")).read_bytes()
        data = (folder / "png" / (name + ".png")).read_bytes()
        if hashlib.sha256(source).hexdigest() != icon["svgSha256"] or hashlib.sha256(data).hexdigest() != icon["pngSha256"]:
            raise ValueError(f"Icono modificado sin regenerar: {name}")
        if not data.startswith(b"\x89PNG\r\n\x1a\n"):
            raise ValueError(f"PNG inválido: {name}")
        encoded = "".join(f"\\{byte:03d}" for byte in data)
        file_name = name + "-" + icon["pngSha256"][:12] + ".png"
        lines.append(f'    ["{name}"] = {{ fileName = "{file_name}", data = "{encoded}" }},')
    lines.append("} }")
    return "\n".join(lines) + "\n"
