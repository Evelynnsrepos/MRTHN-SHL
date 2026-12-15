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
    // network (bytes per second per interface, busiest first) and the hardware probe (-1 = unknown)
    property var nets: []
    property var lastNet: null
    property int temp: -1
    property int gpu: -1
    property int disk: -1
    // the last 60 samples (2 min) for the readout's and the rail's traces
    property var cpuHist: []
    property var gpuHist: []
    property var memHist: []
    property var netHist: []
    function sample() {
        [stat, meminfo, loadavg, up, netdev].forEach(f => f.reload());
        const n = SysJs.netDev(netdev.text());
        nets = SysJs.netRates(lastNet, n, 2);
        lastNet = n;
        if (!hw.running) hw.running = true;
        const s = SysJs.cpuSample(stat.text());
        cpu = SysJs.cpuPercent(last, s);
        last = s;
        root.mem = SysJs.memPercent(meminfo.text());
        load = SysJs.load1(loadavg.text());
        uptime = SysJs.uptimeHours(up.text());
        cpuHist = cpuHist.concat([cpu]).slice(-60);
        gpuHist = gpuHist.concat([Math.max(0, gpu)]).slice(-60);
        memHist = memHist.concat([root.mem]).slice(-60);
        netHist = netHist.concat([nets[0] ? nets[0].rx : 0]).slice(-60);
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: root.watching > 0; onTriggered: root.sample() }
    FileView { id: stat; path: "/proc/stat"; blockLoading: true; printErrors: false }
    FileView { id: meminfo; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
    FileView { id: loadavg; path: "/proc/loadavg"; blockLoading: true; printErrors: false }
    FileView { id: netdev; path: "/proc/net/dev"; blockLoading: true; printErrors: false }
    // CPU temperature (first k10temp/coretemp/zenpower/cpu_thermal hwmon), AMD/Intel GPU busy %, and root
    // disk use. A fixed script with no input; anything it can't find is left out.
    Process {
        id: hw
        command: ["sh", "-c", 'for h in /sys/class/hwmon/hwmon*; do case "$(cat "$h/name" 2>/dev/null)" in k10temp|coretemp|zenpower|cpu_thermal) t=$(cat "$h/temp1_input" 2>/dev/null) && echo "temp=$((t/1000))" && break;; esac; done; for g in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r "$g" ] && echo "gpu=$(cat "$g")" && break; done; df -P / 2>/dev/null | awk \'NR==2{sub("%","",$5); print "disk="$5}\'']
        stdout: StdioCollector { onStreamFinished: { const r = SysJs.hwProbe(text); root.temp = r.temp; root.gpu = r.gpu; root.disk = r.disk; } }
    }
    FileView { id: up; path: "/proc/uptime"; blockLoading: true; printErrors: false }
}
