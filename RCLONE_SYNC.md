# Guía de respaldo y sincronización con `rclone` — `__EPISODE__`

Guía para respaldar y sincronizar `__EPISODE__` entre la carpeta local
(`~/projects/videos/podcast_dalecoloratuvida/`) y Google Drive
(`gdrive-videos-podcast:`), manteniendo código/documentos en Git y medios
pesados en Drive.

---

## 1. Configuración y convención

- **Remoto:** `gdrive-videos-podcast`.
- **Ruta remota del podcast:** `gdrive-videos-podcast:podcast_dalecoloratuvida`.
- **Ruta remota del episodio:** `gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__`.
- **Ruta local del episodio:** `~/projects/videos/podcast_dalecoloratuvida/__EPISODE__`.
- **Git:** código, skills, prompts, composiciones, documentación y logos.
- **Drive:** `assets/` y `renders/`.

`rclone copy` nunca borra archivos en el destino (a diferencia de `rclone sync`).

---

## 2. Uso rápido del script

```bash
# Simular descarga de video/raw/ (dry-run por defecto)
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__

# Descarga real
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -y

# Bajar solo audio
./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -c audio -y

# Subir assets/ y renders/ (simulación)
./rclone-sync.sh -d UPLOAD -f __EPISODE__

# Subida real
./rclone-sync.sh -d UPLOAD -f __EPISODE__ -y

# Subir solo renders
./rclone-sync.sh -d UPLOAD -f __EPISODE__ -c renders -y
```

Opciones principales:

- `-d, --direction DOWNLOAD|UPLOAD`
- `-f, --folder NOMBRE_EPISODIO`
- `-c, --carpeta CARPETA` (`audio`, `video/raw`, `img`, `renders`, ...)
- `-b, --base BASE` (default: `~/projects/videos/podcast_dalecoloratuvida`)
- `-y, --yes` ejecuta sin confirmación
- `-n, --dry-run` simula (predeterminado)

Los filtros `rclone-filter` y `rclone-upload.filter` vienen incluidos en la
carpeta del episodio. También puedes copiarlos a la carpeta base del podcast
como `.rclone-filter` y `.rclone-upload.filter` si prefieres compartirlos entre
todos los episodios.

---

## 3. Comandos equivalentes sin script

### Listar archivos que se subirían

```bash
rclone ls \
  --filter-from rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__
```

### Subida real (assets y renders)

```bash
rclone copy -P \
  --filter-from rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__ \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
```

### Descarga de material raw

```bash
rclone ls gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/video/raw

rclone copy -P \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/video/raw \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__/assets/raw
```

### Verificar diferencias sin modificar nada

```bash
rclone check --one-way \
  --filter-from rclone-upload.filter \
  ~/projects/videos/podcast_dalecoloratuvida/__EPISODE__ \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__
```

### Recuperar un archivo de la papelera de Drive

```bash
rclone lsf --drive-trashed-only gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__

rclone copy --drive-trashed-only -P \
  gdrive-videos-podcast:podcast_dalecoloratuvida/__EPISODE__/assets/audio/ARCHIVO.flac \
  assets/audio/
```

Después de recuperarlo, vuelve a subirlo a la ruta activa porque la papelera de
Drive puede vaciarse.
