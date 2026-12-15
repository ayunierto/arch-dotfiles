# shellcheck shell=bash

log "Sistema base"

pkg_update

pkg_install \
  zsh git curl unzip base-devel \
  fzf ripgrep fd bat lsd jq ca-certificates libnotify \
  github-cli hyprpaper hypridle hyprlock hyprsunset \
  waybar swaync wofi kitty swayosd \
  grim slurp wl-clipboard wtype brightnessctl playerctl wmctrl wf-recorder ffmpeg \
  mpd mpc ncmpcpp mpd-mpris \
  wireplumber pavucontrol \
  network-manager-applet blueman \
  papirus-icon-theme gnome-themes-extra \
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk polkit-gnome \
  dolphin chromium zed \
  lm_sensors fish \
  noto-fonts-cjk noto-fonts-emoji ttf-jetbrains-mono-nerd \
  adwaita-fonts

# wifi-menu usa nmcli; habilita el servicio en instalaciones nuevas.
sudo systemctl enable NetworkManager || true
