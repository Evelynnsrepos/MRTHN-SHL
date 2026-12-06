# MRTHN SHL — plan (draft for review)

A desktop shell for Hyprland and niri, in the spirit of Noctalia / Caelestia / x-shell, that looks and moves like the Marathon intro cinematic. Status: approved 2026-12-06, phase 0 in progress.

Repo: `github.com/Evelynnsrepos/MRTHN-SHL` (currently empty). Reference frames from the video: `~/Claude/mrthn-shell/ref/` (contact sheets `sheet_01..05.jpg`, one frame every 2.5 s, plus a few full-size frames in `hi/`).

---

## 1. Design language (taken from the video)

### What makes it look like Marathon
- **Flat, opaque, high-contrast blocks.** No glass, no soft shadows, no rounded corners. Panels are hard rectangles on near-black, or a full-bleed color flood (lime, yellow, pink, blue) with a black panel cut into it ("INCOMING MESSAGE / SECURE LINE" frame).
- **One dominant color per scene.** Each shot is basically duotone: red-on-black, lime-on-black, yellow-on-red, blue-with-green, pink-with-yellow. The shell should do the same: one "channel" color at a time, plus black, plus white for text.
- **Data as decoration.** Tiny serial codes (made-up ones such as `117 404 908`, never the video's own), year counters (`YR 2026`), registration squares in corners, crosshair `+` marks, hairline orbit rings, dot grids, barcode/QR-like pixel clusters, hazard stripes, checkerboards.
- **Pixel mosaics and dithering.** Images break into chunky pixel blocks, dot halftones and scanline stripes. Transitions dissolve through blocks instead of fading.
- **Rings and orbits.** Concentric circles, progress arcs ("BUFFER 26%", the red "ASSERT" ring, the lime defrag donut), radial wedge meters.
- **Bilingual labels.** English all-caps headline with a small CJK sub-label (`INCOMING MESSAGE / 收到`, `SECURE LINE / 加密线路`).
- **Subtitles.** Small monospace sentence-case text, centered, starting with an em-dash ("—Everyone is watching.").

### Palette (sampled from the frames, to be tuned in phase 0)
| Token | Hex (approx.) | Seen in |
|---|---|---|
| void | `#050507` | every background |
| signal red | `#FF2A1F` | opening map, ASSERT ring, BUFFER ring |
| acid lime | `#7FD400` | INCOMING MESSAGE flood, defrag |
| terminal green | `#3CF05A` | headlines, "SOMEWHERE IN THE HEAVENS" |
| volt yellow | `#F2EA10` | YEAR 2773, contact lost |
| hot pink | `#FF2E9A` | VOX archive, "infinite possibility" |
| electric blue | `#1428FF` | Tau Ceti globe, STAND BY |
| ice cyan | `#36E6D4` | passphrase face, body scans |
| ultraviolet | `#7A2BFF` | moth / face scenes, PASS type |
| paper | `#F2F2EE` | white text, checker squares |

**Channels** (theme presets, each = background + dominant + accent): `RED` (void / red / yellow), `LIME` (void / lime / white), `UPLINK` (blue / green / white), `SIGNAL` (yellow / red / black), `VOX` (pink / yellow / black), `NEURO` (void / ultraviolet / cyan). Urgent states (critical notification, low battery, lock failure) always switch to red regardless of channel, like the video's alarm shots.

### Typography (candidates, all free/OFL so the package can ship them)
- **Headline:** heavy, wide grotesk, all caps, tight tracking (like `INCOMING MESSAGE`, `TAU_CETI (4)`). Candidates: Archivo (Expanded Black), Space Grotesk Bold, Big Shoulders.
- **Data / subtitles:** monospace. JetBrains Mono (already installed) or IBM Plex Mono / Departure Mono.
- **Micro labels:** a pixel font for 6–9 px codes and tags (Departure Mono or Monocraft-like).
- **CJK:** Noto Sans CJK (already installed).

Readability rule: Marathon's in-game UI was widely criticised as hard to read ("fontslop"), so anything you actually need to read (time, notification text, launcher results) stays clean and large; the noise lives around it, never on top of it.

### Motion language
- **Hard and fast.** 80–250 ms, mostly linear or stepped easing. Things snap in; they don't float.
- **Scan reveal:** panels draw in as a line that sweeps open, or row by row.
- **Pixel dissolve:** opening/closing through a block mosaic (shader).
- **Typewriter + scramble:** text types in, with characters cycling through random glyphs before settling (`SOMEWHERE·HERE·RE`).
- **Counters:** numbers roll to their value (clock, percentages, "YR 2026").
- **Ring sweeps:** meters fill as arcs.
- **Glitch hits:** a 1–3 frame horizontal slice offset / chromatic split on important events (notification arrives, lock, workspace jump). Rare on purpose.
- **Color flood:** a single full-panel invert/flash for alerts.
- **Idle = still.** No looping animation when nothing changes (GPU cost on your 3 monitors, and it gets tiring).
- A global **intensity** setting: `full` / `calm` (no glitch, no flood, shorter motion) / `off` (reduced motion).

---

## 2. Tech stack

**Quickshell (QML / Qt 6).** It is what x-shell, Caelestia, DankMaterialShell and Noctalia v4 use (Noctalia v5 moved to C++). It gives layer-shell windows, a notification server, PipeWire, MPRIS, system tray, UPower, Bluetooth, NetworkManager-ish services, session lock (`ext-session-lock`) and IPC (`qs ipc call`) out of the box, and hot-reloads while editing.

- **Effects:** Qt 6 `ShaderEffect` with GLSL compiled to `.qsb` by `qsb` (qtshadertools) at Nix build time: scanlines, pixel-mosaic dissolve, ordered dither, chromatic slice glitch, ring/arc meters.
- **C++ modules where needed (decided).** QML for the UI; anything heavy (shader pipeline, stats polling, big lists) can become a small C++ QML module in the same repo, without touching the UI around it.
- **Helpers:** small shell scripts only where Quickshell has no service (e.g. brightness via `brightnessctl`, screenshots via `grim`/`slurp`). No Python/Node runtime.
- **Not** AGS/Astal or EWW: fewer built-in services, and no ecosystem match with what you already run.

**Reusing other projects (you asked to reuse as much as possible).** Your current shell, Noctalia v5, is a ground-up C++ rewrite on Wayland + OpenGL ES (no Qt, MIT). Its plugin system is new and isn't documented for custom rendering, so making Marathon visuals inside it would mean forking and maintaining its C++ renderer. Noctalia v4 is the older Qt/Quickshell version, MIT, and now frozen in maintenance mode. It's a mature QML codebase that already supports niri. The plan is to **start from Noctalia v4's service layer** (niri/Hyprland backends, notifications, audio, network, Bluetooth, MPRIS, launcher search, lock logic) and write all the visuals new. Its MIT license allows this; we keep its copyright notice and credit it in the README. Smaller pieces can come from other MIT Quickshell shells (e.g. x-shell's deck/launcher ideas) after a license check per file. Caelestia's code is only borrowed if its license allows it. *Decided: QML + C++ modules, gated by a phase-0 performance test (section 6).*

x-shell for reference: Quickshell, MIT, Hyprland-only (needs Hyprland 0.57+ with the new Lua config), layout `components/ modules/ services/ ui/ config/ bin/ systemd/`, JSON config, manual install (no Nix). We take the structure idea, not the code.

---

## 3. Components

Ordered by phase. Each gets the Marathon treatment noted.

| Component | Marathon treatment |
|---|---|
| **Bar** (per monitor) | Thin black strip of hard segments. Workspaces as pixel squares (filled = occupied, outlined = empty, channel-colored = focused). Clock as `YR 2026`-style big numerals + serial-code date. Tray/status as tiny labelled blocks. Vertical-monitor variant. |
| **OSD** (volume, brightness, mic, layout) | Ring meter like "BUFFER 26%", number rolls, closes with a scan wipe. |
| **Notifications** | "INCOMING MESSAGE / SECURE LINE" card: app name as headline, CJK-style sub-label slot, body in mono. Slides/scans in, glitch hit on arrival, critical = red flood. History panel. |
| **Launcher** | Full-width panel with search line typed like a terminal prompt, results as a list with code-like ids. Calculator `=`, later clipboard. Pixel-dissolve open. |
| **Power/session menu** | "ASSERT:" confirm prompts (`ASSERT: SHUTDOWN?`), red ring. |
| **Lock screen** | "Establishing passphrase…" subtitle, ring + clock, `STAND BY` checker frame on wrong password. Uses session-lock protocol. |
| **Dashboard / control center** | Media (MPRIS) with album art pixelated, audio devices, network, Bluetooth, CPU/GPU/RAM as bar histograms, calendar as a grid. |
| **Workspace overview** | Orbit diagram ("TAU_CETI (4)"): workspaces on rings, windows as labelled blocks. Different layout for niri's scrolling columns. |
| **Wallpaper + theming** | Wallpaper picker, optional pixel/dither filter; export the channel palette to GTK, Qt, foot, rofi. |
| **Extras (later)** | Clipboard history, screenshot tool, boot/login intro animation, settings UI. |

---

## 4. Hyprland + niri

One QML interface, two backends:

```
services/Compositor.qml   // workspaces, focusedWindow, monitors, dispatch()
  backends/Hyprland.qml   // Quickshell.Hyprland (built in)
  backends/Niri.qml       // niri's JSON event stream over $NIRI_SOCKET, data model following Noctalia v4's niri service
```
Picked at startup from `$NIRI_SOCKET` / `$HYPRLAND_INSTANCE_SIGNATURE`. Every UI component talks only to `Compositor`, never to a backend.

**Decided: niri first.** niri is the primary target and the daily-driver test bed (you already run it); the Hyprland backend comes after and must reach parity by phase 5.

Differences the design has to respect:
- niri workspaces are dynamic and per-monitor, and windows live in scrolling columns. Hyprland has fixed numbered workspaces and special workspaces. The bar shows "occupied + 1 empty" so both look the same.
- Blur and layer rules differ; the Marathon look is opaque anyway, so we don't depend on blur at all.
- Keybinds: the shell exposes `qs ipc call mrthn <action>` commands; your compositor config binds keys to those. We don't ship or depend on Hyprland's new Lua config.
- Upstream Quickshell (0.3.x) has no niri module. Noctalia v4 got one from its own Quickshell fork (`noctalia-qs`, LGPL, last updated July 2026). We stay on upstream Quickshell from nixpkgs and talk to niri's documented socket directly (~200 lines of QML/JS, unit-tested), keeping v4's data model so its other services stay easy to port.

Development happens in **nested sessions** (Hyprland or niri as a window), so a broken build never takes down your real desktop.

---

## 5. Packaging and config (NixOS)

Your live config (`~/.nixsysconf`) is a flake-parts + import-tree flake: one file per feature in `modules/features/`, niri wrapped with nix-wrapper-modules (`myNiri`), Noctalia v5 started from niri's `spawn-at-startup`, Noctalia Greeter as login screen, 3 monitors (middle one `DP-2` holds the named workspaces; one is vertical). The shell fits the same shape:

- `flake.nix` in the repo with:
  - `packages.default`: Quickshell (pinned) wrapped with the shell's QML, pre-compiled shaders, fonts and runtime tools on `PATH`.
  - `homeManagerModules.default`: `programs.mrthn-shell = { enable; settings = { ... }; systemd.enable; }`, writing `config.json` and a user service bound to `graphical-session.target` (works with UWSM and niri).
  - `devShells.default`: quickshell, qsb, nested-compositor helpers.
- Add to your flake as `inputs.mrthn-shell` plus one new `modules/features/mrthn.nix` (`packages.myMrthn`), and swap `myNoctalia` for `myMrthn` in niri's `spawn-at-startup` only when you decide to switch. Keybinds go in your niri settings as `spawn-sh "mrthn ipc ..."`, like your current `Mod+D` Noctalia binding. Noctalia Greeter can stay as the login screen.
- Config: one versioned `config.json` (channel, intensity, bar modules, monitor overrides). Unknown keys ignored, old versions migrated, so updates don't break your file.

---

## 6. Milestones

| Phase | Delivers | Done when |
|---|---|---|
| **0. Foundation** | Repo (README marked *not install-ready*), flake, dev shell, Noctalia v4 service layer imported with credit, theme tokens (`Theme.qml`), font shortlist, shader pipeline, `Compositor` service with both backends, a "style lab" window showing type, palette, rings, dissolve, glitch. | Style lab runs on niri (nested and real session); you pick fonts and tune colors from it. **Performance gate:** one animated test panel (bar + dissolve + glitch + ring meter) on all 3 monitors stays within budget (proposed: under 400 MB RAM total, ~0% GPU when idle, no dropped frames at 180 Hz during transitions). If it fails and C++ modules can't fix it, we switch to a C++ base here, before more is built. |
| **1. Daily driver core** | Bar, OSDs, notifications + history. Home-manager module. | You can stop Noctalia and live on it for a week. |
| **2. Input & security** | Launcher, power menu, lock screen (with fallback). | Lock survives a shell crash test; launcher replaces rofi. |
| **3. Control** | Dashboard/control center, workspace overview. | Audio/network/Bluetooth/media all usable from the shell. |
| **4. Polish** | Wallpaper + app theming export, intensity modes tuned, intro animation, clipboard, screenshot, settings UI. | Noctalia removed from niri's autostart. |
| **5. Release** | Hyprland parity pass, README with screenshots, tagged release, *not install-ready* label removed. | You've tested it on your machine and say so. |

Each phase ends with you trying it on your real setup before the next starts.

**Testing in a window (from phase 1).** `mrthn-shl preview` opens a nested niri as a normal window on your desktop, with the shell running inside it, so you can try each phase without touching Noctalia or your real session.

**Permanent install (phase 4–5).** Add `inputs.mrthn-shell` + a `modules/features/mrthn.nix` to `~/.nixsysconf`, swap Noctalia for `mrthn-shl` in niri's `spawn-at-startup` (or enable the home-manager user service), and keep Noctalia installed for one more generation so switching back is one line + `nixos-rebuild switch`. Prepared as a ready-to-apply change you review first; the README's *not install-ready* notice goes only after you've run it.

---

## 7. Security

The shell shows text from every app, unlocks your session and launches programs, so these are rules from day one, not polish.

**Lock screen (highest stakes)**
- Uses the standard `ext-session-lock` protocol and PAM through its own PAM service (`security.pam.services.mrthn-lock`), the same way swaylock/hyprlock do. We never handle or compare passwords ourselves.
- The password is never logged, stored or shown; the field is cleared after every attempt, with a growing delay after failures.
- Covers every monitor, including ones plugged in while locked. Notification contents are hidden while locked (count only).
- If the shell crashes while locked, the session must stay locked, never unlocked. Phase 2 tests this on purpose: kill the shell while locked, check it stays locked, check that a fallback (swaylock bound with niri's `allow-when-locked`, or a TTY) can take over.
- Lesson from Noctalia v5, which needed lockscreen security fixes days after a release: the lock gets its own tests and a review before every release.

**Text from other programs is untrusted**
- Notifications, window titles, song metadata, Wi-Fi names and clipboard entries are shown as plain text only. QML's rich text can load images and links, so it's off for anything we didn't write. Lengths are capped.
- No remote images are fetched; only local icon/image paths that apps hand over through the notification spec.

**Running programs**
- Commands are always started with an argument list, never by gluing strings into a shell command, so a crafted window title or file name can't run anything.
- The launcher starts apps from their `.desktop` entries through a proper launcher (e.g. `app2unit`/`gtk-launch`), not by evaluating `Exec` lines ourselves.
- The IPC interface only exposes fixed actions (toggle launcher, lock, volume...). There is no "run this command" IPC.

**Data and privacy**
- Clipboard history (phase 4) is opt-in, kept in memory, size-capped, skips entries marked as passwords by password managers, and has a "clear" button.
- No telemetry and no network calls by default; anything online (weather etc.) is opt-in.
- Config is data only: JSON is validated, and nothing in it is ever evaluated as code. A broken config falls back to defaults with a warning on screen, never a crash.

**Supply chain (public repo)**
- Dependencies pinned in `flake.lock`; updates are deliberate commits.
- Borrowed code is reviewed before it's copied and kept in clearly marked folders with license headers.
- No secrets in the repo; the shell runs as your user, never as root.

## 8. What can go wrong, and the plan for each

| Problem | Prevention / recovery |
|---|---|
| Shell crashes or freezes | Runs as a systemd user service with automatic restart; niri and your apps keep running. A niri keybind restarts it. |
| An update breaks your desktop | NixOS generations roll back. Noctalia stays installed until phase 4, so switching back is one line in `niri.nix`. |
| Shell and Noctalia both running | Only one owns notifications/tray; dev runs use a separate config and you quit Noctalia when testing those. |
| niri or Quickshell update changes behaviour | Both pinned; the niri backend ignores unknown events and warns on version mismatch instead of breaking. |
| Suspend/resume blanks the shaders (GPU context loss) | Tested every phase; effects rebuild themselves after resume. |
| Monitor unplugged/replugged, vertical screen | Per-monitor windows are created and destroyed on hotplug; portrait layout from phase 1. |
| Slow memory leak over days | 24-hour soak test at the end of every phase, memory measured before/after. |
| Notification flood (e.g. a chat app spamming) | Rate limit and stacking; old popups collapse into history. |
| Too heavy (RAM/GPU) | Phase-0 performance gate; C++ modules for hot spots; effects only during transitions. |
| Hard to read | Readability check per panel; noise stays decorative ("fontslop" criticism). |
| IP trouble in a public repo | No Bungie/Marathon/UESC logos, names, fonts or ripped assets; original glyphs only. |
| Borrowed code rots (Noctalia v4 is frozen) | We own what we take; it's covered by our tests. |
| Scope creep | Phases have "done when" gates; extras wait for phase 4. |

**Testing, so it keeps working**
- Automated, on every push (GitHub Actions + `nix flake check`): `qmllint`, the Nix build, and unit tests for the risky logic (config parsing, niri event parsing, notification text sanitizing, lock state machine).
- Manual checklist at the end of every phase on your machine: lock + crash test, suspend/resume, monitor hotplug, notification flood, 24-hour soak, memory reading. A phase isn't done until it passes.

## 9. Decisions for you

1. **Compositor:** niri first, Hyprland after. *Decided.*
2. **Reuse / language:** QML + C++ modules, Noctalia v4 services as the base, phase-0 performance gate. *Decided.*
3. **Intensity:** `full` by default, `calm` as a toggle. *Decided.*
4. **Fonts and exact colors:** picked by you from the phase-0 style lab. *Decided.*
5. **Repo:** `MRTHN-SHL`, public, README says *not install-ready* until you've tested it on your machine. *Decided.*
6. **NixOS config:** `~/.nixsysconf` is the live one; integration targets it. *Decided.*
