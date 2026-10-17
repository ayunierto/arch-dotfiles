# DeepSeek (tarifa peak/off-peak)

Módulo optativo de waybar que muestra el estado de la tarifa de DeepSeek
(`tarifa completa` en peak, `50% de descuento` en off-peak) y notifica los
cambios de horario. No forma parte del instalador general: se instala y
desinstala por separado con el CLI `module`.

## Horarios

- Peak: 01:00–04:00 y 06:00–10:00 **UTC**, de lunes a viernes
  (local Lima: Dom 20-23h, Lun-Jue 01-05h y 20-23h, Vie 01-05h).
- Todo lo demás: 50% de descuento.
- El cálculo es 100% local (aritmética sobre epoch, sin llamadas a la API).

## Instalación

```bash
module install deepseek
```

Qué hace:

1. Symlinks `~/.config/waybar/scripts/deepseek-peak.sh` y
   `~/.config/waybar/modules/custom-deepseek.jsonc` → este directorio.
2. Registra el módulo en los archivos compartidos (bloques marcadores
   idempotentes) en `bars/top/top-bar-2.jsonc`, `bars/top/top-bar-2.css` y
   `hypr/scripts/autostart/services`.
3. Arranca el notificador (`deepseek-peak.sh watch`) y recarga waybar.

## Desinstalación

```bash
module uninstall deepseek
```

Detiene el notificador, revierte todos los registros (los archivos
compartidos vuelven a su estado base byte a byte), quita los symlinks y
recarga waybar. Se puede ejecutar varias veces sin efecto.

## Estado

```bash
module list
```

## Requisitos

- Los dotfiles generales ya instalados (`./install.sh` → symlink de
  `~/.config/waybar`).
- `libnotify` (`notify-send`) — ya instalado por `modules/10-system.sh`.
- Sin paquetes propios ni servicios systemd.

## Archivos

| Archivo | Rol |
|---|---|
| `deepseek-peak.sh` | `status` (JSON para waybar) y `watch` (notificador) |
| `custom-deepseek.jsonc` | definición del módulo waybar (intervalo 300s, señal 3) |
| `install.sh` / `uninstall.sh` | usados por `bin/module` |
