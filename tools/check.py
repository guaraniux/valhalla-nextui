"""Propósito: Verifica el bundle publicado y los contratos de la biblioteca."""
import subprocess

from build import ROOT, build_bundle


def main() -> None:
    if (ROOT / "dist/nextui.lua").read_bytes() != build_bundle().encode("utf-8"):
        raise SystemExit("El bundle está desactualizado. Ejecuta python tools/build.py.")
    for path in sorted((ROOT / "tests").glob("*.luau")):
        subprocess.run(["lune", "run", str(path.relative_to(ROOT))], cwd=ROOT, check=True)
    print("Bundle vigente y contratos aprobados.")


if __name__ == "__main__":
    main()
