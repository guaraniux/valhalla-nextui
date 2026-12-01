// Propósito: Renderiza únicamente los SVG Tabler declarados y verifica su procedencia.
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { Resvg } = require("@resvg/resvg-js");
const root = path.resolve(__dirname, "../..");
const folder = path.join(root, "assets/icons/tabler");
const manifestPath = path.join(folder, "manifest.json");
const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
const digest = (data) => crypto.createHash("sha256").update(data).digest("hex");
for (const icon of manifest.icons) {
  const svg = fs.readFileSync(path.join(folder, "source", `${icon.name}.svg`));
  if (digest(svg) !== icon.svgSha256) throw new Error(`SVG modificado: ${icon.name}`);
  const png = new Resvg(svg.toString("utf8").replaceAll("currentColor", "#ffffff"), {
    fitTo: { mode: "width", value: manifest.renderer.width },
  }).render().asPng();
  icon.pngSha256 = digest(png);
  fs.writeFileSync(path.join(folder, "png", `${icon.name}.png`), png);
}
fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + "\n");
console.log(`${manifest.icons.length} iconos Tabler generados y verificados.`);
