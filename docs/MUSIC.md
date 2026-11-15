# Reproductor de música (MPD + ncmpcpp + mpc)

Reproductor local cliente/servidor: **MPD** suena en segundo plano (salida PipeWire), **ncmpcpp** es la interfaz de terminal y **mpc** el control por línea de comandos. `mpd-mpris` expone MPD por MPRIS para que `playerctl`, las teclas multimedia y otros clientes lo controlen.

## Componentes y archivos

| Pieza | Ruta |
| --- | --- |
| Paquetes | `mpd`, `mpc`, `ncmpcpp`, `mpd-mpris` (`modules/10-system.sh`) |
| Config de MPD | `config/mpd/mpd.conf` → `~/.config/mpd` (symlink) |
| Config de ncmpcpp | `config/ncmpcpp/config` → `~/.config/ncmpcpp` (symlink) |
| Música | `~/Music` (`music_directory`) |
| Base de datos | `~/.cache/mpd/database` (reconstruible con `mpc update`) |
| Estado y stickers | `~/.local/share/mpd/` |
| Playlists | `~/.local/share/mpd/playlists/` (no se versionan) |
| Servicios | `mpd.service` y `mpd-mpris.service` de usuario (`modules/50-dotfiles.sh`) |

El directorio `~/.config/mpd` solo contiene `mpd.conf`: la base de datos, el estado y las playlists se escriben fuera del repo, así que `git status` no se ensucia.

## Uso

Abrir la interfaz con `SUPER + N` (kitty + ncmpcpp) o desde la terminal:

```bash
ncmpcpp
```

El atajo nuevo de Hyprland estará disponible tras cerrar sesión y volver a entrar. Hasta entonces usa `ncmpcpp` o el clic en Waybar.

Dentro de ncmpcpp: `1` cola, `2` navegador, `3` búsqueda, `4` biblioteca y `l` letras. `Enter` reproduce, `Space` añade/quita de la cola, `p` pausa/reanuda, `s` detiene, `>`/`<` siguiente/anterior, `+`/`-` volumen y `q` sale (MPD sigue sonando).

Control rápido con `mpc`:

```bash
mpc update --wait     # indexar ~/Music tras copiar música nueva
mpc add /             # añadir toda la biblioteca a la cola
mpc play              # reproducir
mpc status            # estado actual
mpc toggle            # play/pausa
mpc next              # siguiente canción (mpc prev para la anterior)
mpc volume +5         # subir volumen (mpc volume -5 para bajarlo)
mpc outputs           # ver salidas disponibles
```

La barra superior (Waybar) muestra el tema actual: clic izquierdo abre ncmpcpp, clic derecho hace play/pausa y la rueda ajusta el volumen de MPD. `auto_update "yes"` detecta automáticamente los archivos nuevos.

> La biblioteca actual no tiene etiquetas ID3 (solo nombre de archivo), así que `modules/mpd.jsonc` usa `{filename}` en la barra. Si etiquetas tu música, cambia ese formato a `{title}` (y el tooltip) para mostrar artista/álbum.

## Visualizador

Está **desactivado** por defecto porque la salida `fifo` extra puede bloquear la reproducción si se cierra ncmpcpp mientras suena música. Con el visualizador apagado, `config/ncmpcpp/config` apunta a `/dev/null` y a la salida `PipeWire` solo para que ncmpcpp no muestre avisos al arrancar. Para activarlo:

1. En `config/mpd/mpd.conf`, descomenta el bloque `audio_output` de tipo `fifo`.
2. En `config/ncmpcpp/config`, pon `visualizer_data_source = ~/.cache/mpd/fifo` y `visualizer_output_name = ncmpcpp fifo`, y descomenta el resto de `visualizer_*`.
3. `systemctl --user restart mpd` y abre la pantalla del visualizador (`8` por defecto en ncmpcpp).

## Problemas comunes

```bash
systemctl --user status mpd mpd-mpris
journalctl --user -u mpd -n 50 --no-pager
mpc status
```

- **`Connection refused`**: MPD no está corriendo o escucha en otra dirección. La config usa `127.0.0.1:6600` y `.exports` define `MPD_HOST=127.0.0.1` (evita que `localhost` resuelva a `::1`).
- **No suena**: comprueba `mpc outputs` (salida `PipeWire` habilitada) y el sink por defecto con `pactl info`.
- **Biblioteca vacía**: verifica que `~/Music` exista y ejecuta `mpc update --wait`.
- **Las teclas multimedia controlan otro reproductor**: `playerctl` elige un reproductor MPRIS; con varios activos usa `playerctl --player=mpd ...` o cierra el otro cliente.
- **Tras reinstalar**: `./install.sh` deja paquetes, configs y servicios listos; solo hay que volver a copiar `~/Music` y ejecutar `mpc update --wait` (las playlists no se versionan).

Para recuperar esta configuración desde el bootstrap remoto, primero guarda estos cambios en un commit y súbelos a tu repositorio. La música y las playlists requieren su propio respaldo.
