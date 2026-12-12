#!/usr/bin/env bash
set -euo pipefail

# Enciende/apaga la radio Wi-Fi desde el módulo network de waybar.
# nmcli radio wifi off aplica un soft block de rfkill, y el módulo network
# lo detecta solo (format-disabled): no hace falta señal de refresco.

if [[ "$(nmcli radio wifi)" == "enabled" ]]; then
  nmcli radio wifi off
  notify-send -i network-wireless-offline "Wi-Fi" "Wi-Fi apagado"
else
  nmcli radio wifi on
  notify-send -i network-wireless "Wi-Fi" "Wi-Fi encendido"
fi
