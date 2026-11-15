# Night Guard (extra opcional)

Apaga la PC todos los días a las **23:00** y bloquea el inicio de sesión de tu
usuario entre **23:00 y 03:00**. Es un extra: **no forma parte de `install.sh`**,
se instala aparte con el CLI `module`.

## Qué hace

| Hora | Acción |
|---|---|
| 22:50 | Aviso de escritorio (`notify-send` crítico) + `wall` en TTYs |
| 22:58 | Segundo aviso, con los minutos restantes |
| 23:00 | `systemctl poweroff` (apagado ordenado de systemd) |
| 23:00–03:00 | `pam_time` rechaza el login de tu usuario en `ly`, TTY (`login`) y SSH (`sshd`) |

## Cómo funciona

- **Apagado:** timer **de sistema** (`/etc/systemd/system/night-guard-poweroff.timer`).
  Es de sistema y no de usuario a propósito: funciona aunque no haya sesión
  abierta, no depende del bus de sesión y no lo puede parar un `systemctl --user`.
  `Persistent=false` evita que dispare tarde si la PC estaba apagada a las 23:00.
- **Avisos:** timer **de usuario** (`~/.config/systemd/user/night-guard-warn.timer`).
  Solo tiene sentido con sesión abierta, y así `notify-send` llega al bus de
  Hyprland/swaync sin trucos de `DBUS_SESSION_BUS_ADDRESS` desde root.
- **Bloqueo de login:** `/etc/security/time.conf` (bloque marcador
  `>>> night-guard >>>`). El módulo `pam_time` **ya está cableado** en
  `/etc/pam.d/system-auth` (línea `account required pam_time.so`), así que no se
  toca ningún archivo de `/etc/pam.d`. Las reglas:

  ```
  ly;*;<usuario>;!Al2300-0300
  login;*;<usuario>;!Al2300-0300
  sshd;*;<usuario>;!Al2300-0300
  ```

  Solo afectan a esos tres servicios: `sudo`, polkit y el desbloqueo de
  `hyprlock` siguen funcionando. El rango `2300-0300` termina antes de empezar,
  y `man 5 time.conf` define ese caso como "se aplica al día siguiente".
- `root` no queda restringido por TTY: es la vía de escape si algo se rompe.

## Límite importante: el botón de encendido

Entre 23:00 y 03:00 **la PC se puede encender**; ningún software puede impedir
la pulsación física del botón ni el "power on" del firmware (el BIOS de la
Vivobook no tiene horarios de arranque, solo alarma RTC). Lo que Night Guard
garantiza es que, si arranca en esa franja, **no se puede iniciar sesión**: `ly`
muestra su "Login failed" habitual (el mismo que una contraseña incorrecta) y a
las 03:00 el acceso vuelve solo, sin ningún timer adicional.

## Seguridad: no quedarte fuera

- La regla es **por usuario** (`ly;*;<usuario>;…`): `root` no está restringido.
  Si algo se rompe, `Ctrl+Alt+F2` + login de root permite arreglarlo sin live USB
  (`sudo passwd -S root` debe mostrar `P`; en esta máquina está activa).
- Solo se bloquean `ly`, `login` y `sshd`. `sudo`, polkit y `hyprlock` no pasan
  por esas reglas: una sesión ya abierta nunca pierde privilegios ni el
  desbloqueo.
- Fuera de 23:00–03:00 el acceso vuelve **solo**, sin timers ni pasos extra
  (comprobado con el harness PAM de la sección de verificación).
- Plan B sin sesión: TTY root → `module uninstall night-guard`, o live USB de
  Arch → borrar el bloque `>>> night-guard >>>` de `/etc/security/time.conf`.
- Lo peor que puede pasar no es un lockout, es que a las 23:00 se apague con
  trabajo sin guardar (la opción elegida fue "avisar y apagar igual").

## Casos límite

- **Suspensión/reanudación:** con `Persistent=false`, si la PC está suspendida a
  las 23:00 y reanudas a las 23:20, el apagado no se repite (evita apagones
  sorpresa al volver). El bloqueo de login sí sigue activo hasta las 03:00.
- **PC apagada a las 23:00:** el timer no hace "catch-up"; no se apaga sola al
  arrancar después (por eso el modo estricto queda como opción aparte).
- **Zona horaria:** todo se calcula en hora local (`America/Lima`). Si cambias
  de zona, los timers siguen la nueva automáticamente.
- **Sesión ya abierta:** el bloqueo solo afecta a logins nuevos; a las 23:00 el
  apagado cierra la sesión de todos modos.

## Requisitos

- Arch Linux con systemd.
- `pam` (provee `/usr/lib/security/pam_time.so`) — ya instalado.
- `libnotify` (`notify-send`) — ya instalado por `modules/10-system.sh`.
- `ripgrep` (`rg`).
- `gcc` y cabeceras PAM (`/usr/include/security/pam_appl.h`, paquete `pam`),
  solo para `verify.sh`.
- `ly` como display manager (el nombre del servicio PAM es `ly`). Si cambias de
  DM, ajusta las líneas de `time.conf` al servicio PAM que use (p. ej. `sddm`,
  `greetd`, `gdm-*`). El login por TTY (`login`) y SSH (`sshd`) no cambian.

## Instalación

```bash
module install night-guard
# equivalente: ./extras/night-guard/install.sh
```

Pide la contraseña **en tu terminal** (sudo) y hace:

1. Copia el bloque de `time.conf` a `/etc/security/time.conf` sustituyendo
   `@USER@` por tu usuario real (idempotente y reparable).
2. Instala `night-guard-poweroff.{service,timer}` en `/etc/systemd/system` y
   habilita el timer.
3. Enlaza `night-guard-warn.sh` en `~/.local/bin/` y
   `night-guard-warn.{service,timer}` en `~/.config/systemd/user/`, habilita el
   timer de usuario.
4. Marca el flag `extras/night-guard/.installed` (gitignored).

El bloqueo de login se aplica **de inmediato** a los nuevos inicios de sesión;
la sesión de Hyprland ya abierta no se ve afectada.

### Sin TTY para sudo (polkit)

Si no puedes dar la contraseña a `sudo` (por ejemplo, un agente que ejecuta
comandos sin terminal), el instalador admite las dos fases por separado:

```bash
# Fase privilegiada: polkit abre su diálogo gráfico (la clave se escribe ahí)
pkexec ~/.dotfiles/extras/night-guard/install.sh --system

# Fase de usuario: symlinks, timer de aviso y flag .installed
~/.dotfiles/extras/night-guard/install.sh --user
```

`--system` resuelve el usuario destino desde `PKEXEC_UID` (o desde `NG_USER=<usuario>`
si lo defines) y requiere un agente polkit corriendo (`polkit-gnome` está
instalado en estos dotfiles). `--user` es idempotente y se puede repetir.

## Verificación

```bash
# Timers activos y próxima ejecución
systemctl list-timers 'night-guard-*'
systemctl --user list-timers night-guard-warn.timer

# Fechas calculadas por systemd (debe ser hora local, America/Lima)
systemd-analyze calendar '*-*-* 23:00:00'
systemd-analyze calendar '*-*-* 22:50:00'

# Reglas PAM instaladas
rg night-guard /etc/security/time.conf

# Probar el aviso sin esperar a las 22:50
systemctl --user start night-guard-warn.service
journalctl --user -u night-guard-warn.service -n 20

# Probar el apagado sin esperar a las 23:00 (¡apaga de verdad!)
# systemctl start night-guard-poweroff.service
```

Prueba real de `pam_time` sin riesgo (no cierra tu sesión): añade temporalmente
una ventana de 5 minutos que cubra la hora actual y entra por un TTY libre
(Ctrl+Alt+F2). Debe rechazar el login; luego borra la línea.

```bash
# ejemplo con la hora actual 15:10 -> ventana 15:10-15:15
# (SUDO_USER es tu usuario: dentro de `sudo sh`, $USER sería root)
sudo sh -c 'printf "login;*;%s;!Al1510-1515\n" "${SUDO_USER:-$USER}" >> /etc/security/time.conf'
# Ctrl+Alt+F2 -> login de tu usuario: debe fallar hasta las 15:15
sudo sed -i '/!Al1510-1515/d' /etc/security/time.conf
```

### Verificación automática (harness PAM)

`verify.sh` compila `pamcheck.c` y evalúa la fase `account` real de PAM, sin
abrir ni cerrar sesiones:

```bash
pkexec ~/.dotfiles/extras/night-guard/verify.sh
# equivalente con TTY: sudo ~/.dotfiles/extras/night-guard/verify.sh
```

Comprueba contra la hora actual:

| Caso | Esperado |
|---|---|
| `ly`, `login`, `sshd` con la configuración real | ALLOW fuera de 23:00–03:00 |
| servicio aislado, rango completo sin negar | ALLOW (control positivo) |
| servicio aislado, rango completo negado | DENY (control negativo) |
| `!Al2300-0300` (cruza medianoche) | ALLOW fuera, DENY dentro |
| `!Al0300-2300` (complemento) | lo contrario |

Edita `/etc/security/time.conf` de forma temporal (con `trap` de restauración) y
termina verificando que el sha256 vuelve a ser el original; el bloque de Night
Guard nunca se toca. Sale con código ≠ 0 si algún caso falla. Salida real en
esta máquina (10:22 -05, fuera de ventana): los 9 checks `PASS`.

## Cambiar horarios

- Apagado: `OnCalendar=` en `night-guard-poweroff.timer` y, tras editar,
  `sudo systemctl daemon-reload && sudo systemctl restart night-guard-poweroff.timer`.
- Avisos: `OnCalendar=` en `night-guard-warn.timer` (líneas 22:50 y 22:58) y
  `systemctl --user daemon-reload && systemctl --user restart night-guard-warn.timer`.
- Bloqueo: la regla `!Al2300-0300` en `extras/night-guard/time.conf` +
  reinstalar (`module install night-guard`) o editar el bloque ya presente en
  `/etc/security/time.conf`.

Si mueves el apagado, mueve también la ventana de `time.conf`: el bloqueo no se
calcula a partir del timer, son dos piezas independientes.

## Desinstalación

```bash
module uninstall night-guard
```

Deshabilita y borra los dos timers/unidades (sistema y usuario), quita el bloque
marcador de `/etc/security/time.conf` dejando el archivo byte a byte como estaba
y elimina los symlinks. Se puede ejecutar varias veces sin efecto.

```bash
module uninstall night-guard
systemctl list-timers 'night-guard-*'          # sin resultados
rg night-guard /etc/security/time.conf || echo 'bloqueo eliminado'
git status --short extras/night-guard/          # sin .installed ni cambios de estado
```

## Archivos

| Archivo | Rol |
|---|---|
| `time.conf` | reglas `pam_time` canónicas (con `@USER@`) |
| `night-guard-poweroff.service` | apagado ordenado (`systemctl --no-block poweroff`) |
| `night-guard-poweroff.timer` | dispara el apagado a las 23:00 |
| `night-guard-warn.service` | unidad de usuario que lanza el aviso |
| `night-guard-warn.timer` | dispara el aviso a las 22:50 y 22:58 |
| `night-guard-warn.sh` | notificación crítica + `wall` |
| `common.sh` | helpers compartidos de `/etc/security/time.conf` |
| `pamcheck.c` | harness mínimo de `pam_acct_mgmt` (fase account) |
| `verify.sh` | verificación automática de `pam_time` (require root) |
| `install.sh` / `uninstall.sh` | usados por `bin/module` |
