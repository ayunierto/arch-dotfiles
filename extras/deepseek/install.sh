#!/usr/bin/env bash
# Instala el módulo DeepSeek (tarifa peak/off-peak en waybar + notificador) de
# forma independiente del instalador general.
set -euo pipefail

EXTRAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$EXTRAS_DIR/../.." && pwd)"

source "$DOTFILES_DIR/lib/logger.sh"
source "$DOTFILES_DIR/lib/symlink.sh"
source "$DOTFILES_DIR/lib/module.sh"

BAR_JSONC="$DOTFILES_DIR/config/waybar/bars/top/top-bar-2.jsonc"
BAR_CSS="$DOTFILES_DIR/config/waybar/bars/top/top-bar-2.css"
AUTOSTART="$DOTFILES_DIR/config/hypr/scripts/autostart/services"

# Bloques de registro (id = marcador único por bloque, para que module_block_add
# pueda parchear dos veces el mismo archivo). El id debe coincidir con los que
# borra uninstall.sh.

BLOCK_MODULES_LEFT='    // >>> deepseek-left >>>
    ,"custom/deepseek"
    // <<< deepseek-left <<<'

BLOCK_INCLUDE='    // >>> deepseek-include >>>
    "~/.config/waybar/modules/custom-deepseek.jsonc",
    // <<< deepseek-include <<<'

BLOCK_CSS_SELECTOR='/* >>> deepseek-css >>> */
#custom-deepseek,
/* <<< deepseek-css <<< */'

BLOCK_CSS_RULES='/* >>> deepseek-rules >>> */
#custom-deepseek.offpeak {
    color: @Teal;
}

#custom-deepseek.peak {
    color: @warning;
}

/* <<< deepseek-rules <<< */'

BLOCK_AUTOSTART='# >>> deepseek-watch >>>
# DeepSeek peak/off-peak notifications
"$HOME"/.config/waybar/scripts/deepseek-peak.sh watch &

# <<< deepseek-watch <<<'

preflight() {
  [[ -L "$HOME/.config/waybar" ]] \
    || die "DeepSeek: ~/.config/waybar no es un symlink; ejecuta primero ./install.sh"
  command -v pkill >/dev/null || die "DeepSeek: falta pkill"
  command -v notify-send >/dev/null \
    || die "DeepSeek: falta notify-send (paquete libnotify)"
}

main() {
  preflight

  # Detener cualquier watcher previo (rutas antiguas o duplicados)
  pkill -f 'deepseek-peak[.]sh watch' || true

  link_file "$EXTRAS_DIR/deepseek-peak.sh" \
    "$HOME/.config/waybar/scripts/deepseek-peak.sh"
  link_file "$EXTRAS_DIR/custom-deepseek.jsonc" \
    "$HOME/.config/waybar/modules/custom-deepseek.jsonc"

  module_block_add "$BAR_JSONC" "deepseek-left" '^[[:space:]]*"disk"$' "$BLOCK_MODULES_LEFT"
  module_block_add "$BAR_JSONC" "deepseek-include" 'modules/disk[.]jsonc' "$BLOCK_INCLUDE"
  module_block_add "$BAR_CSS" "deepseek-css" '^#disk,$' "$BLOCK_CSS_SELECTOR"
  module_block_add "$BAR_CSS" "deepseek-rules" '^@keyframes blink-warning' "$BLOCK_CSS_RULES" before
  module_block_add "$AUTOSTART" "deepseek-watch" '^# OSD' "$BLOCK_AUTOSTART" before

  nohup "$HOME/.config/waybar/scripts/deepseek-peak.sh" watch >/dev/null 2>&1 &
  touch "$EXTRAS_DIR/.installed"

  if pgrep -x waybar >/dev/null; then
    "$DOTFILES_DIR/bin/reload-waybar"
  fi

  log "DeepSeek instalado: módulo en waybar + notificador peak/off-peak activo"
}

main "$@"
