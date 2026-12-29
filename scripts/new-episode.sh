#!/usr/bin/env bash
# Crea un episodio DCATV nuevo a partir de este template.
#
# Uso:
#   ./scripts/new-episode.sh dcatv_e2
#   ./scripts/new-episode.sh dcatv_e2 --base ~/projects/videos/podcast_dalecoloratuvida
#   ./scripts/new-episode.sh dcatv_e3 --media main_e3 --title "Título del episodio"
#   ./scripts/new-episode.sh dcatv_e4 --no-git --no-placeholders
#
# Por defecto crea el episodio como hermana de esta carpeta:
#   .../podcast_dalecoloratuvida/dcatv_e2
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

EPISODE=""
BASE="$(dirname "$TEMPLATE_DIR")"
EXTRA_INIT_ARGS=()
INIT_GIT=true

usage() {
  cat <<'EOF'
Uso: ./scripts/new-episode.sh <episodio> [opciones]

Crea una carpeta nueva copiando el template DCATV (sin .git ni cachés),
ejecuta scripts/init-episode.mjs y deja un repositorio git inicializado.

Opciones:
  --base <dir>        Carpeta donde crear el episodio (default: padre del template)
  --media <prefijo>   Prefijo de medios (default: main_eN si el episodio termina en _eN)
  --title <texto>     Título legible del episodio
  --no-git            No inicializar repositorio git
  --no-placeholders   No generar medios placeholder con ffmpeg
  -h, --help          Mostrar esta ayuda

Ejemplos:
  ./scripts/new-episode.sh dcatv_e2
  ./scripts/new-episode.sh dcatv_e2 --media main_e2
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --base)
      [[ $# -ge 2 ]] || { echo "ERROR: Falta valor para --base" >&2; exit 1; }
      BASE="$2"
      shift 2
      ;;
    --media)
      [[ $# -ge 2 ]] || { echo "ERROR: Falta valor para --media" >&2; exit 1; }
      EXTRA_INIT_ARGS+=("--media" "$2")
      shift 2
      ;;
    --title)
      [[ $# -ge 2 ]] || { echo "ERROR: Falta valor para --title" >&2; exit 1; }
      EXTRA_INIT_ARGS+=("--title" "$2")
      shift 2
      ;;
    --no-git)
      INIT_GIT=false
      shift
      ;;
    --no-placeholders)
      EXTRA_INIT_ARGS+=("--no-placeholders")
      shift
      ;;
    -*)
      echo "ERROR: Opción desconocida: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      if [[ -n "$EPISODE" ]]; then
        echo "ERROR: Argumento inesperado: $1" >&2
        usage >&2
        exit 1
      fi
      EPISODE="$1"
      shift
      ;;
  esac
done

if [[ -z "$EPISODE" ]]; then
  echo "ERROR: Falta el nombre del episodio (ej. dcatv_e2)." >&2
  usage >&2
  exit 1
fi

if [[ ! "$EPISODE" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; then
  echo "ERROR: Nombre inválido: $EPISODE. Usa minúsculas, números, guion y guion bajo." >&2
  exit 1
fi

META_ID="$(node -e 'try{console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).id||"")}catch{}' "$TEMPLATE_DIR/meta.json" 2>/dev/null || true)"
if [[ -n "$META_ID" && "$META_ID" != "__EPISODE__" ]]; then
  echo "ERROR: new-episode.sh debe ejecutarse desde dcatv-template (meta.json ya está inicializado como '$META_ID')." >&2
  echo "       Para crear otro episodio usa el template original." >&2
  exit 1
fi

BASE="${BASE/#\~/$HOME}"
DEST="$BASE/$EPISODE"

if [[ -e "$DEST" ]]; then
  echo "ERROR: Ya existe $DEST" >&2
  exit 1
fi

if ! command -v node >/dev/null 2>&1; then
  echo "ERROR: node no está en el PATH." >&2
  exit 1
fi

mkdir -p "$BASE"

if command -v rsync >/dev/null 2>&1; then
  rsync -a \
    --exclude '.git/' \
    --exclude 'node_modules/' \
    --exclude '.hyperframes/' \
    --exclude '.media/' \
    --exclude '.thumbnails/' \
    --exclude '.transcode-cache/' \
    --exclude '.waveform-cache/' \
    --exclude 'renders/' \
    "$TEMPLATE_DIR/" "$DEST/"
else
  cp -a "$TEMPLATE_DIR" "$DEST"
  rm -rf "$DEST/.git" "$DEST/node_modules" "$DEST/.hyperframes" \
    "$DEST/.media" "$DEST/.thumbnails" "$DEST/.transcode-cache" \
    "$DEST/.waveform-cache" "$DEST/renders"
fi

echo "Creando $EPISODE en $DEST ..."
(
  cd "$DEST"
  node scripts/init-episode.mjs "$EPISODE" "${EXTRA_INIT_ARGS[@]}"
)

if [[ "$INIT_GIT" == true ]]; then
  if git -C "$DEST" init -b main >/dev/null 2>&1 || git -C "$DEST" init >/dev/null 2>&1; then
    git -C "$DEST" add -A
    if git -C "$DEST" commit -m "Inicializa $EPISODE desde template DCATV" >/dev/null 2>&1; then
      echo "Repositorio git inicializado con commit inicial."
    else
      echo "Aviso: no se pudo crear el commit inicial (revisa git config user.name/user.email)." >&2
    fi
  else
    echo "Aviso: no se pudo inicializar git en $DEST." >&2
  fi
fi

cat <<EOF

Listo: $DEST

  cd "$DEST"
  PATH="\$HOME/.nvm/versions/node/v22.23.5/bin:\$PATH" npm run check
  PATH="\$HOME/.nvm/versions/node/v22.23.5/bin:\$PATH" npm run dev

Recuerda reemplazar los medios placeholder antes de renderizar.
EOF
