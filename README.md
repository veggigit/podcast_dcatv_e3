# Scaffold / brand kit — Dale Color a Tu Vida (HyperFrames)

Base desacoplada para crear episodios nuevos de **Dale Color a Tu Vida**
(`dcatv_e2`, `dcatv_e3`, ...), construida a partir de `dcatv_e1`.

No es un episodio de ejemplo: **no incluye `index.html`, timeline, duración fija,
música, video principal ni textos de episodio**. Cada episodio se compone desde
cero con su propia información, tiempos, medios y música. Lo que sí se reutiliza
es el sistema de marca y la estructura de trabajo:

- Skills de proyecto (`.agents/skills/` y `skills-lock.json`).
- `DESIGN.md`, `MOTION.md`, `AGENTS.md` y `CLAUDE.md`.
- Logos de marca en `assets/img/logos/`.
- Componente reutilizable `compositions/lower-third.html` (solo diseño; la info y
  los tiempos se definen en cada episodio).
- Estructura de carpetas, `rclone` y documentación de producción.
- La intro se reutiliza como **video renderizado** `assets/video/intro.mp4`, que
  se agrega al episodio; no se reconstruye desde HTML en cada capítulo.

---

## 1. Crear un episodio nuevo

El comando instalado en `~/.local/bin` funciona desde cualquier carpeta, sin
entrar al scaffold:

```bash
new-dcatv-episode dcatv_e2
```

Opciones:

```bash
new-dcatv-episode dcatv_e2 --title "Título del episodio 2"
new-dcatv-episode dcatv_e2 --base ~/projects/videos/podcast_dalecoloratuvida
new-dcatv-episode dcatv_e2 --no-git
```

El comando:

1. Copia la capa reutilizable del scaffold (sin `.git` ni cachés).
2. Aplica el nombre del episodio en la metadata y la configuración.
3. Actualiza `package.json` y `meta.json`.
4. Crea las carpetas de la estructura (`assets/audio`, `assets/video/raw`,
   `assets/video/edit`, `assets/img/logos`, `compositions`, `refs`, `promps`,
   `renders`).
5. Inicializa un repositorio Git con commit inicial.

No genera medios placeholder, `index.html` ni timeline.

### Alternativa: usar el repo como template de GitHub

Si publicas este repo como **Template repository**, clona la copia generada y
ejecuta dentro de ella:

```bash
npm run init -- dcatv_e2 --title "Título del episodio 2"
```

`npm run init -- <episodio>` aplica el nombre, actualiza la metadata y crea la
misma estructura de carpetas.

No ejecutes `init` directamente dentro de `dcatv-template`: ese directorio debe
quedar como plantilla sin inicializar.

---

## 2. Estructura de carpetas y para qué sirve cada una

```text
dcatv_e2/
├── .agents/skills/          # Skills de proyecto que usa opencode/agente.
├── assets/
│   ├── audio/               # Voz/audio limpio, música de fondo (BGM), SFX y
│   │                        # transcripciones. Se respalda en Drive.
│   ├── img/                 # Imágenes, posters, capturas y recursos gráficos.
│   │   └── logos/           # Logos de marca (SVG); se versionan en Git.
│   └── video/               # Video principal, intro.mp4 y material audiovisual.
│       ├── raw/             # Material original descargado de Drive (GoPro/raw).
│       └── edit/            # Exportaciones o archivos intermedios de edición.
├── compositions/            # Componentes reutilizables de HyperFrames.
│   └── lower-third.html     # Diseño base de lower thirds con variables.
├── refs/                    # Referencias gráficas y de movimiento (moodboards,
│                            # capturas, ejemplos). No son medios finales.
├── promps/                  # Prompts y briefs de producción del episodio.
├── scripts/                 # Scripts de scaffold/init.
├── renders/                 # Renders finales y entregables. Se respalda en Drive.
├── AGENTS.md                # Instrucciones para el agente HyperFrames.
├── CLAUDE.md
├── DESIGN.md                # Reglas de diseño: banners, logos, animación.
├── MOTION.md                # Skills y recursos permitidos.
├── RCLONE_SYNC.md           # Guía de respaldo/sincronización con Google Drive.
├── hyperframes.json         # Configuración HyperFrames.
├── index.html               # NO viene en el scaffold: se crea desde cero por episodio.
├── meta.json                # id/nombre/fecha/título del episodio.
├── package.json             # Scripts de HyperFrames fijados a 0.9.70.
├── rclone-sync.sh           # Script de descarga/subida a Google Drive.
├── rclone-filter            # Filtro de exclusión para descargas.
└── rclone-upload.filter     # Filtro de subida (assets/ + renders/).
```

Notas:

- `assets/audio`, `assets/video` y `assets/img` siguen la misma estructura que
  Google Drive (`podcast_dalecoloratuvida/<episodio>/assets/...`).
- `refs/` es local y no forma parte del filtro de subida de Drive; si contiene
  referencias pesadas, respáldalas aparte.
- `index.html` y las composiciones específicas del episodio se escriben desde
  cero. El único HTML que se reutiliza es el componente de lower third.

---

## 3. Flujo de trabajo de un episodio

1. Crear el episodio con `new-dcatv-episode dcatv_e2 --title "..."`.
2. Agregar los medios reales:
   - Video principal: `assets/video/...`
   - Audio/voz limpia: `assets/audio/...`
   - Música/SFX: `assets/audio/...`
   - Intro renderizada: `assets/video/intro.mp4`
   - Referencias visuales: `refs/...`
3. Agregar/actualizar la transcripción si corresponde.
4. Pedir al agente que cree `index.html` y la timeline **desde cero** usando:
   - `DESIGN.md`, `MOTION.md`, `AGENTS.md` y skills;
   - los medios reales y su duración;
   - el componente `compositions/lower-third.html` con la información y tiempos
     propios del episodio;
   - `assets/video/intro.mp4` como intro cuando corresponda.
5. Validar y revisar:

```bash
export PATH="$HOME/.nvm/versions/node/v22.23.5/bin:$PATH"
npm run check
npx --yes hyperframes@0.9.70 snapshot --at 1,6,10
```

6. Preview y render:

```bash
npx hyperframes preview --background
npx hyperframes render --quality delivery
```

Los scripts de `package.json` fijan `hyperframes@0.9.70` para renders
reproducibles.

---

## 4. Audio y medios

- Mantener la voz principal en **FLAC sin pérdida** cuando exista maestro limpio.
- No usar el audio crudo del video si tiene ruido; usar la pista limpia separada.
- Para música de fondo, preferir archivos sin pérdida y evitar limitadores o
  compresores agresivos que alteren los picos.
- Si se arma un loop de BGM, usar micro-crossfades en el límite musical correcto
  y verificar que no haya silencios ni clics en las transiciones.
- Calibrar `data-volume` de `#bgm` según el loudness integrado del archivo para
  que quede sutil bajo la voz.
- Si se usa música con licencia CC BY, incluir la atribución completa en la
  descripción o créditos del video publicado.
- La intro va como archivo renderizado `assets/video/intro.mp4`, no como HTML
  reconstruido en cada episodio.

---

## 5. Respaldo con Google Drive (`rclone`)

El script usa el remoto `gdrive-videos-podcast` y la carpeta
`podcast_dalecoloratuvida`, respetando la estructura `assets/` + `renders/`:

```bash
./rclone-sync.sh -d DOWNLOAD -f dcatv_e2
./rclone-sync.sh -d DOWNLOAD -f dcatv_e2 -c audio -y
./rclone-sync.sh -d UPLOAD -f dcatv_e2
./rclone-sync.sh -d UPLOAD -f dcatv_e2 -c renders -y
```

Por defecto hace **dry-run**; agrega `-y` para transferir de verdad. La guía
completa está en `RCLONE_SYNC.md`.

Git versiona código, skills, prompts, composiciones reutilizables, logos y
referencias livianas; los medios pesados de `assets/` y `renders/` se respaldan
en Drive.
