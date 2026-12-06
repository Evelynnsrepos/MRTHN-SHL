#!/usr/bin/env bash
# `mrthn-shl preview`: a nested niri in a normal window with the shell inside, on its own
# D-Bus session so its notification server and tray never touch your real desktop.
set -euo pipefail
dir="${MRTHN_SHELL_DIR:?}"
command -v niri >/dev/null || { echo "preview needs niri on PATH" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
term=$(command -v kitty || command -v foot || command -v alacritty || true)

# Demo notifications a few seconds in, so popups and history have something to show.
cat > "$tmp/demo.sh" <<'DEMO'
#!/usr/bin/env bash
sleep 4
notify-send -a "Uplink" "Incoming signal" "Operator online. All systems nominal."
sleep 1.5
notify-send -a "Chat" -A default=Open -A later=Later "New message" "Preview notification with two actions." &  # -A makes notify-send wait for an answer
sleep 1.5
notify-send -u critical -a "System" "Priority alert" "Critical notifications stay until dismissed."
DEMO
chmod +x "$tmp/demo.sh"

{
  echo 'input {'
  echo '  keyboard {'
  echo '    xkb { layout "us,de"; }'
  echo '  }'
  echo '}'
  echo 'prefer-no-csd'
  echo 'hotkey-overlay { skip-at-startup; }'
  echo 'workspace "Preview"'
  echo 'workspace "Test"'
  # shortcut: preview starts quickshell directly (no --no-duplicate) so it can run next to a real instance; IPC from outside the preview may then hit either one.
  printf 'spawn-at-startup "quickshell" "-p" "%s"\n' "$dir"
  printf 'spawn-at-startup "%s"\n' "$tmp/demo.sh"
  echo 'binds {'
  [[ -n "$term" ]] && printf '  Mod+Return { spawn "%s"; }\n' "$term"
  echo '  Mod+Q { close-window; }'
  echo '  Mod+1 { focus-workspace 1; }'
  echo '  Mod+2 { focus-workspace 2; }'
  echo '  Mod+Space { switch-layout "next"; }'
  printf '  Mod+N { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "notifications" "toggle"; }\n' "$dir"
  printf '  Mod+L { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "lab"; }\n' "$dir"
  printf '  Mod+D { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "launcher"; }\n' "$dir"
  printf '  Mod+Shift+N { spawn "%s"; }\n' "$tmp/demo.sh"
  printf '  Mod+Shift+S { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "screenshot"; }\n' "$dir"
  printf '  Mod+V { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "clipboard"; }\n' "$dir"
  printf '  Mod+S { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "dashboard"; }\n' "$dir"
  printf '  Mod+O { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "overview"; }\n' "$dir"
  printf '  Mod+Shift+P { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "power"; }\n' "$dir"
  printf '  Mod+Shift+L { spawn "quickshell" "ipc" "-p" "%s" "call" "mrthn" "lock"; }\n' "$dir"
  # Fallback if the shell dies while locked: niri stays locked and lets another locker take over.
  if command -v swaylock >/dev/null; then echo '  Mod+Ctrl+Shift+L allow-when-locked=true { spawn "swaylock"; }'; fi
  echo '  Mod+Shift+E { quit skip-confirmation=true; }'
  echo '}'
} > "$tmp/niri.kdl"

if [[ "${1:-}" == "--print-config" ]]; then cat "$tmp/niri.kdl"; exit 0; fi
niri validate -c "$tmp/niri.kdl" >/dev/null

echo "MRTHN preview: in the window, Alt is Mod. Alt+D launcher, Alt+O overview, Alt+S dashboard, Alt+Shift+S screenshot, Alt+V clipboard, Alt+Shift+P power menu (simulated), Alt+Shift+L lock, Alt+N history, Alt+L style lab, Alt+Shift+N demo notifications, Alt+Shift+E quit."
dbus_args=()
[[ -n "${MRTHN_DBUS_CONFIG:-}" ]] && dbus_args=(--config-file="$MRTHN_DBUS_CONFIG")
MRTHN_SIMULATE_POWER=1 MRTHN_NO_POLKIT=1 dbus-run-session "${dbus_args[@]}" -- niri -c "$tmp/niri.kdl"
