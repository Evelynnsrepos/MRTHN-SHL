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
