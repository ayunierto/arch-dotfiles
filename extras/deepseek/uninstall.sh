#!/usr/bin/env bash
# Desinstala el módulo DeepSeek: detiene el notificador, revierte todos los
# registros en los archivos compartidos y quita los symlinks. Idempotente.
set -euo pipefail

EXTRAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$EXTRAS_DIR/../.." && pwd)"

source "$DOTFILES_DIR/lib/logger.sh"
source "$DOTFILES_DIR/lib/module.sh"

BAR_JSONC="$DOTFILES_DIR/config/waybar/bars/top/top-bar-2.jsonc"
BAR_CSS="$DOTFILES_DIR/config/waybar/bars/top/top-bar-2.css"
AUTOSTART="$DOTFILES_DIR/config/hypr/scripts/autostart/services"

main() {
  # El patrón cubre watcher lanzado por install.sh o por autostart/services
  pkill -f 'deepseek-peak[.]sh watch' || true

  module_block_del "$BAR_JSONC" "deepseek-left"
  module_block_del "$BAR_JSONC" "deepseek-include"
  module_block_del "$BAR_CSS" "deepseek-css"
  module_block_del "$BAR_CSS" "deepseek-rules"
  module_block_del "$AUTOSTART" "deepseek-watch"

  rm -f "$HOME/.config/waybar/scripts/deepseek-peak.sh"
  rm -f "$HOME/.config/waybar/modules/custom-deepseek.jsonc"
  rm -f "$EXTRAS_DIR/.installed"

  if pgrep -x waybar >/dev/null; then
    "$DOTFILES_DIR/bin/reload-waybar"
  fi

  log "DeepSeek desinstalado: módulo, registros y notificador eliminados"
}

main "$@"
