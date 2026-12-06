import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services
import qs.Bar
import qs.Lab

// MRTHN-SHL, phase 0: test bar on every monitor, style lab on demand, perf instrumentation.
ShellRoot {
    id: root
    property bool labOpen: false

    Variants {
        model: Quickshell.screens
        PerfBar {}
    }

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
        function perf(action: string): string {
            if (action === "start") { Perf.start(); return "started"; }
            if (action === "stop") { Perf.stop(); return "stopped"; }
            return "usage: perf start|stop";
        }
        function perfReport(): string { return Perf.report(); }
        function channel(name: string): string { return Config.setChannel(name) ? "ok" : "unknown channel; one of " + Config.channels.join(", "); }
        function intensity(level: string): string { return Config.setIntensity(level) ? "ok" : "unknown intensity; one of " + Config.intensities.join(", "); }
        function status(): string {
            return JSON.stringify({ pid: Quickshell.processId, compositor: Compositor.kind, linked: Compositor.connected, channel: Config.channel, intensity: Config.intensity, warnings: Config.warnings });
        }
    }
}
