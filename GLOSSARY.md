# Dotfiles Settings Context

Gestión y sincronización de preferencias de usuario del sistema (inactividad, programas predeterminados y atajos de teclado) en Arch Linux y Hyprland.

## Language

**Ajustes de Usuario**:
Estructura de datos declarativa y centralizada donde residen los valores de configuración preferidos por el usuario.
_Avoid_: Opciones del sistema, dotfiles config

**Sincronizador**:
Motor responsable de leer los Ajustes de Usuario y proyectarlos en las configuraciones específicas del sistema y demonios.
_Avoid_: Compilador, parcheador, installer

**Temporizador de Inactividad**:
Definición de umbrales temporales en segundos para las fases de inactividad (bloqueo de pantalla, apagado de monitor y suspensión) gestionadas por hypridle.
_Avoid_: Sleep timeout, lock delay

**Programa Predeterminado**:
Definición canónica de una aplicación para un rol del sistema (editor, navegador, terminal, gestor de archivos, menú), sincronizada entre Hyprland, variables de entorno de shell y asociaciones MIME.
_Avoid_: Default app, programa favorito

**Atajo de Usuario**:
Mapeo clave entre una combinación de teclas configurables y una acción de usuario o lanzamiento de aplicación.
_Avoid_: Hotkey, keybinding interno, bind del compositor

**Menú de Ajustes**:
Interfaz interactiva basada en Wofi para inspeccionar y alterar visualmente los Ajustes de Usuario y disparar la recarga del sistema.
_Avoid_: Panel de control, preferences GUI, selector

**Radio Wi-Fi**:
Estado encendido/apagado del transmisor inalámbrico del equipo. Apagada, no hay escaneo ni conexión Wi-Fi posible; es distinto de desconectarse de una red concreta con la radio encendida.
_Avoid_: Desconectar el Wi-Fi, modo avión (que abarca también Bluetooth)
