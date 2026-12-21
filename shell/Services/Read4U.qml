pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Read4U (github.com/Evelynnsrepos/Reed4U), the natural-voice screen reader: runs `r4u` for the
// binds, the IPC and the READ chip. `speaking` follows `r4u status` while it reads; status is only
// asked after a command, because each ask starts a Python process.
Singleton {
    id: root
    readonly property var commands: ["sel", "clip", "stop", "pause", "resume"]
    property bool speaking: false
    property bool paused: false
    property string current: ""
    property string error: ""

    function run(cmd) {
        if (commands.indexOf(cmd) < 0) return "usage: read4u " + commands.join("|");
        if (cmd === "pause" || cmd === "resume") paused = cmd === "pause";
        if (cmd === "stop") { speaking = false; paused = false; }
        act.command = ["r4u", cmd];
        act.running = true;
        return "ok";
    }

    Process {
        id: act
        stderr: StdioCollector { id: actErr }
        onExited: code => {
            if (code !== 0) {
                root.error = (actErr.text || "").trim().split("\n").pop().slice(0, 200) || "r4u exited " + code;
                Quickshell.execDetached(["notify-send", "-a", "READ4U", "READ4U // FAILED", root.error]);
                return;
            }
            root.error = "";
            poll.running = true;
        }
    }
    Process {
        id: poll
        command: ["r4u", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim();
                root.speaking = line.startsWith("speaking: ");
                root.current = root.speaking ? line.slice(10) : "";
                if (!root.speaking) root.paused = false;
            }
        }
    }
    Timer { running: root.speaking; repeat: true; interval: 1000; onTriggered: if (!poll.running) poll.running = true }
}
