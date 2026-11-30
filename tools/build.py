"""-- Propósito: Empaqueta NextUI y sus dependencias en un módulo independiente."""
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
MODULES = (
    ("vendor.NextUI.icons", ROOT / "source" / "icons.lua"),
    ("vendor.NextNotify.notify", ROOT / "source" / "notify.lua"),
    ("vendor.NextUI.source", ROOT / "source" / "nextui.lua"),
)
REMOTE_CODE_PATTERN = re.compile(r"\bloadstring\s*\(", re.IGNORECASE)


def build_bundle() -> str:
    chunks = ["-- Generado por tools/build.py. No editar este archivo.", "local __modules = {}"]
    for name, path in MODULES:
        source = path.read_text(encoding="utf-8")
        if REMOTE_CODE_PATTERN.search(source):
            raise SystemExit(f"No se permite ejecución de código remoto: {path.relative_to(ROOT)}")
        chunks.append(f"__modules[{name!r}] = function(require)\n{source.rstrip()}\nend")

    chunks.extend(
        [
            "local __cache = {}",
            "local function require(name)",
            "    if __cache[name] ~= nil then return __cache[name] end",
            "    local factory = __modules[name]",
            '    if type(factory) ~= "function" then error("Unknown module: " .. tostring(name), 2) end',
            "    local result = factory(require)",
            "    __cache[name] = result",
            "    return result",
            "end",
            'return require("vendor.NextUI.source")',
        ]
    )
    return "\n\n".join(chunks) + "\n"


def main() -> None:
    destination = ROOT / "dist" / "nextui.lua"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(build_bundle(), encoding="utf-8", newline="\n")
    print(f"Built standalone NextUI: {destination}")


if __name__ == "__main__":
    main()
