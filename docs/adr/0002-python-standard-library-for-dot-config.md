# Uso de Python 3 estándar para el Sincronizador dot-config

## Contexto
El repositorio utiliza principalmente Bash para módulos del instalador y utilidades sencillas de terminal. Sin embargo, el Sincronizador de Ajustes de Usuario requiere:
- Manipulación, serialización y validación estricta de estructuras JSON anidadas.
- Detección y análisis de archivos de escritorio XDG (`/usr/share/applications/*.desktop`).
- Interfaz interactiva fluida con Wofi mediante subprocesos y flujos de entrada/salida.
- Manejo de tipos de datos (conversión entre minutos, segundos y deshabilitación con `0`).

Realizar estas operaciones en Bash implicaría depender de herramientas complejas o de múltiples llamadas a `jq`, con alta propensión a fallos por quoting y validación.

## Decisión
Se decidió implementar `bin/dot-config` en Python 3 utilizando únicamente módulos de la biblioteca estándar (`json`, `sys`, `os`, `subprocess`, `argparse`, `pathlib`).

## Consecuencias
- Cero dependencias adicionales (no requiere paquetes pip externos).
- Operaciones atómicas y seguras al escribir archivos de configuración.
- Facilidad para mantener y extender la lógica de sincronización y los menús interactivos de Wofi.
