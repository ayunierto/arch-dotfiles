#!/usr/bin/env bash
# Desinstala Night Guard: quita timers, unidades y el bloque pam_time.
# Idempotente: se puede ejecutar varias veces sin efecto.
set -euo pipefail

EXTRAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$EXTRAS_DIR/../.." && pwd)"

source "$DOTFILES_DIR/lib/logger.sh"
source "$DOTFILES_DIR/lib/checks.sh"
source "$EXTRAS_DIR/common.sh"

SYSTEM_UNITS=(
  night-guard-poweroff.service
  night-guard-poweroff.timer
)
USER_UNITS=(
  night-guard-warn.service
  night-guard-warn.timer
)

needs_root() {
  local unit

  for unit in "${SYSTEM_UNITS[@]}"; do
    [[ -f "$NG_SYSTEMD_DIR/$unit" ]] && return 0
  done
  [[ -f "$NG_TIME_CONF" ]] && rg -q -F "$NG_START" "$NG_TIME_CONF" && return 0
  return 1
}

remove_system_units() {
  local unit

  sudo systemctl disable --now night-guard-poweroff.timer 2>/dev/null || true
  for unit in "${SYSTEM_UNITS[@]}"; do
    sudo rm -f "$NG_SYSTEMD_DIR/$unit"
  done
  sudo systemctl daemon-reload
}

remove_user_units() {
  local unit

  systemctl --user disable --now night-guard-warn.timer 2>/dev/null || true
  for unit in "${USER_UNITS[@]}"; do
    rm -f "$HOME/.config/systemd/user/$unit"
  done
  systemctl --user daemon-reload 2>/dev/null || true
  rm -f "$HOME/.local/bin/night-guard-warn.sh"
}

main() {
  local root=0

  if needs_root; then
    root=1
    require_cmd sudo
    sudo -v || die "No se pudo obtener sudo."
  fi

  remove_user_units

  if ((root)); then
    remove_system_units
    ng_remove_time_conf
  fi

  rm -f "$EXTRAS_DIR/.installed"

  log "Night Guard desinstalado: timers, unidades y bloqueo de login eliminados"
}

main "$@"
