# shellcheck shell=bash

log "Symlinks"

link_file "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
link_file "$DOTFILES_DIR/.aliases" "$HOME/.aliases"
link_file "$DOTFILES_DIR/.exports" "$HOME/.exports"
link_file "$DOTFILES_DIR/.gitconfig" "$HOME/.gitconfig"

link_file "$DOTFILES_DIR/config/gtk/gtk-3.0" "$HOME/.config/gtk-3.0"
link_file "$DOTFILES_DIR/config/gtk/gtk-4.0" "$HOME/.config/gtk-4.0"
link_file "$DOTFILES_DIR/config/opencode/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
link_file "$DOTFILES_DIR/config/opencode/themes" "$HOME/.config/opencode/themes"
link_file "$DOTFILES_DIR/config/hypr" "$HOME/.config/hypr"
link_file "$DOTFILES_DIR/config/kitty" "$HOME/.config/kitty"
link_file "$DOTFILES_DIR/config/swaync" "$HOME/.config/swaync"
link_file "$DOTFILES_DIR/config/swayosd" "$HOME/.config/swayosd"
link_file "$DOTFILES_DIR/config/waybar" "$HOME/.config/waybar"
link_file "$DOTFILES_DIR/config/wofi" "$HOME/.config/wofi"
link_file "$DOTFILES_DIR/config/mpd" "$HOME/.config/mpd"
link_file "$DOTFILES_DIR/config/ncmpcpp" "$HOME/.config/ncmpcpp"

mkdir -p "$HOME/.local/bin"

link_file "$DOTFILES_DIR/bin/reload-swaync" "$HOME/.local/bin/reload-swaync"
link_file "$DOTFILES_DIR/bin/reload-waybar" "$HOME/.local/bin/reload-waybar"
link_file "$DOTFILES_DIR/bin/screen-recorder" "$HOME/.local/bin/screen-recorder"
link_file "$DOTFILES_DIR/bin/wofi-emoji" "$HOME/.local/bin/wofi-emoji"
link_file "$DOTFILES_DIR/bin/wifi-menu" "$HOME/.local/bin/wifi-menu"
link_file "$DOTFILES_DIR/bin/module" "$HOME/.local/bin/module"
link_file "$DOTFILES_DIR/bin/dot-config" "$HOME/.local/bin/dot-config"
link_file "$DOTFILES_DIR/bin/transcribir" "$HOME/.local/bin/transcribir"

chmod +x \
  "$HOME/.local/bin/reload-swaync" \
  "$HOME/.local/bin/reload-waybar" \
  "$HOME/.local/bin/screen-recorder" \
  "$HOME/.local/bin/wofi-emoji" \
  "$HOME/.local/bin/wifi-menu" \
  "$HOME/.local/bin/module" \
  "$HOME/.local/bin/dot-config" \
  "$HOME/.local/bin/transcribir"

# Genera los archivos derivados y aplica los ajustes de usuario
"$HOME/.local/bin/dot-config" apply --no-reload

# Los scripts de autostart se lanzan por ruta desde hyprland.lua (hl.exec_cmd),
# así que necesitan el bit de ejecución en el repo.
chmod +x "$DOTFILES_DIR"/config/hypr/scripts/autostart/*

# Reproductor de música (MPD + ncmpcpp): los datos mutables viven fuera del repo
# (ver config/mpd/mpd.conf), así que aquí solo se crean sus directorios.
mkdir -p "$HOME/Music" \
         "$HOME/.local/share/mpd/playlists" \
         "$HOME/.local/share/ncmpcpp" \
         "$HOME/.cache/mpd"

user_service_enable mpd.service
user_service_enable mpd-mpris.service

# Primera indexación de ~/Music; auto_update "yes" cubre los cambios posteriores.
mpc --host=127.0.0.1 update --wait || warn "MPD aún no pudo indexar ~/Music (copia tu música y ejecuta: mpc update --wait)"
