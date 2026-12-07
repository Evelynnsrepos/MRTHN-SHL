# Credits

- **Quickshell** (LGPL-3.0), the toolkit this shell runs on: https://quickshell.org
- **Noctalia v4** (MIT, © noctalia-dev): the compositor service's data model (workspace/window shapes, per-output sorting) follows its `NiriService`. No files are copied yet; any that are will keep their license header here. The lock screen's PAM conversation (respond when PAM asks, unlock only on success) follows its `LockContext`; the launcher's use of `DesktopEntry.execute()` follows its applications provider.
- **x-shell** (MIT, © 2026 shinkuan, https://github.com/shinkuan/x-shell): `Effects/Wipe.qml`, `Effects/Cut.qml`, `Effects/Draw.qml`, `Effects/Roll.qml`, `Effects/Hazard.qml` and `Effects/WarningAct.qml` are adapted from its `ui/Wipe.qml`, `ui/Flash.qml`, `ui/Grow.qml`, `ui/Roll.qml`, `ui/Hazard.qml` and `ui/WarningAct.qml`; the lock's door-opening unlock follows its lock sequence; the edge-frame layout and the clip/flash motion take ideas from it. Its license is in [LICENSES/x-shell-MIT.txt](LICENSES/x-shell-MIT.txt).
- **niri** (GPL-3.0): the niri backend speaks its documented IPC (`niri-ipc`); no code is copied.
- **Fonts** (SIL Open Font License 1.1), fetched at build time and shipped with their license files: Archivo, Space Grotesk, Big Shoulders Display (Google Fonts), Departure Mono, JetBrains Mono.
- Visual inspiration: Bungie's *Marathon*. This is an unofficial fan project, not affiliated with or endorsed by Bungie.
