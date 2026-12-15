# Arch Hyprland Dotfiles

Entorno de desarrollo reproducible para Arch Linux: instalador bash modular y configs de Hyprland/Hyprlock/Hyprpaper/Hypridle/Waybar/Kitty/Wofi/SwayNC/SwayOSD, con extras opcionales.

![Escritorio](docs/desktop.png)

## Índice

- [Requisitos previos](#requisitos-previos)
- [Instalación](#instalación)
- [Estructura](#estructura)
- [Módulos del instalador](#módulos-del-instalador)
- [Documentación](#documentación)
- [Extras opcionales](#extras-opcionales)
- [Gestor de extras (`module`)](#gestor-de-extras-module)
- [Transcribir audios (`transcribir`)](#transcribir-audios-transcribir)
- [Contributing](#contributing)
- [Licencia](#licencia)

## Requisitos previos

- **Arch Linux** (el bootstrap lo verifica vía `/etc/os-release`).
- **Hyprland instalado** — el instalador configura sus herramientas (`hyprpaper`, `hypridle`, `hyprlock`, `hyprsunset`) y los portales (`xdg-desktop-portal-hyprland`), pero **no instala el compositor**.
- Un usuario normal con **`sudo`** (no se ejecuta como root).
- **Conexión a internet**.
- `git`, `curl` y `unzip` — el bootstrap los instala si faltan.

## Instalación

### Rápida

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/ayunierto/arch-dotfiles/main/bootstrap.sh)"
```

### Manual

```bash
git clone https://github.com/ayunierto/arch-dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install.sh
```

Es idempotente: los archivos existentes se respaldan como `<archivo>.bak.<epoch>` antes de reemplazarse por symlinks. Al terminar, abre una terminal nueva o ejecuta `exec zsh`.

## Estructura

```
.dotfiles/
├── bootstrap.sh      # clona el repo y lanza install.sh (solo Arch)
├── install.sh        # carga lib/ y ejecuta modules/ en orden
├── lib/              # helpers (pacman, AUR, symlinks, systemd, bloques de módulos, logs)
├── modules/          # pasos del instalador (10..90)
├── config/           # gtk, hypr, kitty, mpd, ncmpcpp, opencode, swaync, swayosd, waybar, wofi
├── bin/              # module, transcribir, wifi-menu, wofi-emoji, screen-recorder, reload-waybar, reload-swaync
├── docs/             # guías adicionales
└── extras/           # extras opcionales (no los instala install.sh)
```

`~/.zshrc`, `~/.aliases`, `~/.exports`, `~/.gitconfig`, los temas de opencode (`~/.config/opencode/themes`) y `~/.config/{gtk-3.0,gtk-4.0,hypr,kitty,mpd,ncmpcpp,swaync,swayosd,waybar,wofi}` son symlinks a este repo. Edita aquí, no las copias enlazadas.

## Módulos del instalador

Se ejecutan al hacer `source`, en orden numérico:

- `10-system.sh` — paquetes base vía `pacman`
- `20-aur.sh` — paquetes AUR vía `yay`
- `30-zsh.sh` — Oh My Zsh + plugins
- `40-node.sh` — NVM + Node LTS
- `45-gtk.sh` — tema GTK y cursor vía gsettings (libadwaita/GTK4)
- `50-dotfiles.sh` — symlinks de configs
- `70-docker.sh` — Docker + grupo
- `90-finish.sh` — ajustes finales

## Documentación

Explicaciones detalladas en páginas aparte:

- **Atajos de teclado** — tabla completa de atajos de Hyprland, definidos en `config/hypr/modules/keybinds.lua`. Ver [`docs/KEYBINDS.md`](docs/KEYBINDS.md).
- **Sistema de temas** — cómo se definen los colores por capas (waybar/swaync/swayosd, apps GTK, opencode, kitty y hypr). Ver [`docs/THEMING.md`](docs/THEMING.md).
- **Waybar** — barra activa, fuentes y módulos custom (hyprsunset; DeepSeek es un extra). Ver [`config/waybar/README.md`](config/waybar/README.md).
- **Utilidades** — menú Wi-Fi, selector de emojis y grabador de pantalla. Ver [`docs/UTILITIES.md`](docs/UTILITIES.md).
- **Música** — MPD + ncmpcpp + mpc, con módulo en Waybar y `SUPER + N`. Ver [`docs/MUSIC.md`](docs/MUSIC.md).
- **Android SDK CLI** — Android SDK Command Line Tools para Expo / React Native. Ver [`docs/COMMAND_LINE_TOOLS.md`](docs/COMMAND_LINE_TOOLS.md).
- **Thermal Guard** — ajuste automático de potencia en AMD Ryzen (extra opcional). Ver [`extras/thermal-guard/README.md`](extras/thermal-guard/README.md).
- **DeepSeek** — indicador de tarifa peak/off-peak en waybar (extra opcional, `module install deepseek`). Ver [`extras/deepseek/README.md`](extras/deepseek/README.md).

## Extras opcionales

No forman parte de `install.sh`; se instalan aparte porque son específicos de un perfil concreto:

- **DeepSeek** (`extras/deepseek/`): indicador de tarifa peak/off-peak en waybar. Se instala con `module install deepseek`. Ver [`extras/deepseek/README.md`](extras/deepseek/README.md).
- **Thermal Guard** (`extras/thermal-guard/`): ajuste automático de potencia en AMD Ryzen por temperatura. Instalación manual (`./extras/thermal-guard/install.sh`). Ver [`extras/thermal-guard/README.md`](extras/thermal-guard/README.md).

## Gestor de extras (`module`)

`bin/module` (enlazado a `~/.local/bin/module` por `install.sh`) es el CLI para instalar y desinstalar extras **de forma independiente**, sin tocar el instalador general:

```bash
module list                 # extras disponibles y su estado (instalado / no instalado)
module install deepseek     # instala el extra
module uninstall deepseek   # lo revierte por completo (idempotente)
```

Cómo funciona:

- Cada extra compatible vive en `extras/<nombre>/` con su propio `install.sh`, `uninstall.sh` y `README.md`; `bin/module` solo los despacha (no contiene lógica del extra).
- Los **archivos propios** del extra (scripts, módulos de waybar…) se enlazan con `link_file` hacia su ubicación en `~/.config`, como el resto del repo.
- El **registro en archivos compartidos** (lista de módulos de la barra, `include`, CSS, autostart de Hyprland…) se hace con **bloques marcadores idempotentes**:
  ```
  // >>> id >>>     (install.sh los añade una sola vez)
  ...contenido...
  // <<< id <<<
  ```
  Los helpers `module_block_add` / `module_block_del` de `lib/module.sh` los insertan y borran **byte a byte**, así que `module install X` seguido de `module uninstall X` deja el repo limpio.
- El estado de cada extra se guarda en el flag `extras/<nombre>/.installed` (gitignored), que consulta `module list`.
- Mientras un extra está instalado, sus bloques marcan los archivos compartidos como modificados: `git status` sucio es **esperado**. Tras `module uninstall`, `git diff` queda vacío.

> `module uninstall` detiene también cualquier proceso que el extra haya arrancado (p. ej. el watcher `deepseek-peak.sh watch`) y recarga la barra si waybar está corriendo.

## Transcribir audios (`transcribir`)

`bin/transcribir` (enlazado a `~/.local/bin/transcribir`) envuelve `whisper-cli` de [whisper.cpp](https://github.com/ggml-org/whisper.cpp) para pasar de audio a `.txt` sin repetir parámetros:

```bash
transcribir ~/Downloads/Franklin\ Torres\ Guerra.mp3   # -> ./franklin-torres-guerra.txt
transcribir ~/Downloads/*.opus                          # un .txt por audio
transcribir -m small nota.ogg                           # sin menú, con el modelo small
transcribir -l en -o ~/Transcripciones charla.m4a       # otro idioma y carpeta de salida
```

- **Elegir modelo**: sin `-m`, abre un menú (`fzf`, o uno numerado si no está) con los `ggml-*.bin` de `~/whisper.cpp/models` y su tamaño; `large-v3-turbo` va primero. Para saltarlo: `-m small` (nombre corto o ruta a un `.bin`), `-d` (usa `large-v3-turbo`) o la variable `WHISPER_MODEL`. Fuera de una terminal no pregunta y usa `large-v3-turbo`.
- Por defecto: idioma `es`, 8 hilos y salida en el directorio actual. Opciones: `-l IDIOMA` (`auto` detecta), `-m MODELO`, `-d`, `-t HILOS`, `-o CARPETA`, `-h`.
- El nombre del `.txt` es el del audio en minúsculas, sin acentos y con guiones.
- Convierte antes con `ffmpeg` a WAV 16 kHz mono, así acepta también notas de voz (`.opus`, `.m4a`) que `whisper-cli` no lee.
- **whisper.cpp no lo instala `install.sh`**: se espera compilado en `~/whisper.cpp` (`build/bin/whisper-cli` y el modelo en `models/`). Se cambia con las variables `WHISPER_DIR` y `WHISPER_MODEL`.

## Contributing

No dudes en abrir incidencias y solicitudes de fusión con las correcciones.

## Licencia

MIT, ver `LICENSE`.
