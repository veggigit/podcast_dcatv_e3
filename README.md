# Template de episodio — Dale Color a Tu Vida (HyperFrames)

Template base para nuevos episodios de **Dale Color a Tu Vida** (`dcatv_e2`,
`dcatv_e3`, ...), construido a partir del proyecto `dcatv_e1`.

Incluye:

- La estructura HyperFrames del proyecto (`index.html`, `compositions/`, `assets/`, `DESIGN.md`, `MOTION.md`, `AGENTS.md`, `CLAUDE.md`).
- Las mismas skills de proyecto en `.agents/skills/` y `skills-lock.json`.
- La intro de marca (`intro.html`, `intro-collage.html` y sus wrappers standalone).
- El componente reutilizable de lower third (`lower-third.html`).
- Logos de marca en `assets/img/logos/`.
- Scripts para crear un episodio pasando el nombre como parámetro.
- Script y filtros de respaldo con `rclone` (Google Drive).

---

## 1. Requisitos

- Node.js >= 22 (el shell por defecto puede tener Node 18; exporta Node 22 antes de usar HyperFrames).
- FFmpeg.
- Git.
- opencode (para trabajar con el agente).
- rclone configurado con el remoto `gdrive-videos-podcast` (opcional, solo para Drive).

```bash
export PATH="$HOME/.nvm/versions/node/v22.23.5/bin:$PATH"
node -v
ffmpeg -version
```

---

## 2. Crear un episodio nuevo

### Opción A — script local (recomendada)

Desde esta carpeta (`~/projects/videos/podcast_dalecoloratuvida/dcatv-template`):

```bash
./scripts/new-episode.sh dcatv_e2
```

Crea `../dcatv_e2` (hermana de `dcatv-template`), copia el template sin `.git`
ni cachés, reemplaza los tokens, genera medios placeholder y deja un commit
inicial en Git.

Opciones útiles:

```bash
./scripts/new-episode.sh dcatv_e2 --title "Título del episodio 2"
./scripts/new-episode.sh dcatv_e2 --media main_e2
./scripts/new-episode.sh dcatv_e2 --base ~/projects/videos/podcast_dalecoloratuvida
./scripts/new-episode.sh dcatv_e2 --no-git --no-placeholders
```

El prefijo de medios (`--media`) se deduce automáticamente: `dcatv_e2` →
`main_e2`. Si el nombre no termina en `_eN`, el default es `main`.

También puedes hacerlo desde npm dentro del template:

```bash
npm run new -- dcatv_e2
```

### Opción B — clonar o usar como template de GitHub

Si subes este repo a GitHub y lo marcas como **Template repository**, crea el
episodio con:

```bash
gh repo create dcatv_e2 --template veggigit/dcatv-template --private
git clone git@github.com:veggigit/dcatv_e2.git
cd dcatv_e2
export PATH="$HOME/.nvm/versions/node/v22.23.5/bin:$PATH"
npm run init -- dcatv_e2
```

`npm run init -- dcatv_e2` hace lo mismo que el script local sobre la carpeta
actual: reemplaza `__EPISODE__` y `__MEDIA__`, actualiza `package.json` y
`meta.json`, crea carpetas y genera placeholders.

No ejecutes `init` directamente dentro de `dcatv-template`: ese directorio debe
quedar como plantilla sin inicializar.

---

## 3. Qué hace el script de inicialización

`scripts/init-episode.mjs`:

1. Valida el nombre del episodio (`^[a-z0-9][a-z0-9_-]*$`).
2. Calcula el prefijo de medios (`main_e2` para `dcatv_e2`).
3. Reemplaza los marcadores de episodio y prefijo de medios en los archivos de texto.
4. Actualiza `package.json` (`name`) y `meta.json` (`id`, `name`, `createdAt`, `title` opcional).
5. Crea `assets/video`, `assets/audio`, `assets/img`, `compositions`, `promps` y `renders`.
6. Si ffmpeg está disponible, genera **placeholders** para que `npm run check` pase antes de tener los medios reales:
   - `assets/video/<media>.mp4` — 12 s, negro, 1920x1080, 30 fps.
   - `assets/audio/<media>_clean.flac` — 12 s de silencio, 48 kHz estéreo.
   - `assets/audio/bgm_option3_<episodio>.flac` — 12 s de silencio.
   - `assets/img/podcast_first_frame.png` — poster 2704x1520.

Los placeholders no se sobrescriben si ya existen. Reemplázalos por los medios
reales del episodio; no son contenido final.

---

## 4. Estructura del proyecto

```text
dcatv_e2/
├── .agents/skills/              # skills de proyecto (HyperFrames, motion, media, etc.)
├── AGENTS.md                    # instrucciones para el agente (HyperFrames)
├── CLAUDE.md
├── DESIGN.md                    # reglas de banners, logos y estilo
├── MOTION.md                    # skills y recursos permitidos
├── README.md
├── RCLONE_SYNC.md               # guía de respaldo en Google Drive
├── assets/
│   ├── audio/                   # voz limpia (FLAC), BGM, transcripciones
│   ├── img/logos/               # logos de marca versionados en Git
│   └── video/                   # video principal y material fuente
├── compositions/
│   ├── intro.html               # intro de marca (collage)
│   ├── intro-collage.html
│   ├── intro-standalone.html
│   ├── intro-collage-standalone.html
│   └── lower-third.html         # banner reutilizable (Anfitriona/Invitada/Dato)
├── scripts/
│   ├── new-episode.sh           # crea una carpeta de episodio hermana
│   └── init-episode.mjs         # inicializa tokens, metadata y placeholders
├── promps/                      # briefs y prompts del episodio
├── rclone-sync.sh               # sincronización con Drive
├── rclone-filter
├── rclone-upload.filter
├── hyperframes.json
├── index.html                   # timeline raíz del episodio
├── meta.json
├── package.json
└── skills-lock.json
```

---

## 5. Flujo de trabajo del episodio

1. Crear el episodio con `./scripts/new-episode.sh dcatv_e2`.
2. Colocar los medios reales:
   - Video: `assets/video/main_e2.mp4`
   - Voz limpia: `assets/audio/main_e2_clean.flac`
   - BGM: `assets/audio/bgm_option3_dcatv_e2.flac` (u opción elegida)
3. Ajustar `index.html`: duración total, `data-start`, `data-duration`, tracks y `src`.
4. Editar `DESIGN.md` si el episodio necesita variaciones visuales (mantener reglas de logos).
5. Ejecutar check y revisar fotogramas:

```bash
export PATH="$HOME/.nvm/versions/node/v22.23.5/bin:$PATH"
npm run check
npx hyperframes snapshot --at 1,6,10
```

6. Preview y render:

```bash
npx hyperframes preview --background
npx hyperframes render --quality delivery
```

Los scripts de `package.json` fijan `hyperframes@0.9.70` para que el render sea
reproducible. `npx hyperframes` sin versión usaría la última publicada.

---

## 6. Audio: buenas prácticas

- Mantener la voz principal en **FLAC sin pérdida** cuando exista maestro limpio.
- No usar el audio crudo del video si tiene ruido; usar la pista limpia separada.
- Para música de fondo, preferir archivos sin pérdida y evitar limitadores o
  compresores agresivos que alteren los picos.
- Si se arma un loop de BGM, usar micro-crossfades en el límite musical correcto
  y verificar que no haya silencios ni clics en las transiciones.
- Calibrar `data-volume` de `#bgm` según el loudness integrado del archivo para
  que quede muy sutil bajo la voz.
- Si se usa música con licencia CC BY, incluir la atribución completa en la
  descripción o créditos del video publicado.

---

## 7. Respaldo con Google Drive (`rclone`)

El script `rclone-sync.sh` usa el remoto `gdrive-videos-podcast` y la carpeta
`podcast_dalecoloratuvida`:

```bash
./rclone-sync.sh -d DOWNLOAD -f dcatv_e2
./rclone-sync.sh -d DOWNLOAD -f dcatv_e2 -c audio
./rclone-sync.sh -d UPLOAD -f dcatv_e2
./rclone-sync.sh -d UPLOAD -f dcatv_e2 -c renders
```

Por defecto hace **dry-run**; agrega `-y` para ejecutar la transferencia real.
La guía completa está en `RCLONE_SYNC.md`.

Git versiona código, skills, prompts, composiciones y logos; los medios pesados
(`assets/video`, `assets/audio`, imágenes grandes) quedan ignorados y se
respaldan en Drive.
