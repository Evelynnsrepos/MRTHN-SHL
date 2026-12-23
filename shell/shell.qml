import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services
import qs.Frame
import qs.Lab
import qs.Notifications
import qs.Osd
import qs.Launcher
import qs.Session
import qs.Lock
import qs.Overview
import qs.Dashboard
import qs.Capture
import qs.Clipboard
import qs.Polkit
import qs.Boot
import qs.Keybinds
import qs.Settings
import qs.AppTheme
import qs.Alert
import qs.Mixer
import qs.Links
import qs.Optics
import qs.Oni
import qs.Switcher
import qs.Signal

// MRTHN-SHL: the layout from config.json on every monitor (edges, sidebar, dock, desktop widgets), notifications, OSD, launcher, power menu, lock screen; style lab on demand.
ShellRoot {
    id: root
    property bool labOpen: false
    readonly property string appTheme: AppTheme.status   // starts the app-theming service

    // one screen at a time: opening a panel closes the others, so one Esc is always enough
    function solo(keep) {
        for (const p of [historyPanel, launcherPanel, powerMenu, overviewPanel, dashboardPanel, clipPanel, keybindPanel, settingsPanel, mixerPanel, linksPanel, opticsPanel, oniPanel, signalPanel])
            if (p !== keep && p.open) p.open = false;
    }

    Backdrop {}
    // what edge and desktop widgets can open
    QtObject {
        id: shellPanels
        property var history: historyPanel
        property var power: powerMenu
        property var dashboard: dashboardPanel
        property var launcher: launcherPanel
        property var clipboard: clipPanel
        property var picker: picker
        property var settings: settingsPanel
        property var keybinds: keybindPanel
        property var mixer: mixerPanel
        property var links: linksPanel
        property var optics: opticsPanel
        property var oni: oniPanel
        property var signal: signalPanel
        property var overview: overviewPanel
        property var boot: bootScreen
        property bool desktopEdit: false
    }
    Variants {
        id: frames
        model: Quickshell.screens
        Frame { panels: shellPanels }
    }

    Popups { held: dashboardPanel.open }
    HeadlineWall {}
    History { id: historyPanel; onOpenChanged: if (open) root.solo(historyPanel) }
    Osd {}
    Launcher { id: launcherPanel; onOpenChanged: if (open) root.solo(launcherPanel) }
    PowerMenu { id: powerMenu; onOpenChanged: if (open) root.solo(powerMenu) }
    LockScreen { id: lockScreen }
    Overview { id: overviewPanel; onOpenChanged: if (open) root.solo(overviewPanel) }
    Dashboard { id: dashboardPanel; onOpenChanged: if (open) root.solo(dashboardPanel) }
    Switcher { id: switcherPanel; shots: overviewPanel.shots || null }
    AreaPicker { id: picker }
    ClipPanel { id: clipPanel; onOpenChanged: if (open) root.solo(clipPanel) }
    PolkitPrompt {}
    KeybindPanel { id: keybindPanel; onOpenChanged: if (open) root.solo(keybindPanel) }
    SettingsPanel { id: settingsPanel; onOpenChanged: if (open) root.solo(settingsPanel); panels: shellPanels; frames: frames.instances }
    Boot { id: bootScreen }
    Breaking {}
    Sealed {}
    Mixer { id: mixerPanel; onOpenChanged: if (open) root.solo(mixerPanel) }
    Links { id: linksPanel; onOpenChanged: if (open) root.solo(linksPanel) }
    Optics { id: opticsPanel; onOpenChanged: if (open) root.solo(opticsPanel) }
    OniPanel { id: oniPanel; onOpenChanged: if (open) root.solo(oniPanel) }
    SignalPanel { id: signalPanel; onOpenChanged: if (open) root.solo(signalPanel) }
    Connections { target: Session; function onLockRequested() { lockScreen.lock(); } }
    // starts the idle chain + sleep watcher, the night light, the replay buffer, weather and one-source-at-a-time
    Binding { target: Idle; property: "locked"; value: lockScreen.locked }
    readonly property var services: [Display.nightOn, Record.replaying, Weather.enabled, Players.oneAtATime]

    LazyLoader {
        active: root.labOpen
        StyleLab {
            visible: true
            onVisibleChanged: if (!visible) root.labOpen = false
        }
    }

    // Fixed actions only; there is deliberately no "run this command" entry point.
    IpcHandler {
        target: "mrthn"
        function lab(): void { root.labOpen = !root.labOpen; }
        function launcher(): void { launcherPanel.toggle(); }
        function power(): void { powerMenu.toggle(); }
        function overview(): void { overviewPanel.toggle(); }
        function dashboard(): void { dashboardPanel.toggle(); }
        // alt-tab: "next" or "prev" through the windows, most recently used first
        function switcher(dir: string): void { switcherPanel.step(dir === "prev" ? -1 : 1); }
        function screenshot(): void { picker.start(); }
        function clipboard(): void { clipPanel.toggle(); }
        function keybinds(): void { keybindPanel.toggle(); }
        function settings(): void { settingsPanel.toggle(); }
        // the sidebar (slide mode) on the focused monitor, or on all with "all"
        function sidebar(which: string): void {
            for (const f of frames.instances) if (which === "all" || f.output === (Compositor.focusedOutput || f.output)) f.toggleSidebar();
        }
        function desktop(action: string): string {
            if (action === "edit") shellPanels.desktopEdit = !shellPanels.desktopEdit;
            else if (action === "done") shellPanels.desktopEdit = false;
            else return "usage: desktop edit|done";
            return shellPanels.desktopEdit ? "editing: drag widgets, then `desktop done`" : "ok";
        }
        // switch every monitor to a layout preset (saved to config.json)
        function layout(preset: string): string {
            if (Config.presets.indexOf(preset) < 0) return "unknown preset; one of " + Config.presets.join(", ");
            const l = JSON.parse(JSON.stringify(Config.fileConfig.layout));
            l.preset = preset;
            Object.keys(l.monitors).forEach(m => delete l.monitors[m].preset);
            Config.save({ layout: l });
            return "ok";
        }
        function lock(): string { return lockScreen.lock() ? "ok" : "refused: PAM service /etc/pam.d/" + lockScreen.pamService + " not found"; }
        function notifications(action: string): string {
            if (action === "toggle") historyPanel.open = !historyPanel.open;
            else if (action === "open") historyPanel.open = true;
            else if (action === "close") historyPanel.open = false;
            else if (action === "clear") Notifs.clearAll();
            else if (action === "dnd") Notifs.dnd = !Notifs.dnd;
            else return "usage: notifications toggle|open|close|clear|dnd";
            return "ok";
        }
        function volume(action: string): string {
            if (action === "up") Audio.step(0.05);
            else if (action === "down") Audio.step(-0.05);
            else if (action === "mute") Audio.toggleMute();
            else if (action === "mic") Audio.toggleMic();
            else return "usage: volume up|down|mute|mic";
            return "ok";
        }
        function mixer(): void { mixerPanel.toggle(); }
        function links(): void { linksPanel.toggle(); }
        function optics(): void { opticsPanel.toggle(); }
        function oni(): void { oniPanel.toggle(); }
        // privacy mode: arm/disarm, probe and the whitelist
        function signal(): void { signalPanel.toggle(); }
        // ask ONI from a script or keybind; the answer shows in the ONI console
        function ask(question: string): string { if (!Oni.ask(question)) return "refused: " + (Oni.log.length ? Oni.log[Oni.log.length - 1].content : "busy"); oniPanel.open = true; return "ok"; }
        function idle(action: string): string {
            if (action === "wake") Idle.keepAwake = !Idle.keepAwake;
            else if (action === "screensoff") Idle.act("screensOff");
            else if (action !== "status") return "usage: idle wake|screensoff|status";
            return JSON.stringify({ state: Idle.state, keepAwake: Idle.keepAwake, media: Idle.mediaPlaying, fullscreen: Idle.fullscreen, stages: Idle.stages, lastAction: Idle.lastAction });
        }
        function night(mode: string): string {
            if (mode === "toggle") return Display.setNight(Config.fileConfig.nightLight.mode === "off" ? "on" : "off") ? "ok" : "?";
            return Display.setNight(mode) ? "ok" : "usage: night off|on|schedule|toggle";
        }
        // brightness up|down [output|all]; no output = the focused monitor
        function brightness(action: string, output: string): string {
            if (!Config.fileConfig.brightness.ddc) return "off: turn on monitor brightness (DDC) in settings";
            const dir = action === "up" ? 1 : action === "down" ? -1 : 0;
            if (!dir) return "usage: brightness up|down [output|all]";
            if (output === "all") { Display.stepAll(dir); return "ok"; }
            return Display.step(output, dir) ? "ok" : "unknown or unread monitor";
        }
        // privacy mode: arm|disarm|toggle ask for your password (pkexec); status is JSON
        function privacy(action: string): string {
            if (action === "status") return JSON.stringify({ installed: Privacy.installed, armed: Privacy.armed, breach: Privacy.breach, provider: Privacy.provider, tunnels: Privacy.tunnels, error: Privacy.error });
            if (action !== "arm" && action !== "disarm" && action !== "toggle") return "usage: privacy arm|disarm|toggle|status";
            return Privacy.run(action === "toggle" ? (Privacy.armed ? "disarm" : "arm") : action) ? "asked" : "refused: " + Privacy.error;
        }
        function record(): string { return Record.toggle(); }
        // Read4U: sel|clip read the highlighted text / clipboard (again: stop), look: hover to read; read4u.js USAGE has them all
        function read4u(cmd: string): string { return Read4U.run(cmd); }
        function replay(): string { return Record.saveReplay(); }
        function perf(action: string): string {
            if (action === "start") { Perf.start(); return "started"; }
            if (action === "stop") { Perf.stop(); return "stopped"; }
            return "usage: perf start|stop";
        }
        function perfReport(): string { return Perf.report(); }
        function channel(name: string): string { return Config.setChannel(name) ? "ok" : "unknown channel; one of " + Config.channels.join(", "); }
        function colors(source: string): string { return Config.setColorSource(source) ? "ok" : "usage: colors channel|wallpaper"; }
        function wallpaper(path: string): string { return Config.setWallpaper(path) ? "ok" : "usage: wallpaper /absolute/path/to/image"; }
        function intensity(level: string): string { return Config.setIntensity(level) ? "ok" : "unknown intensity; one of " + Config.intensities.join(", "); }
        function status(): string {
            return JSON.stringify({ pid: Quickshell.processId, compositor: Compositor.kind, linked: Compositor.connected, channel: Config.channel, colors: Config.colorSource, wallpaper: Config.wallpaper, intensity: Config.intensity, warnings: Config.warnings, notifications: Notifs.history.length, dnd: Notifs.dnd, locked: lockScreen.locked, clipboard: Clipboard.enabled ? Clipboard.entries.length : "off", appTheme: AppTheme.status, appThemeByHand: AppTheme.manual, calendar: Calendar.enabled ? (Calendar.error || Calendar.events.length) : "off", idle: Idle.state, night: Config.fileConfig.nightLight.mode, ddc: Display.outputs, recording: Record.recording, replay: Record.replaying, weather: Weather.enabled ? (Weather.error || (Weather.now ? Weather.now.temp + Weather.unit : "…")) : "off", oni: Oni.cfg.enabled ? Oni.cfg.provider : "off" });
        }
    }
}
