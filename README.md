# MRTHN-SHL

> [!WARNING]
> **Not install-ready.** This shell is in early development and hasn't been tested on a real daily-driver setup yet. Don't put it in your config expecting it to work. This notice goes away when the maintainer has run it on their own machine and says so.

A desktop shell for [niri](https://github.com/YaLTeR/niri) (Hyprland later), built with [Quickshell](https://quickshell.org), with a visual language inspired by the retro-futurist graphic design of Bungie's *Marathon*: flat high-contrast blocks, one strong color at a time, pixel dissolves, glitch hits, ring meters and typed-in text.

This is a fan-made, unofficial project. It contains no Bungie or Marathon logos, names, fonts or assets; all glyphs and labels are original.

## Status

Phase 0 of [the plan](docs/PLAN.md): foundation.

- [x] Nix flake: package, home-manager module, dev shell
- [x] niri backend (event stream over `$NIRI_SOCKET`) behind one `Compositor` service; basic Hyprland backend
- [x] Theme tokens, six color "channels", intensity modes (`full` / `calm` / `off`)
- [x] Shader effects: pixel dissolve, glitch slice, scanlines; ring meter, rolling numbers, scramble text
- [x] Style lab window for picking fonts and colors
- [x] Test bar on every monitor + performance test (`mrthn-shl perf-test`)
- [ ] Fonts and colors picked in the style lab
- [x] Performance gate passed on real hardware

Phase-0 gate (3 monitors, niri, AMD): ~210 MB RSS, 0 dropped frames of 36k, worst frame 6.3 ms.

Phase 1 (in progress): daily-driver core.

- [x] Bar: workspaces, tray, keyboard layout, volume, mic, clock
- [x] Volume / mic OSD
- [x] Notification daemon: popups, history panel, do-not-disturb, per-app rate limit
- [x] `mrthn-shl preview`: runs the whole shell inside a nested niri window
- [ ] Tested on real hardware

## Try it (development only)

```sh
nix run github:Evelynnsrepos/MRTHN-SHL            # starts the test bar on every monitor
nix run github:Evelynnsrepos/MRTHN-SHL -- lab     # toggles the style lab (shell must be running)
nix run github:Evelynnsrepos/MRTHN-SHL -- perf-test
nix run github:Evelynnsrepos/MRTHN-SHL -- preview # whole shell in a window, safe next to your current shell
```

The preview runs its own niri and its own D-Bus session, so its notifications and tray never touch your real desktop.
Inside it (Mod is Alt, because niri runs as a window): Mod+Shift+N sends demo notifications, Mod+N opens the history, Mod+L the style lab, Mod+Shift+E quits.

Quit your current bar/notification shell first if they overlap. Stop it with `pkill -f mrthn-shl` or Ctrl+C.

From a checkout, with hot reload:

```sh
nix develop
scripts/dev.sh
```

## Commands

`mrthn-shl ipc <function>`: `lab`, `notifications toggle|open|close|clear|dnd`, `volume up|down|mute|mic`, `perf start|stop`, `perfReport`, `channel RED|LIME|UPLINK|SIGNAL|VOX|NEURO`, `intensity full|calm|off`, `status`.

There is intentionally no IPC function that runs arbitrary commands.

## Config

`~/.config/mrthn-shl/config.json` (or `programs.mrthn-shl.settings` in home-manager):

```json
{ "version": 1, "channel": "LIME", "intensity": "full" }
```

Unknown or invalid values fall back to defaults with a warning; a broken file never crashes the shell.

## Development rules

- All text goes through `Components/MText.qml` (plain text only). `scripts/check-text.sh` fails the build otherwise.
- Pure logic lives in `shell/Services/*.js` and is unit-tested (`node tests/run.mjs`).
- `nix flake check` runs the build, tests and checks; CI runs it on every push.

## Credits

See [CREDITS.md](CREDITS.md). Licensed MIT.
