pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "sys.js" as SysJs

// CPU, memory, load and uptime from /proc, sampled every 2 s only while something shows them
// (`watching` > 0), so an idle shell reads nothing.
Singleton {
    id: root
    property int watching: 0
    property int cpu: 0
    property int mem: 0
    property real load: 0
    property int uptime: 0
    property var last: null
    function sample() {
        [stat, meminfo, loadavg, up].forEach(f => f.reload());
        const s = SysJs.cpuSample(stat.text());
        cpu = SysJs.cpuPercent(last, s);
        last = s;
        root.mem = SysJs.memPercent(meminfo.text());
        load = SysJs.load1(loadavg.text());
        uptime = SysJs.uptimeHours(up.text());
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: root.watching > 0; onTriggered: root.sample() }
    FileView { id: stat; path: "/proc/stat"; blockLoading: true; printErrors: false }
    FileView { id: meminfo; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
    FileView { id: loadavg; path: "/proc/loadavg"; blockLoading: true; printErrors: false }
    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
}
