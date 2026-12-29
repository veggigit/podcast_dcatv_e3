# dcatv-template

Template de GitHub para crear episodios de **Dale Color a Tu Vida** con
[HyperFrames](https://hyperframes.heygen.com). No requiere instalar comandos
globales ni depende de rutas de una máquina específica: solo Node y Git.

La fuente reutilizable vive oculta en `.template/`; al ejecutar `npm run new`
se crea el scaffolding completo en la raíz del repo clonado y `.template/`
queda oculto dentro del proyecto para poder actualizarlo desde GitHub.

---

## 1. Crear un episodio (desde cualquier máquina)

Requisitos:

- Node.js >= 22 (el shell por defecto puede tener Node 18; exporta Node 22 antes de usar HyperFrames).
- Git.
- FFmpeg (para revisar/renderizar medios; el scaffolding no lo necesita para copiarse).
- opencode (para trabajar con el agente).

Clona el template con el nombre del episodio:

```bash
git clone git@github.com:TU_USUARIO/dcatv-template.git dcatv_e2
cd dcatv_e2
npm run new -- --title "Título del episodio 2"
```

También funciona sin título; usa el nombre de la carpeta como episodio:

```bash
npm run new
```

O indicando el nombre explícitamente:

```bash
npm run new -- dcatv_e2 --title "Título del episodio 2"
```

`npm run new`:

1. Copia el contenido de `.template/` a la raíz (sin tocar `.git` ni `.template`).
2. Aplica el nombre del episodio en `package.json` y `meta.json`.
3. Crea la estructura de carpetas (`assets/audio`, `assets/video/raw`,
   `assets/video/edit`, `assets/img/logos`, `compositions`, `refs`, `promps`,
   `renders`).
4. Deja `.template/` oculto como fuente del scaffold.

No genera `index.html`, timeline, placeholders ni medios falsos: cada episodio
se compone desde cero con sus medios reales.

Después conviene registrar el estado inicial en Git:

```bash
git add -A
git commit -m "Inicializa dcatv_e2 desde dcatv-template"
```

---

## 2. Actualizar o editar el template

El repo clonado conserva `.template/` (oculto). Para trabajar con el template
en GitHub:

- En el repo del template (`dcatv-template`), edita cualquier archivo dentro de
  `.template/` y haz commit/push al repo de GitHub.
- En un episodio ya creado, si quieres traer mejoras del template:

```bash
# Si el proyecto tiene su propio origin, agrega el template como upstream:
git remote add upstream git@github.com:TU_USUARIO/dcatv-template.git
git pull upstream main
```

Los cambios del template llegan a `.template/`. Las mejoras que quieras pasar
al episodio ya creado se copian/adaptan a mano desde `.template/` para no
pisar el trabajo del episodio.

---

## 3. Qué contiene `.template/`

- Las mismas skills de proyecto en `.agents/skills/` y `skills-lock.json`.
- `AGENTS.md`, `CLAUDE.md`, `DESIGN.md`, `MOTION.md`.
- Logos de marca en `assets/img/logos/`.
- Componente reutilizable `compositions/lower-third.html`.
- Scripts `rclone` y documentación de respaldo (`RCLONE_SYNC.md`).
- `package.json` con HyperFrames fijado en `0.9.70`.
- Estructura base y `README.md` del futuro episodio.

La carpeta `.template/` se versiona en Git: es la fuente de verdad del
template, pero queda oculta por empezar con punto. No la edites desde un
episodio salvo que estés actualizando el template a propósito.
