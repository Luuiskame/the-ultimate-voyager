#!/bin/bash
# uso: correr.sh guion.py [args]   (Blender en segundo plano; no toca ninguna ventana abierta)
D="Y:/robloxgames/the ultimate voyager/blender"; S="$(cygpath -m "$LOCALAPPDATA")/Temp/claude/s/644325557447/scratchpad"; mkdir -p "$S/out"
export VOY_FUENTES="$S" VOY_OUT="$S/out"; g=$1; shift
"/y/APPS/blender/blender.exe" -b --factory-startup -P "$D/$g" -- "$@" 2>&1 | grep -E "RENDER|PNG|Error|error|File|Traceback|line|INFO" | grep -v "| INFO" | head -${LINEAS:-60}
