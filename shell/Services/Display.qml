pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "features.js" as FeaturesJs

// Monitor brightness over DDC/CI (ddcutil; desktop monitors have no backlight device) and the night
// light (wlsunset). Both are opt-in in settings. ddcutil calls are slow (~0.2–1 s) and must not overlap
// on one bus, so changes queue and only the latest value per monitor is sent.
Singleton {
    id: root
    readonly property var cfg: Config.fileConfig
    readonly property bool ddc: cfg.brightness.ddc
    property var buses: ({})                // output -> i2c bus
    property var levels: ({})               // output -> 0..100
    property string error: ""
    property bool detecting: false
    readonly property var outputs: Object.keys(buses).sort()

    // OSD hook: (output, 0..1)
    signal changed(string output, real value)
    property string osdOutput: ""
    property real osdValue: 0

    function level(output) { return levels[output] === undefined ? -1 : levels[output]; }
    function set(output, value) {
        if (buses[output] === undefined) return false;
        const v = Math.max(0, Math.min(100, Math.round(value)));
        const l = Object.assign({}, levels); l[output] = v; levels = l;
        pending[output] = v;
        osdOutput = output; osdValue = v / 100; changed(output, v / 100);
        pump();
        return true;
    }
    function step(output, dir) {
        const o = output || Compositor.focusedOutput;
        if (level(o) < 0) return false;
        return set(o, level(o) + dir * cfg.brightness.step);
    }
    function stepAll(dir) { outputs.forEach(o => { if (level(o) >= 0) set(o, level(o) + dir * cfg.brightness.step); }); }
    function detect() {
        if (!ddc || detecting) return;
        error = ""; detecting = true; detectProc.running = true;
    }
    onDdcChanged: if (ddc) detect(); else { buses = {}; levels = {}; }

    property var pending: ({})
    property var readQueue: []
    function pump() {
        if (setProc.running) return;
        const o = Object.keys(pending)[0];
        if (o !== undefined) {
            const v = pending[o]; delete pending[o];
            setProc.command = ["ddcutil", "--bus", String(buses[o]), "--noverify", "setvcp", "10", String(v)];
            setProc.running = true;
            return;
        }
        const r = readQueue.shift();
        if (r !== undefined) {
            readProc.output = r;
            readProc.command = ["ddcutil", "--bus", String(buses[r]), "--brief", "getvcp", "10"];
            readProc.running = true;
        }
    }
    Process {
        id: detectProc
        command: ["ddcutil", "detect", "--terse"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.buses = FeaturesJs.parseDdcDetect(text);
                root.readQueue = Object.keys(root.buses);
                if (!root.readQueue.length) root.error = "NO DDC MONITORS // CHECK I2C ACCESS";
                root.pump();
            }
        }
        onExited: code => { root.detecting = false; if (code !== 0 && !Object.keys(root.buses).length) root.error = "DDCUTIL FAILED // IS IT INSTALLED + I2C ON?"; }
    }
    Process {
        id: setProc
        onExited: root.pump()
    }
    Process {
        id: readProc
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const v = FeaturesJs.parseVcp(text);
                if (v) { const l = Object.assign({}, root.levels); l[readProc.output] = Math.round(v.value * 100 / (v.max || 100)); root.levels = l; }
            }
        }
        onExited: root.pump()
    }
    Component.onCompleted: if (ddc) detect()

    // ── night light ──
    readonly property var nightArgs: FeaturesJs.nightArgs(cfg.nightLight)
    readonly property bool nightOn: !!nightArgs
    function setNight(mode) {
        if (["off", "on", "schedule"].indexOf(mode) < 0) return false;
        Config.save({ nightLight: { mode: mode } });
        return true;
    }
    function cycleNight() { setNight({ off: "on", on: "schedule", schedule: "off" }[cfg.nightLight.mode]); }
    Process {
        id: night
        // a new argv restarts it; Session.simulated (preview) never touches the real gamma
        command: root.nightArgs || ["true"]
        property bool restarting: false
        running: root.nightOn && !Session.simulated && !restarting
        onCommandChanged: { restarting = true; nightRestart.restart(); }
    }
    Timer { id: nightRestart; interval: 150; onTriggered: night.restarting = false }
}
