# Configuración centralizada de Ajustes de Usuario

## Contexto
Las preferencias del usuario (tiempos de inactividad de hypridle, aplicaciones predeterminadas y atajos de teclado) estaban dispersas en múltiples archivos con formatos heterogéneos (`hypridle.conf` en hyprlang, `programs.lua` y `keybinds.lua` en Lua, `.exports` en shell script, y tipos MIME en el sistema). Modificar una preferencia requería editar manualmente varios archivos o usar scripts ad-hoc propensos a errores sintácticos.

## Decisión
Se decidió adoptar un archivo declarativo central de **Ajustes de Usuario** (`config/settings.json`) como única fuente de verdad, junto con un **Sincronizador** (`bin/dot-config`) que proyecta los valores a los archivos correspondientes y recarga los demonios afectados de forma automática e idempotente.

## Consecuencias
- La configuración se versiona limpiamente en Git en un único lugar legible.
- Las herramientas interactivas (CLI y menús Wofi) solo necesitan leer y escribir sobre el archivo central.
- Los archivos generados o actualizados se mantienen en sincronía con el sistema completo (entorno, Hyprland y demonios).
