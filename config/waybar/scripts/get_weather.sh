#!/usr/bin/env bash
# Clima para waybar.
# Si wttr.in falla, reintenta y cae a la última lectura buena en caché en vez
# de pintar "error" en la barra (y no deja la computadora sin datos de clima).
set -euo pipefail

LOCATION="${1:-Chiclayo+Peru}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/waybar"
CACHE_FILE="${CACHE_DIR}/weather.json"
TIMEOUT="${WEATHER_TIMEOUT:-8}"

mkdir -p "$CACHE_DIR"

json_out() {
    local text="$1" tooltip="$2"
    if command -v jq >/dev/null 2>&1; then
        jq -cn --arg t "$text" --arg tt "$tooltip" '{text: $t, tooltip: $tt}'
    else
        printf '{"text":"%s", "tooltip":"%s"}\n' "${text//\"/\\\"}" "${tooltip//\"/\\\"}"
    fi
}

clean() {
    printf '%s' "$1" | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//'
}

fetch() {
    local format="$1"
    curl -fsS --max-time "$TIMEOUT" "https://wttr.in/${LOCATION}?format=${format}" 2>/dev/null
}

text=""
tooltip=""
for _ in 1 2 3; do
    if text=$(fetch 1) && [[ -n "$text" && "$text" != *"Unknown location"* ]]; then
        text=$(clean "$text")
        tooltip=$(fetch 4 || true)
        tooltip=$(clean "$tooltip")
        [[ -z "$tooltip" ]] && tooltip="$text"
        json_out "$text" "$tooltip"
        json_out "$text" "$tooltip" >"$CACHE_FILE"
        exit 0
    fi
    sleep 2
done

# Sin conexión: reutilizar la última lectura buena.
if [[ -s "$CACHE_FILE" ]] && command -v jq >/dev/null 2>&1; then
    cached_text=$(jq -r '.text // empty' "$CACHE_FILE" 2>/dev/null || true)
    cached_tooltip=$(jq -r '.tooltip // empty' "$CACHE_FILE" 2>/dev/null || true)
    if [[ -n "$cached_text" ]]; then
        json_out "$cached_text" "${cached_tooltip:-$cached_text} (sin conexión: dato en caché)"
        exit 0
    fi
fi

json_out "—" "Sin datos de clima: wttr.in no responde"
