# Waybar

Config de Waybar con Catppuccin (Mocha). La barra activa se elige en `config.jsonc` con el `include` del perfil correspondiente; `style.css` importa el tema y el `.css` de la barra activa.

## Estructura

```
.
├── config.jsonc          # Barra activa (include de bars/...)
├── style.css             # Importa theme/ y la css de la barra activa
├── bars/                 # Barras: activa (top/top-bar-2) + alternativas
│   ├── top/
│   │   ├── top-bar-1.jsonc / .css   # barra superior alternativa
│   │   └── top-bar-2.jsonc / .css   # barra superior activa
│   ├── left/vertical-bar.jsonc
│   └── bottom/bottom-bar.jsonc
├── modules/              # Config por módulo (cada uno en su propio jsonc)
├── theme/                # Paleta Catppuccin (theme.css importa el esquema)
├── scripts/              # Scripts auxiliares de módulos custom
└── power_menu.xml        # Menú del botón de apagado
```

La barra activa se cambia editando el `include` de `config.jsonc` y el `@import` de `style.css` (deben apuntar a la misma barra).

## Fuentes

La barra activa es `bars/top/top-bar-2`. Waybar prioriza **SF Pro Text** y mantiene Maple Mono NF, JetBrainsMono Nerd Font y Noto Sans como fuentes de respaldo (`theme/theme.css`). San Francisco y su variante monoespaciada se instalan desde AUR con `otf-san-francisco` y `otf-san-francisco-mono`.

## Módulo DeepSeek (horario de tarifa)

Indica en un vistazo si DeepSeek cobra tarifa completa o el **50% de descuento** por estar fuera de horas pico. Sirve para saber cuándo conviene darle uso intensivo o tirar del modelo pro.

- **Peak (caro):** `01:00–04:00` y `06:00–10:00` **UTC**, lunes a viernes.
- **Off-peak (mitad de precio):** todo lo demás, incluidos fines de semana completos.

> La evaluación se hace en **UTC**, no en hora local: en Perú (UTC-5) los bordes de día no calzan con un simple "lun–vie". Por eso el cálculo lo hace el script con aritmética sobre el epoch (sin `date -u`), no el `.jsonc`. Los feriados públicos chinos (en los que nunca hay peak) se ignoran.

**Es un extra, no va en el instalador general.** Se instala y desinstala por separado:

```bash
module install deepseek    # symlink + registro en la barra + notificador
module uninstall deepseek  # revierte todo (idempotente)
```

### Componentes

- `extras/deepseek/custom-deepseek.jsonc` — módulo `custom/deepseek` con `return-type: json`, `interval: 300` y `signal: 3` (SIGRTMIN+3). Al instalar se enlaza a `modules/custom-deepseek.jsonc`.
- `extras/deepseek/deepseek-peak.sh` — lógica compartida, dos modos:
  - `status` — imprime el JSON para waybar (`text`, `class`, `tooltip` con la próxima transición en hora local).
  - `watch` — bucle que lanza `notify-send` cuando cambia la tarifa. Lo arranca `module install deepseek` y, si está instalado, `config/hypr/scripts/autostart/services` en cada login; además dispara `pkill -RTMIN+3 -x waybar` para que el icono se refresque en el mismo instante.
- `bars/top/top-bar-2.css` — estilos registrados por el extra: `.offpeak` → `@Teal`, `.peak` → `@warning`. Iconos: `󰑯` (50% off-peak) y `󰀩` (tarifa completa).
- El registro en la barra ( `modules-left`, `include`, la `.css` y el autostart) son bloques marcadores idempotentes que añade `install.sh` y revierte `uninstall.sh` byte a byte.

### Horario local (Perú, UTC-5)

| Estado | Horario local |
|---|---|
| Peak | Dom 20:00–23:00 · Lun–Jue 01:00–05:00 y 20:00–23:00 · Vie 01:00–05:00 |
| Off-peak | Todo lo demás (incluye jueves/sábados completos y vie desde las 23:00) |

## Módulo MPD (reproductor de música)

Muestra el tema sonando en MPD (ncmpcpp) y permite controlarlo sin abrir la interfaz. No es un extra: va en el instalador porque forma parte de la config base.

- `modules/mpd.jsonc` — módulo nativo `mpd` de Waybar, a la izquierda tras el disco para no comprimir los indicadores de la derecha. Formato `▶/⏸/⏹ nombre de archivo` (`{filename}`, porque la biblioteca actual no tiene tags), tooltip con tiempo, `max-length: 32`.
- Clic izquierdo: abre `kitty --class ncmpcpp ncmpcpp`; clic derecho: `mpc toggle`; rueda: `mpc volume ±2`.
- Estilos en `bars/top/top-bar-2.css` (`#mpd`, `#mpd.paused`, `#mpd.disconnected`).
- Requiere `mpd` corriendo (`systemctl --user status mpd`). Ver [`docs/MUSIC.md`](../../docs/MUSIC.md).

## Módulo hyprsunset (luz cálida)

Toggle y ajuste del filtro de luz cálida de Hyprland desde la barra: un clic lo activa/desactiva, la rueda sube/baja la temperatura en pasos de `500K` (menos Kelvin = más cálido) y el botón central vuelve al perfil horario (`config/hypr/hyprsunset.conf`).

- `modules/custom-hyprsunset.jsonc` — módulo `custom/hyprsunset` con `return-type: json`, `interval: 60` y `signal: 4` (SIGRTMIN+4).
- `scripts/hyprsunset.sh` — acciones `status` (JSON para waybar), `toggle`, `warmer`/`cooler` (±500K) y `reset`. Lee el estado en vivo por IPC (`hyprctl hyprsunset identity get` / `temperature`), así que no guarda estado propio; tras cada acción lanza `pkill -RTMIN+4 -x waybar` para refresco instantáneo.
- Iconos: luna (`󰖔`, clase `.warm`) = filtro activo; sol (`󰖙`, `.off`) = apagado. Estilos en `bars/top/top-bar-2.css` (`@Yellow` / `@Teal`).
- También hay un toggle por teclado: `SUPER+F9` en `config/hypr/modules/keybinds.lua`.

> Si prefieres regular el **brillo percibido** en vez de la temperatura, hyprsunset también soporta gamma: `hyprctl hyprsunset gamma ±10` (el daemon lo limita a `max-gamma`). El módulo usa temperatura por defecto.

## Operación

- Añadir un módulo: crea `modules/<nombre>.jsonc`, inclúyelo en la barra con `modules-*` y añádelo al `include`.
- Añadir un módulo custom con script: crea el script en `scripts/`, hazlo ejecutable, y despliega su estilo en la `.css` de la barra.
- Recargar la barra: `~/.local/bin/reload-waybar`.

## Troubleshooting

- Si los iconos no aparecen, instala la Nerd Font correspondiente o ajusta `font-family` en `theme/theme.css`.
- Los `.jsonc` llevan comentarios y comas finales; valídalos con una herramienta tolerante a JSONC, no con `jq` estricto.
- Si un módulo custom no aparece, verifica que esté en `modules-*` **y** en el `include` de la barra.
