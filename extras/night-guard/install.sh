#!/usr/bin/env bash
# Instala Night Guard: apagado diario a las 23:00 y bloqueo de login
# 23:00-03:00 vía pam_time. Extra opcional: no forma parte de install.sh.
#
# Uso:
#   install.sh                 instalación completa (pide sudo en tu terminal)
#   install.sh --system        solo fase privilegiada; requiere root (pkexec)
#   install.sh --user          solo fase de usuario (symlinks + timer de aviso)
set -euo pipefail

EXTRAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$EXTRAS_DIR/../.." && pwd)"

source "$DOTFILES_DIR/lib/logger.sh"
source "$DOTFILES_DIR/lib/checks.sh"
source "$DOTFILES_DIR/lib/symlink.sh"
source "$DOTFILES_DIR/lib/systemd.sh"
source "$EXTRAS_DIR/common.sh"

SYSTEM_UNITS=(
  night-guard-poweroff.service
  night-guard-poweroff.timer
)
USER_UNITS=(
  night-guard-warn.service
  night-guard-warn.timer
)

usage() {
  echo "Uso: install.sh [--system|--user]" >&2
  exit 1
}

# Usuario al que se le aplica el bloqueo. Con --system vía pkexec, polkit deja
# PKEXEC_UID con el uid del usuario que lanzó el diálogo.
resolve_user() {
  if [[ -z "${NG_USER:-}" && -n "${PKEXEC_UID:-}" ]]; then
    NG_USER="$(getent passwd "$PKEXEC_UID" | cut -d: -f1)"
  fi
  NG_USER="${NG_USER:-${SUDO_USER:-$(id -un)}}"
}

preflight_common() {
  rg -qi "arch" /etc/os-release || die "Night Guard está pensado para Arch Linux."
  require_cmd rg
  [[ -d /run/systemd/system ]] || die "systemd no está en ejecución."
  [[ -f /usr/lib/security/pam_time.so ]] \
    || die "Falta pam_time.so (paquete 'pam' de Arch)."
  rg -q 'pam_time[.]so' /etc/pam.d/system-auth \
    || die "pam_time no está cableado en /etc/pam.d/system-auth; no se puede bloquear el login."
}

preflight_user() {
  [[ -n "$NG_USER" && "$NG_USER" != "root" ]] \
    || die "No se pudo resolver el usuario destino; define NG_USER=<usuario>."
  require_cmd notify-send
  [[ -f /etc/pam.d/ly ]] \
    || warn "/etc/pam.d/ly no existe: revisa el nombre del servicio PAM de tu display manager."
}

install_time_conf() {
  local block
  block="$(mktemp)"
  sed "s/@USER@/${NG_USER}/g" "$EXTRAS_DIR/time.conf" >"$block"
  ng_install_time_conf "$block"
  rm -f "$block"

  log "Bloqueo de login 23:00-03:00 aplicado en $NG_TIME_CONF (usuario $NG_USER)"
}

install_system_units() {
  local unit
  log "Instalando timer de apagado en $NG_SYSTEMD_DIR"

  for unit in "${SYSTEM_UNITS[@]}"; do
    as_root install -o root -g root -m 644 "$EXTRAS_DIR/$unit" "$NG_SYSTEMD_DIR/$unit"
  done

  as_root systemctl daemon-reload
  as_root systemctl enable --now night-guard-poweroff.timer
}

install_user_units() {
  local unit
  log "Enlazando aviso y timer de usuario"

  link_file "$EXTRAS_DIR/night-guard-warn.sh" "$HOME/.local/bin/night-guard-warn.sh"
  chmod +x "$EXTRAS_DIR/night-guard-warn.sh"

  for unit in "${USER_UNITS[@]}"; do
    link_file "$EXTRAS_DIR/$unit" "$HOME/.config/systemd/user/$unit"
  done

  user_service_enable night-guard-warn.timer
}

# Fase privilegiada: solo /etc/security/time.conf y el timer de sistema.
system_phase() {
  [[ "$(id -u)" -eq 0 ]] || die "--system requiere root (usa pkexec)."
  resolve_user
  preflight_common

  install_time_conf
  install_system_units
}

# Fase de usuario: symlinks, timer de aviso y flag de estado.
user_phase() {
  resolve_user
  preflight_common
  preflight_user

  install_user_units
  touch "$EXTRAS_DIR/.installed"
}

main() {
  resolve_user
  preflight_common
  preflight_user

  log "Se necesitan privilegios para $NG_TIME_CONF y $NG_SYSTEMD_DIR"
  sudo -v || die "No se pudo obtener sudo. Sin TTY, usa: pkexec $EXTRAS_DIR/install.sh --system && $EXTRAS_DIR/install.sh --user"

  install_time_conf
  install_system_units
  install_user_units
  touch "$EXTRAS_DIR/.installed"

  log "Night Guard instalado"
  warn "Entre 23:00 y 03:00 el login de $NG_USER queda bloqueado (ly, TTY y SSH)."
  warn "El apagado de las 23:00 es forzado: guarda tu trabajo antes."
  log "Comprueba los timers con: systemctl list-timers 'night-guard-*' y systemctl --user list-timers night-guard-warn.timer"
}

case "${1:-}" in
  "")
    main
    ;;
  --system)
    system_phase
    log "Fase de sistema instalada. Falta: $EXTRAS_DIR/install.sh --user"
    ;;
  --user)
    user_phase
    log "Night Guard instalado"
    warn "Entre 23:00 y 03:00 el login de $NG_USER queda bloqueado (ly, TTY y SSH)."
    warn "El apagado de las 23:00 es forzado: guarda tu trabajo antes."
    ;;
  *)
    usage
    ;;
esac
