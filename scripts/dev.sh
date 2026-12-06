#!/usr/bin/env bash
# Run the shell from this checkout with hot reload. Use inside `nix develop`.
set -euo pipefail
cd "$(dirname "$0")/.."
for f in shell/shaders/*.frag; do
  [[ "$f.qsb" -nt "$f" ]] || qsb --qt6 -o "$f.qsb" "$f"
done
[[ -n "${MRTHN_FONTS:-}" ]] && ln -sfn "$MRTHN_FONTS" shell/fonts
exec quickshell -p shell "$@"
