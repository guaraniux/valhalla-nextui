"""Propósito: Empaqueta los módulos de NextUI en un archivo independiente."""
from pathlib import Path
import json
import re
from icon_assets import build_icon_module

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source"

def build_bundle() -> str:
    chunks = ["-- Generado por tools/build.py. No editar este archivo.", "local __modules = {}"]
    modules = {}
    for path in sorted(SOURCE.rglob("*.lua")):
        name = ".".join(path.relative_to(SOURCE).with_suffix("").parts)
        source = path.read_text(encoding="utf-8")
        if re.search(r"\bloadstring\s*\(", source):
            raise SystemExit(f"No se permite compilación remota: {path}")
        modules[name] = build_icon_module(ROOT) if name == "core.IconAssets" else source
    for name, source in modules.items():
        for dependency in re.findall(r'require\("([^"]+)"\)', source):
            if dependency not in modules:
                raise SystemExit(f"Dependencia ausente: {name} requiere {dependency}")
        chunks.append(f"__modules[{json.dumps(name)}] = function(require)\n{source.rstrip()}\nend")
    chunks.extend([
        "local __cache = {}",
        "local function require(name)",
        "    if __cache[name] ~= nil then return __cache[name] end",
        "    local factory = __modules[name]",
        '    if type(factory) ~= "function" then error("Unknown module: " .. tostring(name), 2) end',
        "    local result = factory(require)",
        "    __cache[name] = result",
        "    return result",
        "end",
        'return require("nextui")',
    ])
    return "\n\n".join(chunks) + "\n"

def main() -> None:
    destination = ROOT / "dist/nextui.lua"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(build_bundle(), encoding="utf-8", newline="\n")
    print(f"Built standalone NextUI: {destination}")

if __name__ == "__main__":
    main()
