pragma Singleton
import QtQuick
import Quickshell

// The focus timer: a run, then a break, then it stops and waits. Counts from the clock, so sleep
// or a busy moment never makes it drift.
Singleton {
    id: root
    property int minutes: 25
    readonly property int breakMinutes: Math.max(1, Math.round(minutes / 5))
    property string phase: "idle"        // idle | run | break
    property bool paused: false
    property real endsAt: 0
    property real left: 0                // ms
    readonly property real total: (phase === "break" ? breakMinutes : minutes) * 60000
    readonly property real shownMs: phase === "idle" ? total : left
    readonly property real progress: phase === "idle" ? 0 : 1 - left / total
    readonly property string text: { const s = Math.ceil(shownMs / 1000); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
    function begin(p) { phase = p; paused = false; left = total; endsAt = Date.now() + left; }
    function toggle() {
        if (phase === "idle") begin("run");
        else if (paused) { endsAt = Date.now() + left; paused = false; }
        else { left = Math.max(0, endsAt - Date.now()); paused = true; }
    }
    function reset() { phase = "idle"; paused = false; }
    function setMinutes(m) { if (phase === "idle") minutes = Math.max(5, Math.min(120, m)); }
    Timer {
        interval: 250; repeat: true; running: root.phase !== "idle" && !root.paused
        onTriggered: {
            root.left = Math.max(0, root.endsAt - Date.now());
            if (root.left > 0) return;
            const was = root.phase;
            Quickshell.execDetached(["notify-send", "-a", "MRTHN", was === "run" ? "Run over" : "Break over", was === "run" ? "Take " + root.breakMinutes + " minutes." : "Ready for the next run."]);
            if (was === "run") root.begin("break"); else root.reset();
        }
    }
}
