#!/usr/bin/env node
/**
 * Genera el scaffolding de un episodio DCATV dentro del repo clonado.
 *
 * Uso (desde la raíz del repo clonado, por ejemplo dcatv_e2/):
 *   npm run new
 *   npm run new -- --title "Título del episodio"
 *   npm run new -- dcatv_e3 --title "Título del episodio"
 *
 * Por defecto usa el nombre de la carpeta como nombre del episodio.
 * Copia el contenido de .template/ a la raíz (sin borrar .template ni .git),
 * aplica el nombre del episodio y crea la estructura de carpetas.
 */
import { execFileSync } from "node:child_process";
import {
  cpSync,
  existsSync,
  readdirSync,
  readFileSync,
  rmSync,
  statSync,
} from "node:fs";
import { basename, dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const TEMPLATE_DIR = join(ROOT, ".template");

const args = process.argv.slice(2);
let episode = "";
let title = "";

for (let i = 0; i < args.length; i += 1) {
  const arg = args[i];
  if (arg === "-h" || arg === "--help") {
    console.log(`Uso: npm run new -- [episodio] [opciones]

Opciones:
  --title <texto>   Título legible del episodio (se guarda en meta.json)
  -h, --help        Mostrar esta ayuda

Ejemplos:
  npm run new
  npm run new -- --title "Título del episodio 2"
  npm run new -- dcatv_e3 --title "Título del episodio 3"

Si no se indica episodio, usa el nombre de la carpeta actual.`);
    process.exit(0);
  } else if (arg === "--title") {
    title = args[++i] || "";
  } else if (arg.startsWith("-")) {
    console.error(`Opción desconocida: ${arg}`);
    process.exit(1);
  } else if (!episode) {
    episode = arg;
  } else {
    console.error(`Argumento inesperado: ${arg}`);
    process.exit(1);
  }
}

if (!existsSync(TEMPLATE_DIR)) {
  console.error("No existe .template/ en esta carpeta.");
  process.exit(1);
}

if (existsSync(join(ROOT, "meta.json"))) {
  console.error(
    "Esta carpeta ya fue inicializada (existe meta.json). Usa el repo clonado limpio del template para crear otro episodio.",
  );
  process.exit(1);
}

if (!episode) episode = basename(ROOT);
if (!/^[a-z0-9][a-z0-9_-]*$/.test(episode)) {
  console.error(
    `Nombre de episodio inválido: ${episode}. Usa minúsculas, números, guion y guion bajo, o pásalo como argumento.`,
  );
  process.exit(1);
}

// Copiar el kit reutilizable desde .template a la raíz del proyecto.
for (const name of readdirSync(TEMPLATE_DIR)) {
  if (name === "new.mjs") continue;
  const source = join(TEMPLATE_DIR, name);
  const destination = join(ROOT, name);
  cpSync(source, destination, { recursive: true, force: true });
}
// La raíz no debe conservar una copia del runner del scaffold.
rmSync(join(ROOT, "new.mjs"), { force: true });

const initScript = join(ROOT, "scripts", "init-episode.mjs");
const initArgs = [initScript, episode];
if (title) initArgs.push("--title", title);

execFileSync(process.execPath, initArgs, { cwd: ROOT, stdio: "inherit" });

// Validación mínima de la estructura generada.
for (const dir of ["assets/audio", "assets/video/raw", "assets/video/edit", "assets/img/logos", "compositions", "refs", "promps", "renders", "scripts"]) {
  const full = join(ROOT, dir);
  if (!existsSync(full) || !statSync(full).isDirectory()) {
    console.error(`Falta la carpeta esperada: ${dir}`);
    process.exit(1);
  }
}

const pkg = JSON.parse(readFileSync(join(ROOT, "package.json"), "utf8"));
const meta = JSON.parse(readFileSync(join(ROOT, "meta.json"), "utf8"));
if (pkg.name !== episode || meta.id !== episode) {
  console.error("La metadata no se actualizó correctamente.");
  process.exit(1);
}

console.log("\nScaffolding listo.");
console.log("  .template/ se conserva oculto como fuente del scaffold.");
console.log("  Para actualizar el template: git pull (o git pull upstream main).");
console.log("\nSiguiente paso sugerido:");
console.log('  git add -A && git commit -m "Inicializa ' + episode + ' desde dcatv-template"');
