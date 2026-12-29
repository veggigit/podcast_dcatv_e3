# Guía de respaldo y sincronización con `rclone` — `podcast_dalecoloratuvida`

Referencia completa para respaldar y sincronizar episodios (ej. `__EPISODE__`) entre tu carpeta local (`~/projects/videos/podcast_dalecoloratuvida/`) y Google Drive (`gdrive-videos-podcast:`), manteniendo código/documentos en Git y archivos multimedia pesados en Drive.

---

## 1. Configuración y convención

- **Remoto:** `gdrive-videos-podcast` (apuntando a `projects_video/` en Google Drive).
- **Ruta remota del podcast:** `gdrive-videos-podcast:podcast_dalecoloratuvida`
- **Ruta local del podcast:** `~/projects/videos/podcast_dalecoloratuvida`
- **Separación Git vs. Drive:**
  - **Git:** código, prompts, composiciones, transcripts base y documentación (sin archivos > 100 MB).
  - **Drive (subida con `rclone`):** `assets/` y `renders/`.
  - **Drive (descarga selectiva):** `video/raw/` (archivos GoPro `GH*.MP4`).

> **Importante:** `rclone copy` **nunca borra** archivos en el destino (a diferencia de `rclone sync`). Tu carpeta `video/raw/` en Drive permanece intacta al subir `assets/` y `renders/`.

---

## 2. Archivos de filtro

Ambos archivos van en `~/projects/videos/podcast_dalecoloratuvida/`. En `rclone`, las reglas se evalúan de arriba hacia abajo y **gana la primera coincidencia**.

### Crear `.rclone-upload.filter` (Lista blanca: sube solo `assets/` y `renders/`)

```bash
cat << 'EOF' > ~/projects/videos/podcast_dalecoloratuvida/.rclone-upload.filter
- .git/**
- node_modules/**
- .agents/**
- .hyperframes/**
- .cache/**
- tmp/**
- .transcode-cache/**
- .waveform-cache/**
- .thumbnails/**
- renders/bench_*
- *.log
- npm-debug.log*
- .env
- .env.*
- .DS_Store
- Thumbs.db
- .vscode/**
- .idea/**
- *.bak
+ /assets/**
+ /renders/**
- *
EOF
```

### Crear `.rclone-filter` (Exclusiones base: útil para descargas y lecturas)

```bash
cat << 'EOF' > ~/projects/videos/podcast_dalecoloratuvida/.rclone-filter
- .git/**
- node_modules/**
- .hyperframes/**
- .cache/**
- tmp/**
- .transcode-cache/**
- .waveform-cache/**
- .thumbnails/**
- *.log
- npm-debug.log*
- .env
- .env.*
- .DS_Store
- Thumbs.db
- .vscode/**
- .idea/**
- *.bak
- .agents/**
- renders/bench_*
EOF
```

*(Si versionas la carpeta padre con Git, agrega `.rclone-filter` y `.rclone-upload.filter` a su `.gitignore`.)*

---

## 3. Flags principales

- `--dry-run`: **simulación**, no sube ni baja nada. Muestra qué se copiaría y el peso total estimado.
- `-P` / `--progress`: **barra de progreso en vivo** (velocidad, porcentaje, `ETA` y archivo activo).
- `-v` / `--verbose`: muestra cada archivo procesado.

---

## 4. Comandos para SUBIR (local → Drive)

*(El nombre del episodio ya se aplica al crear el proyecto; para otros episodios usa su propio nombre.)*

### Ver qué archivos entrarán (lista limpia)
```bash
rclone ls \
  --filter-from ~/projects/videos/podcast_dalecoloratuvida/.rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__
```

### Simular subida (`--dry-run`)
```bash
rclone copy --dry-run -P \
  --filter-from ~/projects/videos/podcast_dalecoloratuvida/.rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__ \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
```

### Subida real
```bash
rclone copy -P \
  --filter-from ~/projects/videos/podcast_dalecoloratuvida/.rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__ \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
```

---

## 5. Comandos para BAJAR (Drive → local)

### Ver los `raw` disponibles en Drive antes de bajar
```bash
rclone ls gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/video/raw
```

### Bajar `video/raw/` de un episodio puntual
```bash
# 1. Simular
rclone copy --dry-run -P \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/video/raw \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__/assets/raw

# 2. Bajada real (quitar --dry-run)
rclone copy -P \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/video/raw \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__/assets/raw
```

### Bajar `video/raw/` de todos los episodios manteniendo la estructura
```bash
# 1. Simular
rclone copy --dry-run -P \
  --filter-from ~/projects/videos/podcast_dalecoloratuvida/.rclone-filter \
  --include '*/video/raw/**' \
  gdrive-videos-podcast:podcast_dalecoloratuvida \
  ~/projects/videos/podcast_dalecoloratuvida

# 2. Bajada real (quitar --dry-run)
rclone copy -P \
  --filter-from ~/projects/videos/podcast_dalecoloratuvida/.rclone-filter \
  --include '*/video/raw/**' \
  gdrive-videos-podcast:podcast_dalecoloratuvida \
  ~/projects/videos/podcast_dalecoloratuvida
```

---

## 6. Inspección, verificación y limpieza

```bash
# Listar todo lo que hay en Drive para el episodio
rclone ls gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__

# Ver carpetas de primer nivel o árbol completo en Drive
rclone lsd gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
rclone tree --dirs-only gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__

# Ver peso por carpeta en Drive
rclone size gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/assets
rclone size gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/renders

# Comparar local vs. Drive respetando el filtro de subida (no modifica nada)
rclone check --one-way \
  --filter-from ~/projects/videos/podcast_dalecoloratuvida/.rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__ \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__

# Borrar un archivo duplicado puntual en Drive (siempre probar con --dry-run primero)
rclone deletefile --dry-run \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/video/__MEDIA__.mp4
```

---

## 6.1 Recuperar archivos eliminados de la papelera de Google Drive

`rclone` no muestra la papelera por defecto. Para listar los archivos borrados:

```bash
rclone lsf --drive-trashed-only gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
rclone lsl --drive-trashed-only gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
```

Para recuperar un archivo desde la papelera:

```bash
rclone copy --drive-trashed-only -P \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/audio/__MEDIA___clean.flac \
  assets/audio/
```

Notas:

- `--drive-trashed-only` muestra los archivos en su ruta original dentro de Drive.
- Así se recuperó `__MEDIA___clean.flac` (183.553.375 bytes) desde `__EPISODE__/audio/` hacia `assets/audio/`.
- Después de recuperarlo, subirlo de nuevo a la ruta activa `__EPISODE__/assets/audio/` para dejar un respaldo activo, porque la papelera de Drive puede vaciarse.

---

## 7. Mantenimiento rápido de Git (si un archivo pesado se coló)

Si `.gitignore` no evitó que un archivo > 100 MB entrara al historial antes de ignorarlo:

```bash
# 1. Ver en qué commit entró
git log --oneline -- assets/audio/__MEDIA___clean.flac

# 2. Sacarlo del historial local
git filter-branch --force --index-filter \
  "git rm --cached --ignore-unmatch assets/audio/__MEDIA___clean.flac" \
  --prune-empty --tag-name-filter cat -- --all

# 3. Limpiar respaldos de filter-branch
git for-each-ref --format="%(refname)" refs/original/ | xargs -n 1 git update-ref -d

# 4. Verificar y subir
git show-ref | grep original
git push --force-with-lease origin intro2
```
---

## 8. Script automatizado: `rclone-sync.sh`

Script portable para sincronizar episodios entre tu carpeta local y Google Drive, con parámetros flexibles para controlar qué carpeta y subcarpeta transferir.

### Ubicación
El script debe estar en la raíz de tu proyecto (ej. `./rclone-sync.sh`). Si lo clonas o haces fork, cópialo junto a `.rclone-filter` y `.rclone-upload.filter`.

### Sintaxis

```bash
./rclone-sync.sh [OPCIONES]
```

### Parámetros

| Parámetro | Descripción | Requerido | Default |
|-----------|-------------|-----------|---------|
| `-d, --direction` | Dirección: `DOWNLOAD` o `UPLOAD` | **YES** | - |
| `-f, --folder` | Nombre del episodio O ruta relativa donde está `assets/` | **YES** | - |
| `-b, --base` | Carpeta base donde está `assets/` | NO | `~/projects/videos/podcast_dalecoloratuvida` (si el episodio está relativo al cwd, usa ese) |
| `-c, --carpeta` | Subcarpeta a transferir | NO | `video/raw` (DOWNLOAD) · `assets/` + `renders/` (UPLOAD) |
| `-n, --dry-run` | Solo simular, no transferir nada | NO | `true` (simular) |
| `-y, --yes` | Ejecutar sin confirmaciones | NO | - |
| `-h, --help` | Mostrar ayuda y salir | NO | - |

### Comportamiento de `-f` y `-b`

- **Modo proyecto (default):** Si usas `-f __EPISODE__` sin `-b`, el script busca `~/projects/videos/podcast_dalecoloratuvida/__EPISODE__/assets/video/raw`. Si esa carpeta no existe pero `./__EPISODE__` sí (relativo al cwd), usa esa.
- **Con base personalizada:** `./rclone-sync.sh -f ep1 -b /ruta/base` buscará `/ruta/base/ep1/assets/video/raw`.
- **Standalone:** Si no tenés carpeta padre, ubicá `assets/` en tu directorio actual y usá `-f nombre_episodio -b .`.

### Subcarpeta `-c` (dentro de assets/)

| `-c` value | Que busca | Estructura esperada |
|------------|-----------|---------------------|
| `video/raw` | Videos GoPro `GH*.MP4` | `assets/video/raw/` |
| `audio` | Archivos de audio | `assets/audio/` |
| `img` | Logotipos e imágenes | `assets/img/` |
| `renders` | Videos renders MP4 | `renders/` (raíz del episodio) |
| `video/edit`, `img/logos`, … | Cualquier ruta relativa dentro de `assets/` | `assets/<valor>/` |

Sin `-c`, DOWNLOAD baja `assets/video/raw/` y UPLOAD sube `assets/` + `renders/` completos (con el filtro blanco). Con `-c`, ambas direcciones se acotan a esa carpeta.

### Ejemplos de uso

```bash
# 1. Modo proyecto (default): baja video/raw de __EPISODE__
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__

# 2. Con base personalizada: usa otra carpeta como raíz
./rclone-sync.sh -d DOWNLOAD -f ep1 -b /ruta/a/mi/proyecto

# 3. Solo audio: baja solo la carpeta de audio
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -c audio

# 4. Solo imágenes: baja los logotipos
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -c img

# 5. Subir renders a Drive
./rclone-sync.sh -d UPLOAD -f __EPISODE__ -c renders

# 6. Descarga inmediata sin prompts
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -y
```

### Flujo de trabajo recomendado

1. **Primera vez - Bajar videos raw:**
   ```bash
   ./rclone-sync.sh -d DOWNLOAD -f __EPISODE__
   ```

2. **Después de editar - Subir cambios:**
   ```bash
   ./rclone-sync.sh -d UPLOAD -f __EPISODE__ -c renders
   ```

3. **Para episodios nuevos:** Copiar la estructura y ajustar `-f` y `-b`

### Requisitos previos

- rclone configurado con remoto `gdrive-videos-podcast`
- `rclone-filter` y `rclone-upload.filter` en la carpeta base del proyecto (el script también acepta los nombres con punto: `.rclone-filter`, `.rclone-upload.filter`)
- La carpeta `assets/` con la estructura esperada (video/raw, audio, img, renders)

### Integración con Git

- El script usa tus filtros locales, por lo que está alineado con `.gitignore`
- Los renders y videos raw **nunca** deben versionarse en Git
- Usá `-y` en scripts automatizados o CI/CD para respuestas no interactivas

