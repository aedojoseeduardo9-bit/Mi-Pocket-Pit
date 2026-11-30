#!/usr/bin/env bash
# Pocket Pip — ícono: renderiza a Pip en 3D (Xvfb + OpenGL por software) con fondo transparente y arma el ícono
# de Google Play y las capas del ícono adaptable de Android con tools/icono.py.
# Uso: bash godot/tools/icono.sh <godot> <carpeta_de_trabajo>
set -eu
GODOT="${1:?falta la ruta de Godot}"
OUT="$(mkdir -p "${2:?falta la carpeta}" && cd "$2" && pwd)"
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
RES="${ICONO_RES:-1400x1400}"
"$GODOT" --headless --path "$PROJ" --import > "$OUT/import.log" 2>&1 || true
timeout 300 xvfb-run -a -s "-screen 0 ${RES}x24" "$GODOT" --path "$PROJ" --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "$RES" -- --retrato="$OUT/render" > "$OUT/retrato.log" 2>&1
ls "$OUT/render" | head -50
