<p align="center">
  <img src="docs/media/banner.png" alt="MRTHN-SHL: a desktop shell for niri, built on Quickshell" width="100%">
</p>

<p align="center">
  <a href="https://github.com/niri-wm/niri"><img alt="niri" src="https://img.shields.io/badge/COMPOSITOR-NIRI-7FD400?style=flat-square&labelColor=050507"></a>
  <a href="https://quickshell.org"><img alt="Quickshell" src="https://img.shields.io/badge/TOOLKIT-QUICKSHELL%200.3-7FD400?style=flat-square&labelColor=050507"></a>
  <a href="#-nixos"><img alt="NixOS" src="https://img.shields.io/badge/NIXOS-FLAKE%20%2B%20HM-F2F2EE?style=flat-square&labelColor=050507"></a>
  <a href="#-arch-linux"><img alt="Arch" src="https://img.shields.io/badge/ARCH-PACMAN%20%2B%20AUR-F2F2EE?style=flat-square&labelColor=050507"></a>
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/LICENSE-MIT-F2F2EE?style=flat-square&labelColor=050507"></a>
  <img alt="status" src="https://img.shields.io/badge/STATUS-NOT%20INSTALL--READY-FF2A1F?style=flat-square&labelColor=050507">
</p>

> [!WARNING]
> **Not install-ready.** This shell is in early development and has only been run on one machine (NixOS, niri, three monitors). Large parts are tested in a headless preview, not yet on a real daily-driver session. Don't put it in your config expecting it to work. This notice goes away when the maintainer has run it on their own machine and says so.

**MRTHN-SHL** is a desktop shell for [niri](https://github.com/niri-wm/niri) (Hyprland later), built with [Quickshell](https://quickshell.org). Its look comes from the retro-futurist graphic design of Bungie's *Marathon*: flat high-contrast blocks, one loud color at a time, registration squares, orbit rings, leader lines, rule banks, pixel dissolves, glitch hits and type that slams in.

It is a fan-made, unofficial project. It contains no Bungie or Marathon logos, names, fonts or assets; every glyph and label is original.

<p align="center">
  <img src="docs/media/hero.gif" alt="Boot sequence, launcher color flood, overview radar, settings recoloring the shell live, and the lock shutter" width="100%">
</p>

<p align="center"><img src="docs/media/rule.png" width="100%" alt=""></p>

## `01` // FIELD REPORT

<table>
<tr>
<td width="50%" valign="top">

**▍LAYOUTS, YOUR WAY**<br>
Every monitor picks a preset (`instrument`, `frame`, `bar`, `dock`, `sidebar`, `vertical`, `none`) and can change each edge: band, bar, floating, islands or nothing, with its own widgets in start/center/end slots. Optional sidebar, dock and desktop widgets.

</td>
<td width="50%" valign="top">

**▍FIELD KIT**<br>
Desktop and sidebar widgets drawn in the same line language: audio visualizer (bars, a ring around the album art, horizon seek line), orbit clock, telemetry fan and arcs, network harness, sector rules, word wall, target, lattice calendar, ticker. Drag them into place with `mrthn-shl ipc desktop edit`.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**▍LOCK SCREEN**<br>
ext-session-lock + PAM. A black field with a giant clock, a 72-tick key ring that fills as you type (keys only ever show as blocks), leader lines to uptime and channel readouts, and a STAND BY plate on a wrong key. A word-wall shutter slams shut on lock and unlock. It re-locks if the shell crashes and stacks vertically on portrait screens.

</td>
<td width="50%"><img src="docs/media/lock.jpg" alt="Lock screen: clock, key ring, wrong-key plate and shutter"></td>
</tr>
<tr>
<td width="50%"><img src="docs/media/grub.jpg" alt="GRUB theme with countdown ring"></td>
<td width="50%" valign="top">

**▍BOOT THEME**<br>
A NixOS module for a GRUB theme (menu left, countdown ring right) and a Plymouth splash where scattered fragments assemble into a ring that defragments while the system boots. Rendered in your channel's colors.

<img src="docs/media/boot.gif" alt="Plymouth splash: fragments assemble and defragment" width="100%">

</td>
</tr>
<tr>
<td width="50%" valign="top">

**▍EVERYTHING FOLLOWS THE SHELL**<br>
Opt-in app theming that updates live whenever the shell's colors change: GTK 3/4, KDE and qt5ct/qt6ct apps, Steam (Millennium), foot, kitty, ghostty, Alacritty, btop, fuzzel, Discord, Spotify (Spicetify), Zen, Firefox, Vivaldi, Kate, yazi, Tympanicz, your Noctalia user templates and niri's own borders. Colors come from six channels, your wallpaper, or hex values you pin.

</td>
<td width="50%"><img src="docs/media/settings.jpg" alt="Settings screen"></td>
</tr>
<tr>
<td width="50%"><img src="docs/media/overview.jpg" alt="Overview as an orbit map with radar sweep"></td>
<td width="50%" valign="top">

**▍AND THE REST OF A SHELL**<br>
Launcher with a `=` calculator and `+` for a new to-do, overview as an orbit map with a radar sweep, notifications with history and do-not-disturb, volume/mic OSD, dashboard (calendar, media, audio outputs, Wi-Fi, Bluetooth, battery, live telemetry), screenshot picker, opt-in clipboard history, polkit prompt, power menu that asks `ASSERT: …?` before it does anything.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**▍KEYMAP + CONFIG ON SCREEN**<br>
A keybind editor (Mod+F2) that writes a niri fragment niri reloads live, and a settings screen (Mod+F3) for channel, motion, colors, wallpaper, layouts and timings. Every animation speed and stay time is a setting.

</td>
<td width="50%"><img src="docs/media/keymap.jpg" alt="Keybind editor"></td>
</tr>
<tr>
<td width="50%" valign="top">

**▍CONSOLES**<br>
Side consoles that wipe in from the edge. **MIX** (Mod+F4): every app's own volume, output and input routing. **LINKS** (Mod+F5): Bluetooth scan, pair, trust, forget, plus VPN/WireGuard tunnels. **OPTICS** (Mod+F6): monitor brightness over DDC/CI, night light, the idle chain and game mode. **ONI** (Mod+F1): the shell's assistant, on Ollama (local), Anthropic or any OpenAI-style endpoint.

</td>
<td width="50%" valign="top">

**▍DAILY DRIVER**<br>
No swayidle needed: lock, screens off and suspend after idle, paused by media and fullscreen apps, and the screen always locks before any sleep. Popups hold while a game is fullscreen. Screen recording and an instant replay buffer (gpu-screen-recorder), weather (open-meteo), emoji (`:`) and window (`>`) search in the launcher, history grouped by app. Every piece has its own settings page.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**▍READ ALOUD**<br>
With [Read4U](https://github.com/Evelynnsrepos/Reed4U) installed, the shell reads highlighted text, the clipboard, or whatever you point at, in a natural voice that runs on your own computer. The **READ** chip: click to read or stop, right click for the clipboard, scroll to switch voice. While it speaks, the chip shows the sentence. Keys can also read faster or slower, skip or repeat a sentence, line up the next text, and read a box you draw on the screen.

</td>
<td width="50%" valign="top">

**▍ITS OWN VOICE, OR YOURS**<br>
Settings › Read4U picks between your usual Read4U setup and one just for the shell, sets the voice for each language, how fast it reads, its quality, where it runs, the caption strip and a sleep timer, and opens Read4U's own window for cloning your voice.

</td>
</tr>
</table>

<details>
<summary><b>Motion sheet</b> (click)</summary>
<p align="center"><img src="docs/media/motion.jpg" alt="Overview, launcher flood, power ring, lock shutter, battery warning and boot wordmark" width="80%"></p>
</details>

<p align="center"><img src="docs/media/rule.png" width="100%" alt=""></p>

## `02` // DEPLOY

All three routes need **niri** and **Quickshell 0.3 or newer** (0.3 added the networking module the dashboard uses). The shell also talks to services most desktops already run: PipeWire, NetworkManager, BlueZ, UPower, polkit and PAM (`/etc/pam.d/login` by default; set `MRTHN_PAM_SERVICE` to use another file).

Before you put it in your session, try it in a window first: `mrthn-shl preview` runs the whole shell inside a nested niri, with its own D-Bus session, keybinds and config, and power actions only simulated. Inside it Mod is Alt.

### ◆ NixOS

The flake ships a package, a home-manager module, a NixOS boot-theme module and a dev shell.

**Try it without installing:**

```sh
nix run github:Evelynnsrepos/MRTHN-SHL -- preview   # whole shell in a window, safe next to your current shell
nix run github:Evelynnsrepos/MRTHN-SHL              # the real thing, on every monitor
```

**Install with home-manager.** Add the input, following your nixpkgs so Quickshell and Qt match the rest of your system:

```nix
# flake.nix
inputs.mrthn-shl.url = "github:Evelynnsrepos/MRTHN-SHL";
inputs.mrthn-shl.inputs.nixpkgs.follows = "nixpkgs";
```

```nix
# home-manager
imports = [ inputs.mrthn-shl.homeManagerModules.default ];

programs.mrthn-shl = {
  enable = true;
  systemd.enable = true;          # start with graphical-session.target, restart on crash
  settings = { channel = "LIME"; intensity = "full"; };   # written to ~/.config/mrthn-shl/config.json
};
```

Without home-manager, put `inputs.mrthn-shl.packages.${pkgs.stdenv.hostPlatform.system}.default` in `environment.systemPackages` and start `mrthn-shl` from niri (see [Hook it into niri](#-hook-it-into-niri)).

Leaving `settings` empty means the file is not managed by Nix, so the settings screen can write it. Once `settings` is set, the file is a read-only link into the Nix store and the settings screen can't save to it.

**Boot theme** (GRUB + Plymouth), system config:

```nix
imports = [ inputs.mrthn-shl.nixosModules.boot ];
mrthn-shl.boot = {
  grub.enable = true;       # sets boot.loader.grub.theme only; os-prober, EFI etc. stay yours
  plymouth.enable = true;   # splash + quiet kernel console (Esc shows the log)
  channel = "LIME";         # LIME, RED, UPLINK, NEURO; or colors.main = "#hex" ...
};
```

The splash needs your GPU driver in the initrd (early KMS), e.g. `boot.initrd.kernelModules = [ "amdgpu" ];` (or `i915`, `nvidia_drm`). Without it Plymouth waits up to 8 s for the GPU and you may never see the animation.

Rebuild with `nixos-rebuild boot` and reboot; an older generation is always one GRUB entry away. `nix build .#vmTests.x86_64-linux.boot` boots a UEFI VM through both and saves screenshots (slow).

**Calendar events** (optional) come from evolution-data-server and GNOME Online Accounts:

```nix
services.gnome.evolution-data-server.enable = true;
services.gnome.gnome-online-accounts.enable = true;
environment.systemPackages = [ pkgs.gnome-online-accounts-gtk ];   # the app you sign in with
```

**Reading aloud** (optional) needs [Read4U](https://github.com/Evelynnsrepos/Reed4U) 0.1.0 or newer, with `r4u` on PATH:

```nix
# flake.nix
inputs.read4u.url = "github:Evelynnsrepos/Reed4U/stable";
inputs.read4u.inputs.nixpkgs.follows = "nixpkgs";
```

```nix
environment.systemPackages = [ inputs.read4u.packages.${pkgs.stdenv.hostPlatform.system}.default ];
```

Run `r4u info` once in a terminal afterwards: the first run downloads several GB of Python packages, and the settings page waits for it. Other distros: see [Read4U's install guide](https://github.com/Evelynnsrepos/Reed4U#any-other-linux).

### ◆ Arch Linux

Everything is in the official repos.

```sh
sudo pacman -S --needed git niri quickshell qt6-shadertools \
  cava grim wl-clipboard libnotify glib2 dbus procps-ng gawk curl noto-fonts-cjk
# usually already there on a desktop: pipewire wireplumber networkmanager bluez upower polkit
```

Optional, for calendar events: `sudo pacman -S python-gobject evolution-data-server gnome-online-accounts`. Then build it from a checkout as in [Any other distro](#-any-other-distro); `qsb` lives at `/usr/lib/qt6/bin/qsb` on Arch.

### ◆ Any other distro

Install the same things with your package manager:

| Need | What for | Notes |
| --- | --- | --- |
| niri | the compositor | [niri's install page](https://github.com/niri-wm/niri/wiki/Getting-Started) lists distro packages |
| Quickshell ≥ 0.3 | runs the QML | see [Quickshell's install guide](https://quickshell.org/docs/v0.3.0/guide/install-setup). Fedora's own package is still a 0.2 snapshot, so use the `errornointernet/quickshell` COPR; Ubuntu has `ppa:avengemedia/danklinux`; Debian testing/unstable has `quickshell` |
| Qt 6 shader tools (`qsb`) | compiles the shaders once | `qt6-shadertools` on most distros |
| cava | the audio visualizer | only runs while a visualizer is on screen |
| grim, wl-clipboard | screenshots, clipboard | |
| libnotify, glib, dbus, procps, gawk, coreutils | `notify-send`, `gsettings`, preview's D-Bus, small helpers | |
| python3-gobject, evolution-data-server | calendar events | optional |
| Noto Sans CJK | the small twin labels in CJK | optional, falls back to any font |

**Build and run from a checkout:**

```sh
git clone https://github.com/Evelynnsrepos/MRTHN-SHL ~/.local/src/mrthn-shl
cd ~/.local/src/mrthn-shl

# 1. compile the shaders (use the full path if qsb is not on PATH, e.g. /usr/lib/qt6/bin/qsb)
for f in shell/shaders/*.frag; do qsb --qt6 -o "$f.qsb" "$f"; done

# 2. fetch the five bundled fonts (all SIL OFL) into shell/fonts/
mkdir -p shell/fonts && cd shell/fonts
gf=https://raw.githubusercontent.com/google/fonts/4662aa00aa3cbe69de11428b65ead922c2ab9683/ofl
curl -fLo Archivo.ttf             "$gf/archivo/Archivo%5Bwdth,wght%5D.ttf"
curl -fLo SpaceGrotesk.ttf        "$gf/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf"
curl -fLo BigShouldersDisplay.ttf "$gf/bigshouldersdisplay/BigShouldersDisplay%5Bwght%5D.ttf"
curl -fLo JetBrainsMono.ttf       "$gf/jetbrainsmono/JetBrainsMono%5Bwght%5D.ttf"
curl -fLo DepartureMono.otf       https://raw.githubusercontent.com/rektdeckard/departure-mono/main/public/assets/DepartureMono-Regular.otf
cd ../..

# 3. put a launcher on PATH (a wrapper, not a symlink: the script finds ./shell next to itself)
mkdir -p ~/.local/bin
printf '#!/bin/sh\nexec "%s/scripts/mrthn-shl" "$@"\n' "$PWD" > ~/.local/bin/mrthn-shl
chmod +x ~/.local/bin/mrthn-shl
ln -sf "$PWD/scripts/mrthn-calendar" ~/.local/bin/mrthn-calendar   # only for calendar events

# 4. try it in a window, then for real
mrthn-shl preview
mrthn-shl
```

Update later with `git pull` and the shader loop again. For hot reload while hacking, run `quickshell -p shell` from the checkout.

### ◆ Hook it into niri

Quit your current bar or notification shell first if they overlap. Then, in your niri config:

```kdl
// start the shell with the session (skip this if the home-manager systemd service starts it)
spawn-at-startup "mrthn-shl"

// at the END of the file: the shell's keybinds and border colors, reloaded live
include optional=true "~/.config/mrthn-shl/binds.kdl"
include optional=true "~/.config/mrthn-shl/colors.kdl"
```

If niri does not see `~/.local/bin` on its PATH, give the full path in `spawn-at-startup`.

### ◆ Pick it at the login screen

To keep your current shell and choose MRTHN-SHL per login, add a second session entry that sets a variable, and let niri start the shell only when it is set. Your display manager lists every file in `share/wayland-sessions`.

```ini
# /usr/share/wayland-sessions/niri-mrthn.desktop
[Desktop Entry]
Name=Niri + MRTHN
Comment=niri with MRTHN-SHL
Exec=sh -c "export MRTHN_LOGIN_SHELL=marathon; exec niri-session"
Type=Application
DesktopNames=niri
```

```kdl
// niri config: `niri-session` hands the variable to niri, so spawned commands see it.
// Unset it again so a later plain "Niri" login in the same user session gets your old shell.
spawn-at-startup "sh" "-c" "if [ \"$MRTHN_LOGIN_SHELL\" = marathon ]; then systemctl --user unset-environment MRTHN_LOGIN_SHELL; exec mrthn-shl; else exec your-usual-shell; fi"
```

On NixOS, make the same file with `pkgs.writeTextDir "share/wayland-sessions/niri-mrthn.desktop" ''…''` in `environment.systemPackages`; the greeter reads `/run/current-system/sw/share/wayland-sessions`.

<p align="center"><img src="docs/media/rule.png" width="100%" alt=""></p>

## `03` // OPERATE

**Lock safety.** The compositor keeps the session locked if the shell crashes (niri shows a red screen); the restarted shell locks again with its normal password prompt. The lock refuses to start when `/etc/pam.d/$MRTHN_PAM_SERVICE` (default `login`) is missing. If you are ever stuck, switch to a TTY (Ctrl+Alt+F2), log in and either restart the shell (`systemctl --user restart mrthn-shl` with the home-manager service), which brings the prompt back, or end the session with `pkill -x niri` (unsaved work is lost).

The shell registers itself as your polkit agent. If another agent already runs, registration fails and that agent keeps working; `MRTHN_NO_POLKIT=1` skips it. If the launcher's desktop card crashes the shell on your compositor (needs linux-dmabuf v4), set `MRTHN_NO_SCREENCOPY=1`.

### Keybinds

Shell keys live in niri, not in the shell. Open the editor with Mod+F2 (or `mrthn-shl ipc keybinds`): ↑↓ pick an action, Enter and then the new keys rebind it, Del unbinds, R restores the default, Esc steps back. Keys niri already uses never reach the editor, so the SUPER/CTRL/ALT/SHIFT chips can be toggled and combined with a plain key. Every change is written at once to `~/.config/mrthn-shl/binds.json` and `binds.kdl`, which niri picks up through the include above.

| Key | Action | Key | Action |
| --- | --- | --- | --- |
| Mod+D | launcher | Mod+X | power menu |
| Mod+A | overview | Mod+Alt+L | lock |
| Mod+S | dashboard | Mod+Ctrl+S | screenshot |
| Mod+N | notification history | Mod+Ctrl+V | clipboard |
| Mod+Shift+N | do not disturb | Mod+Shift+M | mute microphone |
| Mod+F2 | keybind editor | Mod+F3 | settings |
| Mod+F1 | ONI | Mod+F4 | audio mixer |
| Mod+F5 | Bluetooth + VPN | Mod+F6 | display + idle |
| Mod+Ctrl+R | record screen | Mod+Ctrl+Shift+R | save replay |
| Mod+H | hotkey hint (keymap; niri's focus-left stays on Mod+Left) | | |

Night light, keep awake, brightness up/down and reading aloud (selection, clipboard, hover to read, stop) have actions without default keys; bind them in the editor. Right click opens the matching console on the volume (MIX), Bluetooth (LINKS) and WAKE / NIGHT chips (OPTICS); right click on REC saves the replay.

Volume keys are left free (most configs already bind them). Binds in the fragment override niri binds on the same keys; two shell actions on the same keys show as CONFLICT and nothing is saved until you fix it. Bare letters (or Shift plus a letter) are refused, since they would swallow normal typing; F-keys, Print and media keys may go alone.

### Commands

`mrthn-shl [run | preview | lab | perf-test | ipc <function> [args]]`

`ipc` functions: `lab`, `launcher`, `overview`, `dashboard`, `screenshot`, `clipboard`, `keybinds`, `settings`, `power`, `lock`, `notifications toggle|open|close|clear|dnd`, `volume up|down|mute|mic`, `perf start|stop`, `perfReport`, `sidebar focused|all`, `desktop edit|done`, `layout instrument|frame|bar|dock|sidebar|vertical|none`, `channel RED|LIME|UPLINK|SIGNAL|VOX|NEURO`, `colors channel|wallpaper`, `wallpaper <path>`, `intensity full|calm|off`, `mixer`, `links`, `optics`, `oni`, `ask <question>`, `idle wake|screensoff|status`, `night off|on|schedule|toggle`, `brightness up|down <output|all|"">`, `record`, `replay`, `read4u <command>` (`sel`, `clip`, `look`, `box`, `stop`, `pause`, `resume`, `next`, `back`, `caption`, `"add sel"`, `"queue next"`, `"queue clear"`, `"speed +"`, `"speed 1.5"`, `"sleep 30"`), `status`.

There is intentionally no IPC function that runs arbitrary commands.

### Config

Everything lives in `~/.config/mrthn-shl/config.json` (or `programs.mrthn-shl.settings`), and nearly all of it can be changed from the settings screen, which writes the same file and applies live. Unknown or invalid values fall back to defaults with a warning; a broken file never crashes the shell.

```json
{ "version": 1, "channel": "LIME", "intensity": "full", "clipboard": false, "terminal": "",
  "background": false, "appTheme": false, "calendar": false, "wallpaperDir": "~/Pictures/Wallpapers",
  "colors": { "source": "channel", "wallpaper": "", "bg": "", "main": "", "accent": "", "ink": "", "alarm": "" } }
```

<details>
<summary><b>Colors and wallpaper</b></summary>

By default the colors come from the channel (RED, LIME, UPLINK, SIGNAL, VOX, NEURO). Set `colors.source` to `"wallpaper"` and `colors.wallpaper` to an image path (`~/` works) to take them from your wallpaper instead: the loudest color becomes the main color, a clearly different one the accent, and the background a near-black tinted toward the main color. If the image has no usable color, the channel is used. Any of `bg`, `main`, `accent`, `ink` and `alarm` can be pinned with `#RRGGBB` (or `#AARRGGBB`); a pinned color wins over both the channel and the wallpaper. Changes apply live and fade over. A wallpaper tool can switch it on the fly: `mrthn-shl ipc wallpaper /path/to/image` (and `mrthn-shl ipc colors channel` to go back).

`wallpaperDir` is the folder the settings screen's wallpaper picker shows, and `background: true` makes the shell draw `colors.wallpaper` as the desktop background, wiping new images in (leave it off if another tool sets your wallpaper).

`wallpaper` holds the edits to that background, all on the settings screen's Wallpaper page: `brightness`, `contrast`, `saturation` and `warmth` (-100 to 100), `hue` (-180 to 180), and `color` (`none`, `grey`, `sepia`, `shell`, `duo`, `negative`) with its `strength` (0 to 100). They apply live to whichever wallpaper is set; the image file is never changed.

</details>

<details>
<summary><b>Theming other apps</b> (<code>appTheme: true</code>)</summary>

The shell writes its own theme files into `~/.config/mrthn-shl/theme/` and hooks each app up once, with a line that points there:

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
| Spotify (Spicetify) | a Spicetify theme in `theme/spicetify/MRTHN/` (square, segmented, mono type, fonts embedded), colored through its `color.ini`. Once: link it into Spicetify's `Themes/` and pick it (`appThemeByHand` has the exact line). After that each color change runs `spicetify refresh`; Spotify shows it after Ctrl+Shift+R or a restart |
| Zen Browser and Firefox (native or Flatpak) | `chrome/mrthn-userChrome.css` and `mrthn-userContent.css` in every profile, an `@import` at the top of `userChrome.css`/`userContent.css`, and `user.js` turns on `toolkit.legacyUserProfileCustomizations.stylesheets`. Needs a restart; set Website appearance to Auto for sites to follow light/dark |
| Vivaldi | `theme/vivaldi/mrthn.css` overrides Vivaldi's theme colors. Once: allow CSS modifications in `vivaldi://experiments`, then pick that folder under Settings > Appearance > Custom UI Modifications and restart |
| Kate / KWrite | an editor color theme `MRTHN.theme` in `~/.local/share/org.kde.syntax-highlighting/themes/` (only if that folder exists), and `katerc` is set to use it. Reopen Kate to see it |
| Your Noctalia user templates (e.g. KMaterial's Kvantum, Kate and icon colors, mpv's uosc) | every `[theme.templates.user.*]` in `~/.config/noctalia/config.toml` is rendered with the shell's colors into its `output_path`, exactly where Noctalia writes it (even inside a dotfiles folder), and its `post_hook` runs when the file changed. So these apps follow whichever shell you logged into. If a Kate theme is among them, Kate is set to that theme instead of `MRTHN` |
| yazi | the `noctalia` flavor (`~/.config/yazi/flavors/noctalia.yazi/flavor.toml`, which Noctalia v5 no longer writes) is refilled with the shell's colors; the old file is kept once as `.mrthn-bak` |
| Tympanicz | `~/.config/tympanicz/colors.json` (only if that folder exists): its Signal theme in the shell's colors, instead of a Noctalia user template for the same file. Once: turn on Settings › Appearance › Follow my desktop shell's colors |
| niri borders and focus ring | writes `~/.config/mrthn-shl/colors.kdl`, picked up by the include in your niri config |

Safety: the first time the shell edits one of your files it keeps a copy next to it as `<file>.mrthn-bak`; the edits only add an import or include line or set those keys, and leave everything else as it was. A file that is a symlink, or sits in a symlinked folder (home-manager, a dotfiles repo), or is read-only is never touched: `mrthn-shl ipc status` lists the line to add there yourself under `appThemeByHand`. Terminal color numbers keep their meaning (red stays red) whatever the channel. GTK and Qt apps pick the new colors up when reopened, Steam after a restart. Other shells that theme the same apps (Noctalia, for example) and this one overwrite each other; whichever wrote last wins. Turning `appTheme` off stops the updates and leaves the last colors in place; to undo the hook-ups, put the `.mrthn-bak` copies back.

</details>

<details>
<summary><b>Layouts and widgets</b></summary>

Each monitor's layout starts from a preset and changes only what you set:

```json
"layout": { "preset": "instrument", "monitors": {
  "*":    { "sidebar": { "mode": "slide" } },
  "DP-3": { "preset": "vertical", "dock": { "mode": "autohide" } },
  "DP-2": { "edges": { "top": { "style": "floating", "margin": 8, "end": ["media", "visualizer", "volume", "clock"] } },
            "desktop": [ { "id": "orbitClock", "x": 0.05, "y": 0.08 }, { "id": "spectrum", "style": "ring", "x": 0.05, "y": 0.5 } ] } } }
```

- Presets: `instrument` (the default: a live map of niri's strip on top, a 22 px line of readings at the bottom, brackets on the focused window, halftone on the others, the full telemetry rail only in the overview), `frame` (four bands, corner squares, no bar), `bar` (top bar + bottom taskbar), `dock` (floating islands + dock), `sidebar` (frame + pinned sidebar), `vertical` (one bar on the left), `none`.
- On-window marks (`screens.targets`, `screens.veil`) need niri to say where each window is. niri 26.04 does that for floating windows only; niri main (the next release) does it for tiled windows too. Until then the brackets frame the working area while a tiled window has focus (narrowed to its row when the column holds several windows), and the halftone stays off. The name plate on the brackets stays up; fullscreen windows cover it.
- A horizontal edge too narrow for its widgets (a portrait monitor) tucks the ones that don't fit behind a ⋯ chip that opens them in a menu; the strip map never takes more than 45% of its edge.
- `monitors["*"]` applies to every monitor, a monitor's own entry after it.
- `edges.top|bottom|left|right`: `style` none | band | bar | floating | islands, `size`, `margin`, `opacity` (0–1), `autohide` off | hover, and `start` / `center` / `end` widget lists.
- Widgets (a name, or `{ "id": name, ...options }`): workspaces, workspaceName, windowTitle, taskbar (`scope` output|workspace, `icons`, `width`), launcher, media (any MPRIS player; click pause, wheel skip), visualizer, clock (`format`, `seconds`), date (`format`), tray, volume, mic (`always`), network, bluetooth, battery, keyboard, cpu, ram (`alarm`), telemetry, netRate, notifications, dnd, dashboard, settings, idleInhibit, clipboard, screenshot, power, codes, counts, label (`text`), marquee (`text`, `width`), rules, target (`source`), events, ticker, read4u (the READ chip), strip (niri strip map, `width`), readout (`items`: cpu,gpu,mem,net,vol,mic), spacer (`size`), divider.
- `sidebar`: `mode` off | pinned | slide, `side` left | right, `width`, `widgets` (field kit below), `look` plain | plate | wire | ruler | console, `card` box | ticks | plate | bare.
- `dock`: `mode` off | always | autohide, `edge`, `iconSize`, `pinned` (desktop-file ids like `firefox`), `running`, `launcher`. Its looks mix and match like the bars: `look` (the bar looks plain | plate | wire | slant | ruler | console), `cell` box | ticks | plate | ring | bare, `marker` bar | dot | tick | count, `align` start | center | end, `hover` none | grow | lift, and bar widgets in `start` / `end` slots around the icons.
- `desktop`: field-kit widgets on the wallpaper, under windows, each with `x`, `y` (share of the screen, 0–1), `size` (scale) and `width`. `mrthn-shl ipc desktop edit` lets you drag them; dropping saves.
- Field kit: `spectrum` (`style` bars | ring | horizon), `orbitClock`, `telemetryFan`, `telemetryArcs` (`show`: "cpu,ram,gpu,temp,disk"), `harness`, `sectorRules`, `wordWall` (`text`), `target` (`source` battery | cpu | ram | volume), `lattice`, `ticker` (`text`), `media`, `notifications` (`count`), `toggles`, `weather`, `agenda` (`count`), `graph` (`style` cpu | ram | gpu | net). In desktop edit mode, drag a widget to move it and its corner square to resize it.

</details>

<details>
<summary><b>Timings, screens, clipboard, terminal, calendar</b></summary>

```json
"timings": { "speed": 1, "fast": 130, "base": 240, "slow": 380, "stagger": 55, "glitch": true, "boot": "once",
             "notification": 6000, "osd": 1500, "hud": 900, "breaking": 3200, "autohide": 600 },
"screens": { "notifications": { "corner": "topRight", "max": 5 }, "osd": { "position": "bottom" }, "hud": true, "breaking": true,
             "targets": true, "veil": true, "rail": true, "wsLabels": "name", "frame": "none" }
```

`wsLabels` is how workspaces are named everywhere: name (`WORK // 03`), number (`03`), chinese (`三号区`), japanese (`第三区画`) or marathon (`WORK // 三区`); the workspace squares then carry the number too. `frame` marks the working area of every monitor, in the gap around your windows: none, corners, ticks (a ruler), outline, crosshair or letterbox (rules with the monitor's name and size).

`speed` scales every animation (2 = twice as fast); fast/base/slow/stagger are the panel motion grammar in ms; `boot` is always | once (per login) | never; the rest are how long each thing stays (ms). `osd.position` is top | bottom | off. `intensity`: `full` is the default; `calm` shortens motion and never flashes or glitches; `off` is reduced motion, where everything snaps to its end state, nothing loops and the boot sequence is skipped.

`clipboard: true` turns on clipboard history: text only, kept in memory (never on disk), 50 entries, and entries a password manager marks as secret are skipped.

`terminal` runs terminal apps from the launcher (for example `"kitty"` or `"foot"`). Left empty, the first one found of kitty, foot, alacritty, ghostty, konsole and xterm is used.

System features each have a section (`idle`, `nightLight`, `brightness`, `gameMode`, `audio`, `media`, `bluetooth`, `record`, `weather`, `oni`, `launcher`, `read4u`, `notifs`), all editable on the settings screen. On NixOS, recording needs `programs.gpu-screen-recorder.enable = true;` and DDC brightness needs `hardware.i2c.enable = true;` with your user in the `i2c` group. Weather is opt-in because it sends the place name to open-meteo.com. ONI's API key goes in its own file (default `~/.config/mrthn-shl/oni.key`, one line, `chmod 600`); it is passed to curl on stdin, never on the command line or in config.json. Ollama needs no key.

Rest the pointer on a visualizer (bar, dock, sidebar or desktop) and it opens into the media card: the 3D ridge, the song, its controls, and one row per source, so Spotify and Netflix in a browser each have their own. A browser counts as one source, whatever its tabs. `media.oneAtATime` (on by default) pauses the other sources when one starts.

Players don't share what is up next, so `media.spotifyQueue` (off by default) gets it from a small [Spicetify](https://spicetify.app) extension over a connection that stays on this computer (127.0.0.1:8975, Spotify's page only). Copy `spotify/mrthn-queue.js` from the shell's folder into Spicetify's `Extensions` folder, then `spicetify config extensions mrthn-queue.js && spicetify apply`.

`read4u.mode` picks the setup [Read4U](https://github.com/Evelynnsrepos/Reed4U) reads with when the shell runs it: `shared` (your usual one) or `own` (voices, settings and a daemon just for the shell, in `~/.config/read4u/apps/mrthn-shl/`). Everything else on the Read4U settings page is kept by Read4U itself. It needs `r4u` on PATH, from a version that has `r4u info`; an older one simply shows fewer settings. `media.oneAtATime` leaves reading aloud out: it doesn't pause your music.

`launcher.style` picks the launcher's look: palette (a box in the upper middle, the default), drop (a sheet under the top bar with results as tiles), column (down the left side) or flood (the original full-screen takeover).

`calendar: true` shows a countdown to your next event under the dashboard's clock (the bar under it fills over the last hour), your next four events under the month and marks days with events. They come from evolution-data-server, which syncs the accounts you add in GNOME Online Accounts (Google, Nextcloud, Microsoft and others); sign-in and tokens stay with GNOME and its keyring. Open "Online Accounts", add an account with Calendar switched on, and events show up within ten minutes.

</details>

<p align="center"><img src="docs/media/rule.png" width="100%" alt=""></p>

## `04` // STATUS

| Part | State |
| --- | --- |
| Foundation: flake, niri backend, theme channels, shader effects, perf gate | ✅ perf gate passed on real hardware: 3 monitors, ~210 MB RSS, 0 dropped frames of 36k, worst frame 6.3 ms |
| Frame, OSD, notifications, launcher, power menu, lock, overview, dashboard, motion pass | ✅ built, tested in the preview |
| Keybind editor, settings, wallpaper, colors, app theming, calendar | ✅ built, tested in the preview |
| Layouts, field kit, dock, visualizer | ✅ built, tested in the preview |
| Boot theme | ✅ built, tested in a VM |
| Idle chain, consoles (MIX, LINKS, OPTICS, ONI), recording, weather, emoji/window search | ✅ built, tested in the preview (audio, Bluetooth, DDC and recording need real hardware) |
| Read4U: READ chip, settings page, hover to read | ✅ built, tested in the preview with a silent stand-in voice |
| Lock with a real password, keybinds, app theming, layouts on a real session | ⬜ not yet |
| Hyprland backend | ⬜ basic only |

The full plan is in [docs/PLAN.md](docs/PLAN.md).

## `05` // BUILD FROM SOURCE

```sh
nix develop
scripts/dev.sh            # compiles shaders, links fonts, runs ./shell with hot reload
node tests/run.mjs        # unit tests for the pure logic in shell/Services/*.js
nix flake check           # build, tests, text check, preview config validation (CI runs this)
```

- All text goes through `Components/MText.qml` (plain text only). `scripts/check-text.sh` fails the build otherwise.
- Pure logic lives in `shell/Services/*.js` and is unit-tested.

## Credits

Built on [Quickshell](https://quickshell.org), with pieces adapted from Noctalia v4 and x-shell; full list in [CREDITS.md](CREDITS.md). Licensed MIT.

<sub>Visual inspiration: Bungie's *Marathon*. Unofficial fan project, not affiliated with or endorsed by Bungie.</sub>
