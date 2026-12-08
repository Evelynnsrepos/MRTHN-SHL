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

- [x] Edge frame instead of a bar: workspaces down the left with the workspace name sideways, focused window as a subtitle, codes/status/tray on top, clock bottom right
- [x] Volume / mic OSD
- [x] Notification daemon: popups, history panel, do-not-disturb, per-app rate limit
- [x] `mrthn-shl preview`: runs the whole shell inside a nested niri window
- [ ] Tested on real hardware

Phase 2 (in progress): input, security and the video-based layout.

- [x] Launcher: app search, `=` calculator (copies the result), terminal-style prompt
- [x] Power menu: lock, suspend, log out, reboot, shut down, each confirmed with `ASSERT: …?`
- [x] Lock screen (ext-session-lock + PAM), re-locks after a shell crash. Black field with a giant clock, a 72-tick key ring that fills as you type (typed keys show only as blocks), leader lines to uptime and channel readouts, and a STAND BY plate on a wrong key. Shows user, host and how many messages are held, never their contents. Stacks vertically on portrait screens
- [x] Overview: the monitor's workspaces as an orbit map, windows listed per workspace
- [x] Layout and motion rebuilt from the video (wipe, cut, draw, decode, color flood, dissolve, glitch)
- [x] Quality of life: workspace-switch band, dashboard (calendar, media, audio outputs, Wi-Fi with a key prompt for new networks, Bluetooth, battery), screenshot area picker, opt-in clipboard history, polkit password prompt
- [x] Motion pass: cold-start sequence once per login (click skips), rolling clock digits, hazard-band warning screen for password prompts, a word-wall shutter that slams shut on lock and unlock, overview radar sweep with sonar ping, notifications that burn down a timer line and slide out
- [ ] Lock tested with your real password in the preview, then on the real session

Phase 4 (in progress): keys and choreography.

- [x] Keybind editor (Mod+F2): pick an action, press the new keys, saved at once and picked up live by niri
- [x] One timing grammar for every panel; panels build block by block (placeholder first, then content) and close by squeezing to a line; the workspace strip rolls the sector number
- [x] Settings screen (Mod+F3): channel, motion, color source, pinned colors, wallpaper folder and picker, clipboard, terminal; writes config.json and applies live
- [x] Optional wallpaper drawn by the shell (`background: true`), new images wipe in
- [x] Other apps follow the shell's colors (opt-in, `appTheme: true`): GTK 3/4 (Nautilus and other libadwaita apps), Qt via qt5ct/qt6ct and KDE color schemes (Dolphin, Kate), Steam (Millennium's Material-Theme), foot, kitty, ghostty, niri borders
- [ ] App theming tested on the real session
- [x] Marathon line layer: the boot opens from one point into rings; the dashboard grows a telemetry field (live CPU, memory, load, uptime, held messages on a fan of leader lines, read from /proc only while it is open); the overview draws a solid-then-dotted trajectory to the picked sector; the launcher's flood fills with a tilted wall of what you type; the power menu turns a defrag ring that resolves into a solid donut when you arm an action; the lock draws a cable from the clock into its key ring; panels open with a one-frame pattern cut; a critical message that gets through runs as a breaking-news band (clicks pass through). Flashes, floods and the band are full intensity only.
- [x] Calendar events in the dashboard (opt-in, `calendar: true`): next four events and marked days, from GNOME Online Accounts (Google and others) through evolution-data-server
- [ ] Calendar tested with your Google account
- [ ] Keybinds tested on the real session
- [x] Layouts: every monitor picks a preset (frame, bar, dock, sidebar, vertical, none) and can change every edge (band, bar, floating, islands or nothing; size, margin, opacity, autohide) and the widgets in its start/center/end slots; optional sidebar, dock and desktop widgets; all timings and per-screen options; settings pages for all of it
- [x] Field kit: audio visualizer (cava: bars, ring around the album art, horizon seek line), orbit clock, telemetry fan and arcs, network harness, sector rules, word wall, target, lattice calendar, ticker; in the sidebar or on the desktop
- [ ] Layouts, dock and visualizer tested on the real session

**Lock safety.** The compositor keeps the session locked if the shell crashes (niri shows a red screen);
the restarted shell locks again with its normal password prompt. The lock refuses to start when
`/etc/pam.d/$MRTHN_PAM_SERVICE` (default `login`) is missing. If you are ever stuck, switch to a TTY
(Ctrl+Alt+F2), log in and either restart the shell (`systemctl --user restart mrthn-shl` with the
home-manager service), which brings the prompt back, or end the session with `pkill -x niri` (unsaved work is lost).

## Try it (development only)

```sh
nix run github:Evelynnsrepos/MRTHN-SHL            # starts the shell on every monitor
nix run github:Evelynnsrepos/MRTHN-SHL -- lab     # toggles the style lab (shell must be running)
nix run github:Evelynnsrepos/MRTHN-SHL -- perf-test
nix run github:Evelynnsrepos/MRTHN-SHL -- preview # whole shell in a window, safe next to your current shell
```

The shell registers itself as your polkit agent (the password prompt for `pkexec`, mounting disks and so on). If another agent is already running, the shell's registration fails and that agent keeps working; set `MRTHN_NO_POLKIT=1` to skip it. The preview always skips it.

If the launcher's desktop card crashes the shell on your compositor (needs linux-dmabuf v4), set `MRTHN_NO_SCREENCOPY=1`.

The preview runs its own niri and its own D-Bus session, so its notifications and tray never touch your real desktop.
Inside it (Mod is Alt, because niri runs as a window) the shell keys are the keybind editor's defaults (see Keybinds); the preview keeps its own binds and config files, so changes there never touch your real ones. Mod+F11 sends demo notifications, Mod+F12 opens the style lab, Mod+Shift+E quits. Power actions are only simulated in the preview.

Quit your current bar/notification shell first if they overlap. Stop it with `pkill -f mrthn-shl` or Ctrl+C.

From a checkout, with hot reload:

```sh
nix develop
scripts/dev.sh
```

## Keybinds

Shell keys live in niri, not in the shell. Open the editor with Mod+F2 (or `mrthn-shl ipc keybinds`): ↑↓ pick an
action, Enter and then the new keys rebind it, Del unbinds, R restores the default, Esc steps back. Keys niri
already uses never reach the editor, so the SUPER/CTRL/ALT/SHIFT chips can be toggled and combined with a plain key.

Every change is written at once to `~/.config/mrthn-shl/binds.json` (your choices) and `binds.kdl` (a niri
fragment). Add this line once at the end of your niri config; niri reloads the fragment live on every save:

```kdl
include optional=true "~/.config/mrthn-shl/binds.kdl"
```

Defaults: Mod+D launcher, Mod+A overview, Mod+S dashboard, Mod+N history, Mod+Shift+N do not disturb,
Mod+Ctrl+V clipboard, Mod+Ctrl+S screenshot, Mod+X power menu, Mod+Alt+L lock, Mod+F2 the editor, Mod+F3 settings,
Mod+Shift+M mute microphone; volume keys are left free (most configs already bind them).
Binds in the fragment override niri binds with the same keys. Two shell actions on the same keys are shown as
CONFLICT and nothing is saved until you fix it. Bare letters (or Shift plus a letter) are refused, since
they would swallow normal typing everywhere; F-keys, Print and media keys may go alone.

## Commands

`mrthn-shl ipc <function>`: `lab`, `launcher`, `overview`, `dashboard`, `screenshot`, `clipboard`, `keybinds`, `settings`, `power`, `lock`, `notifications toggle|open|close|clear|dnd`, `volume up|down|mute|mic`, `perf start|stop`, `perfReport`, `sidebar focused|all` (slide-mode sidebar), `desktop edit|done` (drag desktop widgets), `layout frame|bar|dock|sidebar|vertical|none`, `channel RED|LIME|UPLINK|SIGNAL|VOX|NEURO`, `colors channel|wallpaper`, `wallpaper <path>`, `intensity full|calm|off`, `status`.

There is intentionally no IPC function that runs arbitrary commands.

## Config

`~/.config/mrthn-shl/config.json` (or `programs.mrthn-shl.settings` in home-manager):

```json
{ "version": 1, "channel": "LIME", "intensity": "full", "clipboard": false, "terminal": "",
  "background": false, "appTheme": false, "calendar": false, "wallpaperDir": "~/Pictures/Wallpapers",
  "colors": { "source": "channel", "wallpaper": "", "bg": "", "main": "", "accent": "", "ink": "", "alarm": "" } }
```

Everything here can also be changed from the settings screen (Mod+F3 or `mrthn-shl ipc settings`), which writes
this same file. `wallpaperDir` (default `~/Pictures/Wallpapers`) is the folder its wallpaper picker shows, and
`background: true` makes the shell draw `colors.wallpaper` as the desktop background (leave it off if another
tool sets your wallpaper).

**Colors.** By default the colors come from the channel (RED, LIME, UPLINK, SIGNAL, VOX, NEURO). Set
`colors.source` to `"wallpaper"` and `colors.wallpaper` to an image path (`~/` works) to take them from your
wallpaper instead: the loudest color becomes the main color, a clearly different one the accent, and the
background a near-black tinted toward the main color. If the image has no usable color, the channel is used.
Any of `bg`, `main`, `accent`, `ink` and `alarm` can be pinned with `#RRGGBB` (or `#AARRGGBB`); a pinned color
wins over both the channel and the wallpaper. Changes apply live and fade over.
A wallpaper tool can switch it on the fly: `mrthn-shl ipc wallpaper /path/to/image` (and `mrthn-shl ipc colors channel` to go back).

**Other apps.** `appTheme: true` (settings screen: "Theme other apps") makes other apps follow the shell's
colors, live, every time they change. The shell writes its own theme files into `~/.config/mrthn-shl/theme/`
and hooks each app up once, with a line that points there:

| App | Hook-up |
| --- | --- |
| GTK 3/4 (Nautilus, libadwaita apps) | `@import url("file://…/theme/gtk4.css");` added to `~/.config/gtk-{3.0,4.0}/gtk.css`; light/dark sent with `gsettings` |
| KDE apps (Dolphin, Kate, ...) | `~/.local/share/color-schemes/MRTHN.colors`, its colors merged into `~/.config/kdeglobals`, running KDE apps told to reload |
| Qt apps via qt5ct/qt6ct | `color_scheme_path` and `custom_palette=true` set in `qt{5,6}ct.conf` (only if you use qt5ct/qt6ct) |
| Steam (Millennium, Material-Theme set to its Matugen colors) | writes `steamui/skins/Material-Theme/css/main/colors/matugen.css` (only if Material-Theme is installed) |
| foot, kitty, ghostty | an include line in `foot.ini`, `kitty.conf`, `config` (only if that file exists); kitty and ghostty reload live |
| Alacritty, btop | theme file in `theme/`; the line to add is listed under `appThemeByHand` (both apps rewrite or own their config, so the shell never edits it) |
| fuzzel | an include line in `fuzzel.ini` (only if that file exists) |
| Discord (Vencord or Vesktop) | writes `themes/mrthn.css` in its folder; turn it on once in its Themes settings. If that folder is a dotfiles link, the file is `theme/discord.css` and `appThemeByHand` gives the `ln -s` line. The theme builds on refact0r's Midnight, which Discord loads from that project's website |
| Spotify (Spicetify) | a Spicetify theme in `theme/spicetify/MRTHN/` (the Signal look: square, segmented, mono type, fonts embedded), colored through its `color.ini`. Once: link it into Spicetify's `Themes/` and pick it (`appThemeByHand` has the exact line). After that each color change runs `spicetify refresh`; Spotify shows it after Ctrl+Shift+R or a restart |
| Zen Browser and Firefox (native or Flatpak) | `chrome/mrthn-userChrome.css` and `mrthn-userContent.css` in every profile, an `@import` at the top of `userChrome.css`/`userContent.css`, and `user.js` turns on `toolkit.legacyUserProfileCustomizations.stylesheets`. Needs a restart; set Website appearance to Auto for sites to follow light/dark |
| Vivaldi | `theme/vivaldi/mrthn.css` overrides Vivaldi's theme colors. Once: allow CSS modifications in `vivaldi://experiments`, then pick that folder under Settings > Appearance > Custom UI Modifications and restart |
| Kate / KWrite | an editor color theme `MRTHN.theme` in `~/.local/share/org.kde.syntax-highlighting/themes/` (only if that folder exists), and `katerc` is set to use it. Reopen Kate to see it |
| Your Noctalia user templates (e.g. KMaterial's Kvantum, Kate and icon colors, mpv's uosc) | every `[theme.templates.user.*]` in `~/.config/noctalia/config.toml` is rendered with the shell's colors into its `output_path`, exactly where Noctalia writes it (even inside a dotfiles folder), and its `post_hook` runs when the file changed. So these apps follow whichever shell you logged into. If a Kate theme is among them, Kate is set to that theme instead of `MRTHN` |
| yazi | the `noctalia` flavor (`~/.config/yazi/flavors/noctalia.yazi/flavor.toml`, which Noctalia v5 no longer writes) is refilled with the shell's colors; the old file is kept once as `.mrthn-bak` |
| niri borders and focus ring | writes `~/.config/mrthn-shl/colors.kdl`; add `include optional=true "~/.config/mrthn-shl/colors.kdl"` to your niri config yourself |

Safety: the first time the shell edits one of your files it keeps a copy next to it as `<file>.mrthn-bak`; the
edits only add an import or include line or set those keys, and leave everything else as it was. A file that is
a symlink, or sits in a symlinked folder (home-manager, a dotfiles repo), or is read-only is never touched, so
the shell never writes into your dotfiles: `mrthn-shl ipc status` lists the line to add there yourself under
`appThemeByHand`. Terminal color numbers keep their meaning (red stays red) whatever the channel.
GTK and Qt apps pick the new colors up when reopened, Steam after a restart. Noctalia writes some of the same
apps' colors; while both run, whichever wrote last wins. Turning `appTheme` off stops the updates and leaves the
last colors in place; to undo the hook-ups, put the `.mrthn-bak` copies back.

**Calendar.** `calendar: true` (settings screen: "Calendar events") shows your next four events under the
dashboard's month, and marks the days that have events. The events come from evolution-data-server, which
syncs the calendars of the accounts you add in GNOME Online Accounts (Google, Nextcloud, Microsoft and others).
The shell only reads them: signing in and tokens stay with GNOME and its keyring. On NixOS, without GNOME:

```nix
services.gnome.evolution-data-server.enable = true;
services.gnome.gnome-online-accounts.enable = true;
environment.systemPackages = [ pkgs.gnome-online-accounts-gtk ];   # the app you sign in with
```

Then open "Online Accounts", add Google with Calendar switched on, and the events show up within ten minutes
(or the next time the dashboard opens). The list refreshes every ten minutes while the setting is on.

**Layout.** Each monitor's layout starts from a preset and changes only what you set:

```json
"layout": { "preset": "frame", "monitors": {
  "*":    { "sidebar": { "mode": "slide" } },
  "DP-3": { "preset": "vertical", "dock": { "mode": "autohide" } },
  "DP-2": { "edges": { "top": { "style": "floating", "margin": 8, "end": ["media", "visualizer", "volume", "clock"] } },
            "desktop": [ { "id": "orbitClock", "x": 0.05, "y": 0.08 }, { "id": "spectrum", "style": "ring", "x": 0.05, "y": 0.5 } ] } } }
```

- Presets: `frame` (the default: four bands, corner squares, no bar), `bar` (top bar + bottom taskbar), `dock` (floating islands + dock), `sidebar` (frame + pinned sidebar), `vertical` (one bar on the left), `none`.
- `monitors["*"]` applies to every monitor, a monitor's own entry after it. Settings P-2 edits the same entries.
- `edges.top|bottom|left|right`: `style` none | band | bar | floating | islands, `size`, `margin`, `opacity` (0–1), `autohide` off | hover, and `start` / `center` / `end` widget lists.
- Widgets (a name, or `{ "id": name, ...options }`): workspaces, workspaceName, windowTitle, taskbar (`scope` output|workspace, `icons`, `width`), launcher, media (any MPRIS player; click pause, wheel skip), visualizer, clock (`format`, `seconds`), date (`format`), tray, volume, mic (`always`), network, bluetooth, battery, keyboard, cpu, ram (`alarm`), telemetry, netRate, notifications, dnd, dashboard, settings, idleInhibit, clipboard, screenshot, power, codes, counts, label (`text`), marquee (`text`, `width`), rules, target (`source`), events, ticker, spacer (`size`), divider.
- `sidebar`: `mode` off | pinned | slide, `side` left | right, `width`, `widgets` (field kit below).
- `dock`: `mode` off | always | autohide, `edge`, `iconSize`, `pinned` (desktop-file ids like `firefox`), `running`, `launcher`.
- `desktop`: field-kit widgets on the wallpaper, under windows, each with `x`, `y` (share of the screen, 0–1), `size` (scale) and `width`. `mrthn-shl ipc desktop edit` lets you drag them; dropping saves.
- Field kit: `spectrum` (`style` bars | ring | horizon), `orbitClock`, `telemetryFan`, `telemetryArcs` (`show`: "cpu,ram,gpu,temp,disk"), `harness`, `sectorRules`, `wordWall` (`text`), `target` (`source` battery | cpu | ram | volume), `lattice`, `ticker` (`text`), `media`, `notifications` (`count`), `toggles`.

The visualizer reads PipeWire through cava (bundled), which runs only while a visualizer is on screen.

**Timings and screens.**

```json
"timings": { "speed": 1, "fast": 130, "base": 240, "slow": 380, "stagger": 55, "glitch": true, "boot": "once",
             "notification": 6000, "osd": 1500, "hud": 900, "breaking": 3200, "autohide": 600 },
"screens": { "notifications": { "corner": "topRight", "max": 5 }, "osd": { "position": "bottom" }, "hud": true, "breaking": true }
```

`speed` scales every animation (2 = twice as fast); fast/base/slow/stagger are the panel motion grammar in ms;
`boot` is always | once (per login) | never; the rest are how long each thing stays (ms). `osd.position` is top |
bottom | off. Settings P-5 and P-6 edit these.

`clipboard: true` turns on the clipboard history: text only, kept in memory (never on disk), 50 entries, and
entries a password manager marks as secret are skipped.

`terminal` is the program that runs terminal apps from the launcher (for example `"kitty"` or `"foot"`). Left empty, the first one found of kitty, foot, alacritty, ghostty, konsole and xterm is used.

Unknown or invalid values fall back to defaults with a warning; a broken file never crashes the shell.

## Boot theme (GRUB + Plymouth)

A NixOS module, separate from the shell because the bootloader is system config. It draws a GRUB theme (menu on the left, countdown ring on the right) and a Plymouth splash where scattered fragments assemble into a ring that defragments as the system boots. All of it is rendered by `boot/gen.py` in the channel's colors.

```nix
imports = [ inputs.mrthn-shl.nixosModules.boot ];
mrthn-shl.boot = {
  grub.enable = true;       # sets boot.loader.grub.theme only; os-prober, EFI etc. stay yours
  plymouth.enable = true;   # splash + quiet kernel console (Esc shows the log)
  channel = "LIME";         # LIME, RED, UPLINK, NEURO; or colors.main = "#hex" ...
};
```

Rebuild with `nixos-rebuild boot` first and reboot: an older generation is always one GRUB entry away. `nix build .#vmTests.x86_64-linux.boot` boots a UEFI VM through both and saves screenshots (slow).

## Development rules

- All text goes through `Components/MText.qml` (plain text only). `scripts/check-text.sh` fails the build otherwise.
- Pure logic lives in `shell/Services/*.js` and is unit-tested (`node tests/run.mjs`).
- `nix flake check` runs the build, tests and checks; CI runs it on every push.

## Credits

See [CREDITS.md](CREDITS.md). Licensed MIT.
