pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "sys.js" as SysJs

// Memory and CPU per open window, its child processes included, read from /proc every 4 s only
// while something shows them (`watching` > 0). Keyed by the window's pid.
Singleton {
    id: root
    property int watching: 0
    property var byPid: ({})             // pid -> { kb, cpu } (cpu in percent of one core)
    property var last: null
    property real lastAt: 0
    readonly property var pids: Compositor.niriState.windows.map(w => w.pid).filter(p => p > 0)
    function of(pid) { return byPid[pid] || { kb: 0, cpu: 0 }; }
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: root.watching > 0; onTriggered: if (!reader.running) reader.running = true }
    Process {
        id: reader
        command: ["sh", "-c", "cat /proc/[0-9]*/stat 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = Date.now(), t = SysJs.procTable(text);
                root.byPid = SysJs.procUse(t, root.last, (now - root.lastAt) / 1000, root.pids);
                root.last = t; root.lastAt = now;
            }
        }
    }
}
