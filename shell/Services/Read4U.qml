pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "read4u.js" as Read4UJs

// Read4U (github.com/Evelynnsrepos/Reed4U), the natural-voice screen reader: runs `r4u` for the
// binds, the IPC, the READ chip and its settings page, on your usual Read4U setup or on one of the
// shell's own (read4u.mode). `speaking` follows `r4u status` while it reads; status is only asked
// after a command, because each ask starts a Python process.
Singleton {
    id: root
    readonly property var commands: ["sel", "clip", "look", "stop", "pause", "resume"]
    readonly property string mode: Config.fileConfig.read4u.mode
    property bool speaking: false
    property bool paused: false
    property string current: ""
    property string error: ""
    property string state: ""           // "" (not asked yet) | "ok" | "old" (no `r4u info`) | "missing"
    property var info: null             // read4u.js parseInfo, while state is "ok"
    property int settle: 0              // seconds left to look for speech that started outside `act`

    function argv(args) { return Read4UJs.argv(mode, args); }
    function run(cmd) {
        if (commands.indexOf(cmd) < 0) return "usage: read4u " + commands.join("|");
        if (cmd === "look") {
            // `r4u look` runs for as long as the glass is open; a second one closes it
            if (glass.running) Quickshell.execDetached(argv(["look"]));
            else { glass.command = argv(["look"]); glass.running = true; }
            return "ok";
        }
        if (act.running) return "busy";
        if (cmd === "pause" || cmd === "resume") paused = cmd === "pause";
        if (cmd === "stop") { speaking = false; paused = false; }
        act.command = argv([cmd]);
        act.running = true;
        return "ok";
    }
    function setup() { Quickshell.execDetached(argv(["setup"])); }
    function refresh() { if (!asker.running) { asker.mode = mode; asker.command = argv(["info"]); asker.running = true; } }
    // `use` or `device` with a value; returns the settings page's warnings. announce: say so in a notification
    function change(args, announce) {
        if (setter.running) return ["read4u is still busy with the last change"];
        error = "";
        setter.announce = announce || "";
        setter.command = argv(args);
        setter.running = true;
        return [];
    }
    // the next (1) or previous (-1) hotkey voice
    function cycleVoice(dir) {
        if (lister.running || setter.running) return;
        lister.dir = dir;
        lister.command = argv(["use"]);
        lister.running = true;
    }
    function notify(title, body) { Quickshell.execDetached(["notify-send", "-a", "READ4U", title, body]); }
    function fail(code, text) {
        error = code === 127 ? "r4u is not installed, get it from github.com/Evelynnsrepos/Reed4U"
            : (text || "").trim().split("\n").pop().slice(0, 200) || "r4u exited " + code;
        notify("READ4U // FAILED", error);
    }

    onModeChanged: {
        // the other setup has its own daemon: don't leave it talking where the chip can't stop it
        if (speaking) Quickshell.execDetached(Read4UJs.argv(mode === "own" ? "shared" : "own", ["stop"]));
        speaking = false; paused = false;
        if (state) refresh();
    }

    Process {
        id: act
        stderr: StdioCollector { id: actErr }
        onExited: code => {
            if (code !== 0) return root.fail(code, actErr.text);
            root.error = "";
            poll.running = true;
        }
    }
    Process {
        id: glass
        stderr: StdioCollector { id: glassErr }
        onExited: code => {
            if (code !== 0) return root.fail(code, glassErr.text);
            root.error = "";
            root.settle = 5;            // a click on the glass reads on its own, a moment after it closes
        }
    }
    Process {
        id: poll
        command: root.argv(["status"])
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim();
                root.speaking = line.startsWith("speaking: ");
                root.current = root.speaking ? line.slice(10) : "";
                if (!root.speaking) root.paused = false;
            }
        }
    }
    Timer {
        running: root.speaking || root.settle > 0; repeat: true; interval: 1000
        onTriggered: { if (root.settle > 0) root.settle--; if (!poll.running) poll.running = true; }
    }
    Process {
        id: asker
        property string mode: ""
        stdout: StdioCollector { id: askOut }
        onExited: code => {
            if (mode !== root.mode) return root.refresh();      // the mode changed while it ran
            const i = code === 0 ? Read4UJs.parseInfo(askOut.text) : null;
            // an unchanged answer keeps the object, so the settings page doesn't rebuild its rows
            if (JSON.stringify(i) !== JSON.stringify(root.info)) root.info = i;
            root.state = i ? "ok" : code === 127 ? "missing" : "old";
        }
    }
    Process {
        id: setter
        property string announce: ""
        stderr: StdioCollector { id: setErr }
        onExited: code => {
            if (code !== 0) root.fail(code, setErr.text);
            else if (announce) root.notify("READ4U // VOICE", announce);
            root.refresh();
        }
    }
    Process {
        id: lister
        property int dir: 1
        stdout: StdioCollector { id: listOut }
        stderr: StdioCollector { id: listErr }
        onExited: code => {
            const next = code === 0 ? Read4UJs.nextVoice(listOut.text, dir) : "";
            if (next) root.change(["use", next], next);
            else root.fail(code, code === 0 ? "this Read4U can't switch voices yet, update it" : listErr.text);
        }
    }
}
