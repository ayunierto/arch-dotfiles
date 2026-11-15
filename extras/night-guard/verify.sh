#!/usr/bin/env bash
# Verifica pam_time de Night Guard con el stack PAM real, sin abrir ni cerrar
# sesiones. Edita /etc/security/time.conf de forma temporal y la restaura
# siempre (trap + comprobación de sha256). Requiere root:
#   sudo ~/.dotfiles/extras/night-guard/verify.sh
#   pkexec ~/.dotfiles/extras/night-guard/verify.sh
set -euo pipefail

EXTRAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$EXTRAS_DIR/../.." && pwd)"

source "$DOTFILES_DIR/lib/logger.sh"
source "$DOTFILES_DIR/lib/checks.sh"
source "$EXTRAS_DIR/common.sh"

CONF="$NG_TIME_CONF"
TEST_SVC="/etc/pam.d/nightguard-test"
WORK="$(mktemp -d)"
FAIL=0

usage_user() {
  [[ -n "${NG_USER:-}" ]] && return
  if [[ -n "${PKEXEC_UID:-}" ]]; then
    NG_USER="$(getent passwd "$PKEXEC_UID" | cut -d: -f1)"
  else
    NG_USER="${SUDO_USER:-root}"
  fi
}

preflight() {
  [[ "$(id -u)" -eq 0 ]] \
    || die "Ejecuta como root: sudo $0   (o: pkexec $0)"
  require_cmd gcc
  require_cmd rg
  require_cmd sha256sum
  [[ -f /usr/include/security/pam_appl.h ]] \
    || die "Faltan cabeceras PAM (/usr/include/security/pam_appl.h)."
  [[ -f "$CONF" ]] || die "No existe $CONF (¿Night Guard instalado?)."
  usage_user
}

backup() {
  cp -a "$CONF" "$WORK/time.conf.orig"
  ORIG_SHA="$(sha256sum "$CONF" | cut -d' ' -f1)"
  gcc -O2 -Wall -o "$WORK/pamcheck" "$EXTRAS_DIR/pamcheck.c" -lpam

  trap 'cp -a "$WORK/time.conf.orig" "$CONF"; rm -f "$TEST_SVC"; rm -rf "$WORK"' EXIT
}

# reset_conf: deja time.conf como estaba y prepara el servicio PAM aislado
# (solo pam_time, sin pam_unix), para probar ventanas sin tocar las reglas reales.
reset_conf() {
  cp -a "$WORK/time.conf.orig" "$CONF"
  printf 'account required pam_time.so\n' >"$TEST_SVC"
}

# run_case <etiqueta> <servicio> <esperado ALLOW|DENY>
run_case() {
  local label="$1" svc="$2" want="$3" out rc got

  if out="$("$WORK/pamcheck" "$svc" "$NG_USER" 2>&1)"; then
    rc=0
  else
    rc=$?
  fi

  if ((rc == 2)); then
    FAIL=1
    printf 'FAIL  %-52s %s\n' "$label" "$out"
    return
  fi

  got=DENY
  ((rc == 0)) && got=ALLOW

  if [[ "$got" == "$want" ]]; then
    printf 'PASS  %-52s %s\n' "$label" "$got"
  else
    FAIL=1
    printf 'FAIL  %-52s esperado %s, obtenido %s\n' "$label" "$want" "$got"
  fi
}

add_rule() {
  printf 'nightguard-test;*;%s;%s\n' "$NG_USER" "$1" >>"$CONF"
}

main() {
  local hour real_window complement now

  preflight
  backup

  hour=$((10#$(date +%H)))
  now="$(date '+%H:%M %Z')"
  if ((hour >= 23 || hour < 3)); then
    real_window=DENY
    complement=ALLOW
  else
    real_window=ALLOW
    complement=DENY
  fi

  printf '\nNight Guard: verificación pam_time — %s (usuario %s)\n\n' "$now" "$NG_USER"

  echo '== Stack PAM real (configuración instalada) =='
  reset_conf
  run_case 'ly    (esperado según la hora actual)' ly "$real_window"
  run_case 'login (esperado según la hora actual)' login "$real_window"
  run_case 'sshd  (esperado según la hora actual)' sshd "$real_window"

  echo
  echo '== Semántica de ventanas (servicio aislado nightguard-test) =='
  reset_conf
  add_rule 'Al0000-2400'
  run_case 'rango completo sin negar (control)' nightguard-test ALLOW

  reset_conf
  add_rule '!Al0000-2400'
  run_case 'rango completo negado (control)' nightguard-test DENY

  reset_conf
  add_rule '!Al2300-0300'
  run_case 'ventana real 23:00-03:00 (cruza medianoche)' nightguard-test "$real_window"

  reset_conf
  add_rule '!Al0300-2300'
  run_case 'complemento 03:00-23:00' nightguard-test "$complement"

  echo
  echo '== Integridad de la configuración =='
  cp -a "$WORK/time.conf.orig" "$CONF"
  rm -f "$TEST_SVC"
  if [[ "$(sha256sum "$CONF" | cut -d' ' -f1)" == "$ORIG_SHA" ]]; then
    echo "PASS  $CONF restaurado byte a byte (sha256 ${ORIG_SHA:0:16}…)"
  else
    FAIL=1
    echo "FAIL  $CONF NO coincide con el estado original"
  fi
  rg -q -F "$NG_START" "$CONF" && echo 'PASS  bloque >>> night-guard >>> presente' \
    || { FAIL=1; echo 'FAIL  falta el bloque de Night Guard'; }

  echo
  if ((FAIL)); then
    die 'Verificación con fallos: revisa la salida anterior.'
  fi
  log 'Verificación correcta: pam_time permite fuera de la ventana y deniega dentro'
}

main "$@"
