pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "cava.js" as CavaJs

// Audio spectrum from cava (PipeWire), for the visualizer widgets. cava only runs while something
// shows it (`watching` > 0), and stops if it is missing or crashes (retries after 10 s).
Singleton {
    id: root
    property int watching: 0
    property var values: []
    readonly property int bars: 48
    readonly property bool active: proc.running
    readonly property string conf: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/mrthn-shl-cava-" + Quickshell.processId + ".conf"
    property bool confReady: false

    FileView {
        id: confFile
        path: root.conf
        printErrors: false
        Component.onCompleted: { setText(CavaJs.config(root.bars, 60)); root.confReady = true; }
    }
    Process {
        id: proc
        running: root.watching > 0 && root.confReady && !retry.running
        command: ["cava", "-p", root.conf]
        stdout: SplitParser { onRead: line => root.values = CavaJs.parseFrame(line, 1000) }
        onExited: (code) => { root.values = []; if (root.watching > 0) retry.start(); }
    }
    Timer { id: retry; interval: 10000 }
}
