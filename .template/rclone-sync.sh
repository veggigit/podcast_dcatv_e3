#!/usr/bin/env bash
# ==============================================================================
# rclone-sync.sh - Sincronización automatizada con Google Drive
# usando filtros y parámetros configurables
# ==============================================================================
#
# USO:
#   ./rclone-sync.sh --direction DOWNLOAD|UPLOAD --folder NOMBRE_EPISODIO
#   ./rclone-sync.sh -d DOWNLOAD -f __EPISODE__
#   ./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -c audio
#   ./rclone-sync.sh -d UPLOAD -f __EPISODE__ -c renders
#
# Descripción:
#   - DOWNLOAD: descarga una carpeta de Drive a assets/<carpeta>/ local
#   - UPLOAD:   sube assets/ y renders/ a Drive (o solo la carpeta -c)
#
# Requiere:
#   - rclone configurado con remoto 'gdrive-videos-podcast'
#   - rclone-filter / rclone-upload.filter en la carpeta base del proyecto
# ==============================================================================
#
set -euo pipefail

# ==============================================================================
# CONFIGURACIÓN POR DEFECTO
# ==============================================================================

# Remoto Drive
REMOTE_BASE="gdrive-videos-podcast:podcast_dalecoloratuvida"

# Carpeta base por defecto (donde vive la carpeta del episodio)
DEFAULT_BASE="$HOME/projects/videos/podcast_dalecoloratuvida"

# Carpeta del script (fallback para los archivos de filtro)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Modo por defecto
DIRECTION=""
FOLDER=""
BASE=""
CARPETA=""
DRY_RUN=true
ASSUME_YES=false

# ==============================================================================
# AYUDA / USO
# ==============================================================================

show_help() {
    local exit_code="${1:-1}"
    echo "📤 rclone-sync.sh - Sincronización con Google Drive"
    echo ""
    echo "USO:"
    echo "  ./rclone-sync.sh [OPCIONES]"
    echo ""
    echo "OPCIONES:"
    echo "  -d, --direction DIRECTION"
    echo "    Dirección: DOWNLOAD (Drive → Local) o UPLOAD (Local → Drive)"
    echo "    REQUIRED"
    echo ""
    echo "  -f, --folder FOLDER"
    echo "    Nombre de la carpeta del episodio (ej. dcatv_e2, dcatv_e3)"
    echo "    REQUIRED"
    echo ""
    echo "  -c, --carpeta CARPETA"
    echo "    Subcarpeta a transferir: video/raw | audio | img | renders, o cualquier"
    echo "    ruta relativa dentro de assets/ (ej. video/edit, img/logos)"
    echo "    (renders y sus subcarpetas viven en la raíz del episodio)"
    echo "    DEFAULT: video/raw (DOWNLOAD) | assets/ + renders/ (UPLOAD)"
    echo ""
    echo "  -b, --base BASE"
    echo "    Carpeta base donde vive el episodio"
    echo "    DEFAULT: $DEFAULT_BASE"
    echo ""
    echo "  -n, --dry-run"
    echo "    Solo simular (predeterminado). No se sube/nada."
    echo ""
    echo "  -y, --yes"
    echo "    Saltar confirmación y ejecutar transferencia real directamente"
    echo ""
    echo "  -h, --help"
    echo "    Mostrar esta ayuda"
    echo ""
    echo "EJEMPLOS:"
    echo "  ./rclone-sync.sh -d DOWNLOAD -f __EPISODE__"
    echo "    ---> Descarga video/raw/ de __EPISODE__ desde Drive"
    echo ""
    echo "  ./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -c audio"
    echo "    ---> Descarga solo assets/audio/ de __EPISODE__"
    echo ""
    echo "  ./rclone-sync.sh -d UPLOAD -f __EPISODE__"
    echo "    ---> Sube assets/ y renders/ de __EPISODE__ a Drive"
    echo ""
    echo "  ./rclone-sync.sh -d UPLOAD -f __EPISODE__ -c renders"
    echo "    ---> Sube solo la carpeta renders/ de __EPISODE__"
    echo ""
    echo "  ./rclone-sync.sh -d DOWNLOAD -f __EPISODE__ -y"
    echo "    ---> Descarga de forma inmediata sin preguntar"
    echo ""
    exit "$exit_code"
}

# ==============================================================================
# PARSEO DE PARÁMETROS
# ==============================================================================

while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--direction)
            [[ $# -ge 2 ]] || { echo "❌ ERROR: Falta el valor de $1"; show_help; }
            DIRECTION="$2"
            shift 2
            ;;
        -f|--folder)
            [[ $# -ge 2 ]] || { echo "❌ ERROR: Falta el valor de $1"; show_help; }
            FOLDER="$2"
            shift 2
            ;;
        -c|--carpeta)
            [[ $# -ge 2 ]] || { echo "❌ ERROR: Falta el valor de $1"; show_help; }
            CARPETA="$2"
            shift 2
            ;;
        -b|--base)
            [[ $# -ge 2 ]] || { echo "❌ ERROR: Falta el valor de $1"; show_help; }
            BASE="$2"
            shift 2
            ;;
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -y|--yes)
            DRY_RUN=false
            ASSUME_YES=true
            shift
            ;;
        -h|--help)
            show_help 0
            ;;
        *)
            echo "❌ ERROR: Opción desconocida '$1'"
            show_help
            ;;
    esac
done

# ==============================================================================
# VALIDACIÓN DE PARÁMETROS OBLIGATORIOS
# ==============================================================================

if [[ -z "$DIRECTION" ]]; then
    echo "❌ ERROR: Dirección requerida. Use -d DOWNLOAD o -d UPLOAD"
    show_help
fi

if [[ -z "$FOLDER" ]]; then
    echo "❌ ERROR: Carpeta requerida. Use -f NOMBRE_EPISODIO"
    show_help
fi

# Validar dirección
if [[ "$DIRECTION" != "DOWNLOAD" && "$DIRECTION" != "UPLOAD" ]]; then
    echo "❌ ERROR: Dirección inválida '$DIRECTION'. Use DOWNLOAD o UPLOAD"
    exit 1
fi

# Validar carpeta (-c): sin rutas absolutas ni '..'
if [[ -n "$CARPETA" ]]; then
    if [[ "$CARPETA" = /* || "$CARPETA" == *..* ]]; then
        echo "❌ ERROR: Carpeta inválida '$CARPETA'. Use una ruta relativa dentro de assets/ (ej. audio, video/raw, renders)"
        exit 1
    fi
fi

# Carpeta base: -b o el default
if [[ -z "$BASE" ]]; then
    BASE="$DEFAULT_BASE"
    # Fallback: si el episodio vive relativo al cwd, usarlo
    if [[ ! -d "$BASE/$FOLDER" && -d "$PWD/$FOLDER" ]]; then
        BASE="$PWD"
    fi
fi

LOCAL_EPISODE_PATH="$BASE/$FOLDER"

# Subcarpeta efectiva (dentro de assets/, salvo 'renders' que vive en la raíz)
if [[ -z "$CARPETA" ]]; then
    SUBPATH="assets/video/raw"
elif [[ "$CARPETA" == "renders" || "$CARPETA" == renders/* ]]; then
    # renders/ vive en la raíz del episodio, no dentro de assets/
    SUBPATH="$CARPETA"
else
    SUBPATH="assets/${CARPETA#assets/}"
fi

# ==============================================================================
# ARCHIVOS DE FILTRO (se aceptan con o sin punto inicial)
# ==============================================================================

resolve_filter() {
    local name dir
    for name in "$@"; do
        for dir in "$BASE" "$SCRIPT_DIR" "$DEFAULT_BASE"; do
            if [[ -f "$dir/$name" ]]; then
                printf '%s' "$dir/$name"
                return 0
            fi
        done
    done
    return 1
}

if ! FILTER_DOWNLOAD="$(resolve_filter ".rclone-filter" "rclone-filter")"; then
    echo "❌ ERROR: No se encontró .rclone-filter / rclone-filter en $BASE ni en $SCRIPT_DIR"
    exit 1
fi

if ! FILTER_UPLOAD="$(resolve_filter ".rclone-upload.filter" "rclone-upload.filter")"; then
    echo "❌ ERROR: No se encontró .rclone-upload.filter / rclone-upload.filter en $BASE ni en $SCRIPT_DIR"
    exit 1
fi

# ==============================================================================
# FUNCIONES AUXILIARES
# ==============================================================================

confirm() {
    local prompt="$1"
    if [[ "$ASSUME_YES" == true ]]; then
        return 0
    fi
    local REPLY=""
    read -r -p "$prompt (y/N): " -n 1 REPLY || REPLY=""
    echo ""
    [[ "$REPLY" =~ ^[Yy]$ ]]
}

# ==============================================================================
# FUNCIONES PARA CADA DIRECCIÓN
# ==============================================================================

do_download() {
    local remote_src="$REMOTE_BASE/$FOLDER/$SUBPATH"
    local local_dst="$LOCAL_EPISODE_PATH/$SUBPATH"

    echo "📥 Iniciando DESCARGA para: $FOLDER"
    echo "   Carpeta: $SUBPATH"
    echo "   Remoto:  $remote_src"
    echo "   Local:   $local_dst"
    echo ""
    echo "   (Usando filtro: $FILTER_DOWNLOAD)"
    echo ""

    if [[ "$DRY_RUN" == false ]]; then
        mkdir -p "$local_dst"
    fi

    if [[ "$DRY_RUN" == true ]]; then
        echo "🔍 MODO SIMULACIÓN (dry-run) - nada se transferirá"
        echo ""
        rclone copy --dry-run -P \
            --filter-from "$FILTER_DOWNLOAD" \
            "$remote_src" \
            "$local_dst"
    else
        echo "⏬ MODO TRANSFERENCIA REAL - los archivos se moverán"
        if confirm "¿Continuar con la descarga real?"; then
            rclone copy -P \
                --filter-from "$FILTER_DOWNLOAD" \
                "$remote_src" \
                "$local_dst"
            echo "✅ Descarga completada"
        else
            echo "❌ Descarga cancelada"
        fi
    fi
}

do_upload() {
    local local_src remote_dst upload_filter

    # Verificar que hay archivos para subir
    if [[ ! -d "$LOCAL_EPISODE_PATH/assets" ]]; then
        echo "❌ ERROR: No hay carpeta $LOCAL_EPISODE_PATH/assets para subir"
        exit 1
    fi

    if [[ -n "$CARPETA" ]]; then
        # Subida acotada a una carpeta: el filtro blanco (- *) la vaciaría,
        # así que se usa el filtro negro.
        local_src="$LOCAL_EPISODE_PATH/$SUBPATH"
        remote_dst="$REMOTE_BASE/$FOLDER/$SUBPATH"
        upload_filter="$FILTER_DOWNLOAD"
    else
        # Subida completa: assets/ + renders/ (filtro blanco)
        local_src="$LOCAL_EPISODE_PATH"
        remote_dst="$REMOTE_BASE/$FOLDER"
        upload_filter="$FILTER_UPLOAD"
    fi

    if [[ ! -d "$local_src" ]]; then
        echo "❌ ERROR: No existe la carpeta local '$local_src'"
        exit 1
    fi

    echo "📤 Iniciando SUBIDA para: $FOLDER"
    echo "   Carpeta: ${SUBPATH:-assets/ + renders/}"
    echo "   Local:   $local_src"
    echo "   Remoto:  $remote_dst"
    echo ""
    echo "   (Usando filtro: $upload_filter)"
    echo ""

    # Contar archivos a subir
    local file_count
    file_count=$(rclone ls --filter-from "$upload_filter" "$local_src" | wc -l)
    echo "📊 Archivos a subir: $file_count"

    if [[ "$DRY_RUN" == true ]]; then
        echo "🔍 MODO SIMULACIÓN (dry-run) - nada se subirá"
        echo ""
        rclone copy --dry-run -P \
            --filter-from "$upload_filter" \
            "$local_src" \
            "$remote_dst"
    else
        echo "⏫ MODO TRANSFERENCIA REAL - los archivos subirán a Drive"
        if confirm "¿Continuar con la subida real?"; then
            rclone copy -P \
                --filter-from "$upload_filter" \
                "$local_src" \
                "$remote_dst"
            echo "✅ Subida completada"
        else
            echo "❌ Subida cancelada"
        fi
    fi
}

# ==============================================================================
# EJECUCIÓN PRINCIPAL
# ==============================================================================

echo "=========================================="
echo "   rclone-sync.sh - Sincronización"
echo "=========================================="
echo "Dirección: $DIRECTION"
echo "Episodio:  $FOLDER"
if [[ "$DRY_RUN" == true ]]; then
    echo "Modo:      SIMULACIÓN"
else
    echo "Modo:      TRANSFERENCIA REAL"
fi
if [[ -n "$CARPETA" ]]; then
    echo "Carpeta:   $SUBPATH"
else
    echo "Carpeta:   (todas las del modo)"
fi
echo "=========================================="
echo ""

# Ejecutar según dirección
if [[ "$DIRECTION" == "DOWNLOAD" ]]; then
    do_download
elif [[ "$DIRECTION" == "UPLOAD" ]]; then
    do_upload
fi

echo ""
echo "=========================================="
echo "   ¡Proceso finalizado!"
echo "=========================================="
