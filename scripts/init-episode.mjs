#!/usr/bin/env node
/**
 * Inicializa un episodio DCATV a partir del template.
 *
 * Uso:
 *   npm run init -- dcatv_e2
 *   npm run init -- dcatv_e2 --media main_e2 --no-placeholders
 *
 * Reemplaza los tokens __EPISODE__ y __MEDIA__, actualiza package.json/meta.json,
 * crea las carpetas de assets y, si ffmpeg está disponible, genera medios
 * placeholder (video negro, audio silencioso y poster) para que el proyecto
 * arranque con `npm run check` en verde hasta reemplazarlos por los reales.
 */
import { execFileSync } from "node:child_process";
import {
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  statSync,
  writeFileSync,
} from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");

function usage(exitCode = 1) {
  console.log(`Uso: npm run init -- <episodio> [opciones]

Opciones:
  --media <prefijo>   Prefijo de archivos de video/audio (default: main_eN si el
                      episodio termina en _eN; si no, main)
  --title <texto>     Título legible del episodio (se guarda en meta.json)
  --no-placeholders   No generar medios placeholder con ffmpeg
  --force             Permite reinicializar aunque el proyecto ya tenga id
  -h, --help          Mostrar esta ayuda

Ejemplos:
  npm run init -- dcatv_e2
  npm run init -- dcatv_e3 --media main_e3
`);
  process.exit(exitCode);
}

const args = process.argv.slice(2);
if (args.length === 0 || args.includes("-h") || args.includes("--help")) usage(args.length ? 0 : 1);

let episode = "";
let media = "";
let title = "";
let makePlaceholders = true;
let force = false;

for (let i = 0; i < args.length; i += 1) {
  const arg = args[i];
  if (arg === "--media") {
    media = args[++i] || "";
  } else if (arg === "--title") {
    title = args[++i] || "";
  } else if (arg === "--no-placeholders") {
    makePlaceholders = false;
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

if (!media) {
  const match = episode.match(/_e(\d+)$/);
  media = match ? `main_e${match[1]}` : "main";
}
if (!/^[a-z0-9][a-z0-9_-]*$/.test(media)) {
  console.error(`Prefijo de medios inválido: ${media}`);
  process.exit(1);
}

const replacements = [
  ["__EPISODE__", episode],
  ["__MEDIA__", media],
];

const SKIP_DIRS = new Set([
  ".git",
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
    const rel = relative(ROOT, full);
    const st = statSync(full);
    if (st.isDirectory()) {
      if (SKIP_DIRS.has(name)) continue;
      walk(full);
      continue;
    }
    const ext = name.includes(".") ? `.${name.split(".").pop().toLowerCase()}` : "";
    if (!TEXT_EXTENSIONS.has(ext) && name !== ".gitignore") continue;
    let text = readFileSync(full, "utf8");
    let next = text;
    for (const [from, to] of replacements) next = next.split(from).join(to);
    if (next !== text) {
      writeFileSync(full, next);
      changed += 1;
    }
  }
}
walk(ROOT);

// package.json: nombre del proyecto
const packagePath = join(ROOT, "package.json");
const pkg = JSON.parse(readFileSync(packagePath, "utf8"));
pkg.name = episode;
writeFileSync(packagePath, `${JSON.stringify(pkg, null, 2)}\n`);

// meta.json: id, nombre, título y fecha
const meta = JSON.parse(readFileSync(metaPath, "utf8"));
meta.id = episode;
meta.name = episode;
if (title) meta.title = title;
meta.createdAt = new Date().toISOString();
writeFileSync(metaPath, `${JSON.stringify(meta, null, 2)}\n`);

// Carpetas de trabajo
for (const dir of ["assets/video", "assets/audio", "assets/img", "compositions", "promps", "renders"]) {
  mkdirSync(join(ROOT, dir), { recursive: true });
}

function ffmpegAvailable() {
  try {
    execFileSync("ffmpeg", ["-version"], { stdio: "ignore" });
    return true;
  } catch {
    return false;
  }
}

if (makePlaceholders && ffmpegAvailable()) {
  const video = join(ROOT, "assets/video", `${media}.mp4`);
  const voice = join(ROOT, "assets/audio", `${media}_clean.flac`);
  const bgm = join(ROOT, "assets/audio", `bgm_option3_${episode}.flac`);
  const poster = join(ROOT, "assets/img", "podcast_first_frame.png");

  if (!existsSync(video)) {
    execFileSync(
      "ffmpeg",
      [
        "-hide_banner", "-loglevel", "error", "-y",
        "-f", "lavfi", "-i", "color=c=0x0f0f14:s=1920x1080:r=30:d=12",
        "-an", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "veryfast",
        "-crf", "35", "-movflags", "+faststart", video,
      ],
      { stdio: "inherit" },
    );
  }

  for (const file of [voice, bgm]) {
    if (!existsSync(file)) {
      execFileSync(
        "ffmpeg",
        [
          "-hide_banner", "-loglevel", "error", "-y",
          "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo",
          "-t", "12", "-c:a", "flac", "-sample_fmt", "s32", file,
        ],
        { stdio: "inherit" },
      );
    }
  }

  if (!existsSync(poster)) {
    execFileSync(
      "ffmpeg",
      [
        "-hide_banner", "-loglevel", "error", "-y",
        "-f", "lavfi", "-i", "color=c=0x0f0f14:s=2704x1520",
        "-frames:v", "1", poster,
      ],
      { stdio: "inherit" },
    );
  }
}

console.log(`\nEpisodio inicializado: ${episode}`);
console.log(`Prefijo de medios:     ${media}`);
console.log(`Archivos actualizados: ${changed}`);
console.log("\nSiguientes pasos:");
console.log(`  1. Reemplaza los placeholders en assets/video/${media}.mp4 y assets/audio/${media}_clean.flac`);
console.log(`     (y ${"assets/audio/bgm_option3_"}${episode}.flac si usas música de fondo).`);
console.log("  2. Ajusta duración, data-start y tracks en index.html.");
console.log("  3. Ejecuta: PATH=\"$HOME/.nvm/versions/node/v22.23.5/bin:$PATH\" npm run check");
