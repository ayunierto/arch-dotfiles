# shellcheck shell=bash
# Helpers compartidos por install.sh y uninstall.sh de Night Guard.
# No se ejecuta solo: ambos scripts lo cargan tras lib/logger.sh.

NG_TIME_CONF="/etc/security/time.conf"
NG_SYSTEMD_DIR="/etc/systemd/system"
NG_START=">>> night-guard >>>"
NG_END="<<< night-guard <<<"

# as_root <comando...>
#   Ejecuta como root: directo si ya lo somos (fase --system vía pkexec) o
#   mediante sudo (instalación normal como usuario).
as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

# ng_strip_time_conf <origen> <destino>
#   Copia <origen> sin el bloque marcador de Night Guard (idempotente y
#   reparable: si el bloque quedó a medias, se descarta igualmente).
ng_strip_time_conf() {
  local src="$1" dst="$2"

  if [[ -f "$src" ]]; then
    awk -v s="$NG_START" -v e="$NG_END" '
      {
        if (inblock) {
          if (index($0, e)) inblock = 0
          next
        }
        if (index($0, s)) {
          inblock = 1
          next
        }
        print
      }
      END { if (inblock) exit 1 }
    ' "$src" >"$dst"
  else
    : >"$dst"
  fi
}

# ng_install_time_conf <archivo_bloque>
#   Sustituye (o añade) el bloque en /etc/security/time.conf. El bloque se
#   añade al final y el archivo previo se preserva byte a byte.
ng_install_time_conf() {
  local block="$1" tmp

  tmp="$(mktemp)"
  ng_strip_time_conf "$NG_TIME_CONF" "$tmp"

  # Garantiza terminador de línea antes de concatenar el bloque
  if [[ -s "$tmp" ]] && [[ -n "$(tail -c1 "$tmp")" ]]; then
    printf '\n' >>"$tmp"
  fi
  cat "$block" >>"$tmp"

  as_root install -o root -g root -m 644 "$tmp" "$NG_TIME_CONF"
  rm -f "$tmp"
}

# ng_remove_time_conf
#   Deja /etc/security/time.conf sin el bloque. No-op si ya no está.
ng_remove_time_conf() {
  local tmp

  [[ -f "$NG_TIME_CONF" ]] || return 0
  rg -q -F "$NG_START" "$NG_TIME_CONF" || return 0

  tmp="$(mktemp)"
  ng_strip_time_conf "$NG_TIME_CONF" "$tmp"
  as_root install -o root -g root -m 644 "$tmp" "$NG_TIME_CONF"
  rm -f "$tmp"
}
