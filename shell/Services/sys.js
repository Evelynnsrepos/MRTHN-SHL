.pragma library
// /proc readers for the dashboard's telemetry (CPU, memory, load, uptime). Pure, so it is unit-tested.

// first line of /proc/stat -> { busy, total } jiffies; usage is the change between two samples
function cpuSample(stat) {
    var line = (stat || "").split("\n")[0] || "";
    var f = line.trim().split(/\s+/);
    if (f[0] !== "cpu") return null;
    var n = f.slice(1).map(Number);
    if (n.length < 4 || n.some(isNaN)) return null;
    var idle = n[3] + (n[4] || 0);                    // idle + iowait
    var total = n.reduce(function (a, b) { return a + b; }, 0);
    return { busy: total - idle, total: total };
}
function cpuPercent(prev, cur) {
    if (!prev || !cur || cur.total <= prev.total) return 0;
    return Math.max(0, Math.min(100, Math.round((cur.busy - prev.busy) * 100 / (cur.total - prev.total))));
}
// /proc/meminfo -> percent used (MemTotal - MemAvailable)
function memPercent(info) {
    var m = {};
    (info || "").split("\n").forEach(function (l) { var p = l.match(/^(\w+):\s+(\d+)/); if (p) m[p[1]] = Number(p[2]); });
    if (!m.MemTotal || m.MemAvailable === undefined) return 0;
    return Math.round((m.MemTotal - m.MemAvailable) * 100 / m.MemTotal);
}
// /proc/loadavg -> 1-minute load
function load1(text) { var v = parseFloat((text || "").split(" ")[0]); return isNaN(v) ? 0 : v; }
// /proc/uptime -> whole hours
function uptimeHours(text) { var v = parseFloat((text || "").split(" ")[0]); return isNaN(v) ? 0 : Math.floor(v / 3600); }

// /proc/net/dev -> { iface: { rx, tx } } in bytes; loopback left out
function netDev(text) {
    var out = {};
    (text || "").split("\n").slice(2).forEach(function (l) {
        var m = l.match(/^\s*([^:\s]+):\s*(.*)$/);
        if (!m || m[1] === "lo") return;
        var f = m[2].trim().split(/\s+/).map(Number);
        if (f.length >= 9 && !isNaN(f[0]) && !isNaN(f[8])) out[m[1]] = { rx: f[0], tx: f[8] };
    });
    return out;
}
// two netDev samples `secs` apart -> [{ name, rx, tx }] in bytes per second, busiest first
function netRates(prev, cur, secs) {
    return Object.keys(cur || {}).map(function (k) {
        var p = (prev || {})[k];
        var rx = p && cur[k].rx >= p.rx ? (cur[k].rx - p.rx) / secs : 0;
        var tx = p && cur[k].tx >= p.tx ? (cur[k].tx - p.tx) / secs : 0;
        return { name: k, rx: rx, tx: tx };
    }).sort(function (a, b) { return (b.rx + b.tx) - (a.rx + a.tx) || (a.name < b.name ? -1 : 1); });
}
function human(bps) {
    if (bps >= 1e9) return (bps / 1e9).toFixed(1) + "G";
    if (bps >= 1e6) return (bps / 1e6).toFixed(1) + "M";
    if (bps >= 1e3) return Math.round(bps / 1e3) + "K";
    return Math.round(bps) + "B";
}
// the hardware probe's output: "temp=61\ngpu=34\ndisk=72\n" (any line may be missing) -> numbers or -1
function hwProbe(text) {
    var r = { temp: -1, gpu: -1, disk: -1 };
    (text || "").split("\n").forEach(function (l) {
        var m = l.match(/^(temp|gpu|disk)=(\d+)$/);
        if (m) r[m[1]] = Math.min(m[1] === "temp" ? 150 : 100, Number(m[2]));
    });
    return r;
}
