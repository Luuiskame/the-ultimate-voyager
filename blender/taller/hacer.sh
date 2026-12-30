#!/bin/bash
# Modela todo en Blender (sin abrir ninguna ventana) y escribe modelos.json. Después: node tools/modelos.js
#   ./hacer.sh                                    solo exporta
#   ./hacer.sh C:/ruta/foto.png Armas lado 4      además, una foto de todas (grupo o nombres; lado, tres, frente, alto o detras; columnas)
D="$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd)"
"${BLENDER:-/y/APPS/blender/blender.exe}" -b --factory-startup -P "$D/hacer.py" -- "$@" 2>&1 | grep -E "MODELO|FOTO|Error|error|Traceback|line " | head -"${LINEAS:-80}"
