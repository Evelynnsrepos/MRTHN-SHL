pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "features.js" as FeaturesJs

// Screen capture with gpu-screen-recorder (hardware encoding, cheap enough to leave the replay buffer
// on while gaming). `record` toggles a recording of the focused monitor; with the replay buffer on,
// `replay` saves the last N seconds. Files go to record.dir. NixOS: programs.gpu-screen-recorder.enable
// (gives it the capability it needs to capture a monitor directly).
Singleton {
    id: root
    readonly property var cfg: Config.fileConfig.record
    readonly property string dir: FeaturesJs.home(cfg.dir, Quickshell.env("HOME"))
    readonly property bool recording: rec.running
    readonly property bool replaying: replay.running
    property string output: ""
    property real startedAt: 0
    property string lastFile: ""
    property string error: ""
    property int elapsed: 0

    Timer { running: root.recording; repeat: true; interval: 1000; onTriggered: root.elapsed = Math.round((Date.now() - root.startedAt) / 1000) }

    function toggle() {
        if (rec.running) { rec.signal(2); return "stopping"; }        // SIGINT: finish the file cleanly
        if (Session.simulated) { notify("PREVIEW // RECORDING SIMULATED", ""); return "simulated"; }
        output = Compositor.focusedOutput || (Quickshell.screens[0] ? Quickshell.screens[0].name : "");
        lastFile = dir + "/MRTHN_" + FeaturesJs.stamp(new Date()) + ".mp4";
        rec.command = FeaturesJs.recordArgs(cfg, output, lastFile, "");
        error = ""; elapsed = 0; startedAt = Date.now();
        mkdir.command = ["mkdir", "-p", "--", dir];
        mkdir.then = () => { rec.running = true; };
        mkdir.running = true;
        return "recording " + output;
    }
    function saveReplay() {
        if (!replay.running) return "replay buffer is off";
        replay.signal(10);                                             // SIGUSR1: write the buffer out
        notify("REPLAY // LAST " + cfg.replaySeconds + "s SAVED", dir);
        return "saved";
    }
    function notify(title, body) { Quickshell.execDetached(["notify-send", "-a", "CAPTURE", "-i", "media-record", title, body]); }

    Process {
        id: mkdir
        property var then: null
        onExited: if (then) { const t = then; then = null; t(); }
    }
    Process {
        id: rec
        stderr: StdioCollector { id: recErr }
        onExited: code => {
            if (code === 0) root.notify("CAPTURE // SAVED // " + Math.floor(root.elapsed / 60) + ":" + String(root.elapsed % 60).padStart(2, "0"), root.lastFile);
            else { root.error = (recErr.text || "").trim().split("\n").pop().slice(0, 200) || "gpu-screen-recorder exited " + code; root.notify("CAPTURE // FAILED", root.error); }
        }
    }
    // the replay buffer runs whenever it is on; it follows the focused monitor at start
    readonly property bool replayWanted: cfg.replay && !Session.simulated
    Process {
        id: replay
        running: false
        onExited: code => {
            if (root.replayWanted && root.setup !== setup) root.startReplay();
            else if (root.replayWanted && code !== 0) root.error = "replay buffer stopped (" + code + ")";
        }
        property string setup: ""        // the settings it was started with
    }
    onReplayWantedChanged: startReplay()
    // other settings for the buffer: end it, onExited starts it again with them
    readonly property string setup: JSON.stringify(cfg)
    onSetupChanged: if (replay.running) replay.signal(2)
    function startReplay() {
        if (!replayWanted) { if (replay.running) replay.signal(2); return; }
        if (replay.running) return;
        const out = Compositor.focusedOutput || (Quickshell.screens[0] ? Quickshell.screens[0].name : "");
        if (!out) { replayRetry.restart(); return; }
        replay.setup = setup;
        replay.command = FeaturesJs.recordArgs(cfg, out, "", dir);
        mkdir.command = ["mkdir", "-p", "--", dir];
        mkdir.then = () => { replay.running = true; };
        mkdir.running = true;
    }
    Timer { id: replayRetry; interval: 3000; onTriggered: root.startReplay() }
    Component.onCompleted: replayRetry.restart()
}
