# Episodio DCATV — HyperFrames

Proyecto de episodio de **Dale Color a Tu Vida** (`dcatv_e2`, `dcatv_e3`, ...),
generado desde el template `dcatv-template`.

Este proyecto no incluye `index.html`, timeline, duración fija, video principal,
audio, música ni textos de episodio. La composición se construye desde cero para
este capítulo usando los medios reales y la capa reutilizable de marca.

La capa reutilizable (skills, logos, `DESIGN.md`, `MOTION.md`, componente
`lower-third.html`, scripts) vive en `.template/` de forma oculta. No edites
`.template/` para trabajo del episodio: es la copia fuente del scaffold y sirve
para traer actualizaciones del template.

---

## 1. Estructura de carpetas y para qué sirve cada una

```text
dcatv_e2/
├── .template/               # Copia oculta del scaffold original; fuente editable
│                            # y actualizable desde GitHub (no es contenido del episodio).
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
├── scripts/                 # Scripts de inicialización del scaffold.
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
- `index.html` y las composiciones específicas del episodio se escriben desde
  cero. El único HTML que se reutiliza es el componente de lower third.
- La intro se reutiliza renderizada como `assets/video/intro.mp4`.
- `.template/` contiene la misma capa base (skills, logos, componente, docs,
  scripts) sin el trabajo del episodio. Si actualizas el template en GitHub,
  puedes traer los cambios con `git pull` o `git pull upstream main`.

---

## 2. Flujo de trabajo del episodio

1. Agregar los medios reales:
   - Video principal: `assets/video/...`
   - Audio/voz limpia: `assets/audio/...`
   - Música/SFX: `assets/audio/...`
   - Intro renderizada: `assets/video/intro.mp4`
   - Imágenes/posters: `assets/img/...`
   - Referencias visuales: `refs/...`
2. Agregar/actualizar la transcripción si corresponde.
3. Pedir al agente que cree `index.html` y la timeline **desde cero** usando:
   - `DESIGN.md`, `MOTION.md`, `AGENTS.md` y skills;
   - los medios reales y su duración;
   - el componente `compositions/lower-third.html` con la información y tiempos
     propios del episodio;
   - `assets/video/intro.mp4` como intro cuando corresponda.
4. Validar y revisar:

```bash
export PATH="$HOME/.nvm/versions/node/v22.23.5/bin:$PATH"
npm run check
npx hyperframes@0.9.70 snapshot --at 1,6,10
```

5. Preview y render:

```bash
npx hyperframes preview --background
npm run render
```

Los scripts de `package.json` fijan `hyperframes@0.9.70` para renders
reproducibles.

---

## 3. Audio y medios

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

## 4. Respaldo con Google Drive (`rclone`)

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
