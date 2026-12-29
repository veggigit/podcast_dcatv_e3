#!/usr/bin/env node
/**
 * Inicializa un episodio DCATV a partir del brand kit / scaffold.
 *
 * Uso:
 *   npm run init -- dcatv_e2
 *   npm run init -- dcatv_e2 --title "Título del episodio"
 *
 * Reemplaza el marcador __EPISODE__, actualiza package.json y meta.json y crea
 * la estructura de carpetas del episodio. No genera index.html, timeline ni
 * medios placeholder: la composición se construye desde cero para cada episodio.
 */
import {
  mkdirSync,
  readFileSync,
  readdirSync,
  statSync,
  writeFileSync,
} from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");

function usage(exitCode = 1) {
  console.log(`Uso: npm run init -- <episodio> [opciones]

Opciones:
  --title <texto>   Título legible del episodio (se guarda en meta.json)
  --force           Permite reinicializar aunque el proyecto ya tenga id
  -h, --help        Mostrar esta ayuda

Ejemplos:
  npm run init -- dcatv_e2
  npm run init -- dcatv_e2 --title "Título del episodio 2"
`);
  process.exit(exitCode);
}

const args = process.argv.slice(2);
if (args.length === 0 || args.includes("-h") || args.includes("--help")) usage(args.length ? 0 : 1);

let episode = "";
let title = "";
let force = false;

for (let i = 0; i < args.length; i += 1) {
  const arg = args[i];
  if (arg === "--title") {
    title = args[++i] || "";
  } else if (arg === "--force") {
    force = true;
  } else if (arg.startsWith("-")) {
    console.error(`Opción desconocida: ${arg}`);
    usage();
  } else if (!episode) {
    episode = arg;
  } else {
    console.error(`Argumento inesperado: ${arg}`);
    usage();
  }
}

if (!episode) {
  console.error("Falta el nombre del episodio.");
  usage();
}
if (!/^[a-z0-9][a-z0-9_-]*$/.test(episode)) {
  console.error(`Nombre de episodio inválido: ${episode}. Usa minúsculas, números, guion y guion bajo.`);
  process.exit(1);
}

const metaPath = join(ROOT, "meta.json");
const currentMeta = JSON.parse(readFileSync(metaPath, "utf8"));
if (currentMeta.id && !currentMeta.id.startsWith("__") && currentMeta.id !== episode && !force) {
  console.error(
    `Este proyecto ya está inicializado como "${currentMeta.id}". Usa --force si realmente quieres reinicializarlo como "${episode}".`,
  );
  process.exit(1);
}

function deriveMedia(episodeName) {
  const match = episodeName.match(/(?:^|_)e(\d+)$/i);
  return match ? `main_e${match[1]}` : `main_${episodeName}`;
}

const replacements = [
  ["__EPISODE__", episode],
  ["__MEDIA__", deriveMedia(episode)],
];

const SKIP_DIRS = new Set([
  ".git",
  ".template",
  "node_modules",
  ".agents",
  ".hyperframes",
  ".cache",
  "tmp",
  ".transcode-cache",
  ".waveform-cache",
  ".thumbnails",
  ".media",
  "scripts",
  "renders",
  "assets",
  "refs",
]);
const TEXT_EXTENSIONS = new Set([
  ".md",
  ".html",
  ".json",
  ".sh",
  ".txt",
  ".css",
  ".js",
  ".mjs",
  ".filter",
]);

let changed = 0;
function walk(dir) {
  for (const name of readdirSync(dir)) {
    const full = join(dir, name);
    const st = statSync(full);
    if (st.isDirectory()) {
      if (SKIP_DIRS.has(name)) continue;
      walk(full);
      continue;
    }
    const ext = name.includes(".") ? `.${name.split(".").pop().toLowerCase()}` : "";
    if (!TEXT_EXTENSIONS.has(ext) && name !== ".gitignore") continue;
    const text = readFileSync(full, "utf8");
    let next = text;
    for (const [from, to] of replacements) next = next.split(from).join(to);
    if (next !== text) {
      writeFileSync(full, next);
      changed += 1;
    }
  }
}
walk(ROOT);

const packagePath = join(ROOT, "package.json");
const pkg = JSON.parse(readFileSync(packagePath, "utf8"));
pkg.name = episode;
writeFileSync(packagePath, `${JSON.stringify(pkg, null, 2)}\n`);

const meta = JSON.parse(readFileSync(metaPath, "utf8"));
meta.id = episode;
meta.name = episode;
if (title) meta.title = title;
meta.createdAt = new Date().toISOString();
writeFileSync(metaPath, `${JSON.stringify(meta, null, 2)}\n`);

for (const dir of [
  "assets/audio",
  "assets/video/raw",
  "assets/video/edit",
  "assets/img/logos",
  "compositions",
  "refs",
  "promps",
  "renders",
]) {
  mkdirSync(join(ROOT, dir), { recursive: true });
}

console.log(`\nEpisodio inicializado: ${episode}`);
console.log(`Archivos actualizados: ${changed}`);
console.log("\nEstructura creada:");
console.log("  assets/audio/        audio, voz, música, SFX y transcripciones");
console.log("  assets/video/        video principal e intro.mp4");
console.log("  assets/video/raw/    material original descargado de Drive");
console.log("  assets/video/edit/   exportaciones/archivos intermedios de edición");
console.log("  assets/img/          imágenes, posters y capturas");
console.log("  compositions/        composiciones reutilizables (lower-third.html)");
console.log("  refs/                referencias gráficas y de movimiento");
console.log("  promps/              prompts y briefs de producción");
console.log("  renders/             renders finales");
console.log("\nSiguientes pasos:");
console.log("  1. Agrega los medios reales en assets/video, assets/audio y assets/img.");
console.log("  2. Coloca la intro renderizada en assets/video/intro.mp4.");
console.log("  3. Crea index.html y la timeline desde cero para este episodio.");
console.log("  4. Ejecuta: PATH=\"$HOME/.nvm/versions/node/v22.23.5/bin:$PATH\" npm run check");
