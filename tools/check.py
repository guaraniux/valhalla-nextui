"""Propósito: Verifica el bundle publicado y los contratos de la biblioteca."""
import subprocess

from build import ROOT, build_bundle


def main() -> None:
    if (ROOT / "dist/nextui.lua").read_bytes() != build_bundle().encode("utf-8"):
        raise SystemExit("El bundle está desactualizado. Ejecuta python tools/build.py.")
    subprocess.run(["lune", "run", "tests/Contract.luau"], cwd=ROOT, check=True)
    print("Bundle vigente y contratos aprobados.")


if __name__ == "__main__":
    main()
