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
// the same for every core: /proc/stat -> [{ busy, total }]
function coreSamples(stat) {
    return (stat || "").split("\n").filter(function (l) { return /^cpu\d+ /.test(l); }).map(function (l) { return cpuSample(l.replace(/^cpu\d+/, "cpu")); });
}
// /proc/meminfo -> { used, total } in KiB
function memInfo(info) {
    var m = {};
    (info || "").split("\n").forEach(function (l) { var p = l.match(/^(MemTotal|MemAvailable):\s+(\d+)/); if (p) m[p[1]] = Number(p[2]); });
    return m.MemTotal && m.MemAvailable !== undefined ? { used: m.MemTotal - m.MemAvailable, total: m.MemTotal } : { used: 0, total: 0 };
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
// the hardware probe's output: "temp=61\ngpu=34\ndisk=72\n" (any line may be missing) -> numbers or -1.
// temps in degrees, gpu and disk in percent, diskused and disksize in KiB
function hwProbe(text) {
    var max = { temp: 150, gpu: 100, disk: 100, gputemp: 150, ssdtemp: 150, diskused: 1e13, disksize: 1e13 }, r = {};
    for (var k in max) r[k] = -1;
    (text || "").split("\n").forEach(function (l) {
        var m = l.match(/^([a-z]+)=(\d+)$/);
        if (m && max.hasOwnProperty(m[1])) r[m[1]] = Math.min(max[m[1]], Number(m[2]));
    });
    return r;
}
// all of /proc/*/stat, one line each -> { pid: { ppid, ticks, kb } }. The name in brackets is the
// program's own and may hold spaces and brackets, so the fields are read after the last one.
function procTable(text) {
    var out = {};
    (text || "").split("\n").forEach(function (l) {
        var end = l.lastIndexOf(")"), pid = parseInt(l, 10);
        if (end < 0 || !(pid > 0)) return;
        var f = l.slice(end + 2).split(" ").map(Number);     // f[0] = state (field 3)
        if (f.length < 22) return;
        out[pid] = { ppid: f[1], ticks: f[11] + f[12], kb: f[21] * 4 };   // shortcut: 4 KiB pages and 100 ticks/s, true on x86-64
    });
    return out;
}
// what each of `pids` uses with all its descendants: { pid: { kb, cpu } }
function procUse(table, prev, secs, pids) {
    var kids = {};
    Object.keys(table).forEach(function (p) { var pp = table[p].ppid; (kids[pp] = kids[pp] || []).push(p); });
    var out = {};
    pids.forEach(function (pid) {
        var kb = 0, ticks = 0, seen = {}, todo = [String(pid)];
        while (todo.length) {
            var p = todo.pop();
            if (seen[p] || !table[p]) continue;
            seen[p] = true;
            kb += table[p].kb;
            if (prev && prev[p]) ticks += Math.max(0, table[p].ticks - prev[p].ticks);
            todo = todo.concat(kids[p] || []);
        }
        out[pid] = { kb: kb, cpu: prev && secs > 0 ? Math.round(ticks / secs) : 0 };
    });
    return out;
}
function gb(kb) { return kb >= 1048576 ? (kb / 1048576).toFixed(1) + "G" : Math.round(kb / 1024) + "M"; }
