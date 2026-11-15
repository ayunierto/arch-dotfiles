#!/usr/bin/env bash
# Avisa del apagado programado de las 23:00 (22:50 y 22:58).
# Se ejecuta como unidad systemd DE USUARIO: así notify-send alcanza el bus
# de la sesión y swaync muestra la notificación.
set -euo pipefail

hoy="$(date +%H%M)"
hora=$((10#${hoy:0:2}))
min=$((10#${hoy:2:2}))
restante=$((23 * 60 - (hora * 60 + min)))

if ((restante > 0 && restante <= 15)); then
  mensaje="Quedan ${restante} minutos para el apagado de las 23:00. Guarda tu trabajo."
else
  mensaje="Apagado programado a las 23:00. Guarda tu trabajo."
fi

notify-send -u critical -a "Night Guard" -i system-shutdown \
  "Apagado a las 23:00" "$mensaje" || true

# TTYs: puede fallar sin permisos de escritura; el aviso gráfico ya salió.
wall "Night Guard: ${mensaje}" 2>/dev/null || true

exit 0
