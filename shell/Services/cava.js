.pragma library
// cava's raw ascii output: one frame per line, "12;40;7;...;" with values 0..max. Pure, so it is unit-tested.
function parseFrame(line, max) {
    var out = [];
    var parts = (line || "").split(";");
    for (var i = 0; i < parts.length && out.length < 256; i++) {
        if (parts[i] === "") continue;
        var v = Number(parts[i]);
        out.push(isFinite(v) ? Math.max(0, Math.min(1, v / max)) : 0);
    }
    return out;
}
// Fixed config text; only the bar count (a clamped integer) is filled in.
function config(bars, fps) {
    bars = Math.max(4, Math.min(128, Math.round(bars) || 32));
    fps = Math.max(10, Math.min(144, Math.round(fps) || 60));
    return "[general]\nbars = " + bars + "\nframerate = " + fps + "\n\n[input]\nmethod = pipewire\nsource = auto\n\n" +
           "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 1000\n" +
           "bar_delimiter = 59\nframe_delimiter = 10\nchannels = mono\n\n[smoothing]\nnoise_reduction = 66\n";
}
// "ridge" style: spectrum snapshots standing on a plate seen in perspective, oldest at the near left end,
// newest at the far right; bass on the near edge, level = height, older traces flatten. yaw/pitch in radians.
// Returns { plate: 4 corners, traces: [{ top, base, age }] } in screen px, ordered far to near so drawing in
// order with each trace filled down to its base hides what is behind it. Pure, so it is unit-tested.
function ridge(history, w, h, yaw, pitch) {
    var out = { plate: [], traces: [] }, n = history.length;
    if (w <= 0 || h <= 0) return out;
    var L = 1, D = 0.3, H = 0.16, dist = 1.7, cy = Math.cos(yaw), sy = Math.sin(yaw), cp = Math.cos(pitch), sp = Math.sin(pitch);
    function proj(x, z, y) {
        var px = x - L / 2, pz = z - D / 2;
        var x1 = px * cy - pz * sy, z1 = px * sy + pz * cy;
        var y2 = y * cp + z1 * sp, z2 = z1 * cp - y * sp;   // camera looks down: far = higher on screen
        return [x1 / (dist + z2), -y2 / (dist + z2), z2];
    }
    // fit the plate and its tallest possible traces into w x h
    var box = [];
    [0, L].forEach(function (x) { [0, D].forEach(function (z) { [0, H].forEach(function (y) { box.push(proj(x, z, y)); }); }); });
    var x0 = Math.min.apply(null, box.map(function (p) { return p[0]; })), x1 = Math.max.apply(null, box.map(function (p) { return p[0]; }));
    var y0 = Math.min.apply(null, box.map(function (p) { return p[1]; })), y1 = Math.max.apply(null, box.map(function (p) { return p[1]; }));
    var k = Math.min(w / (x1 - x0), h / (y1 - y0)), ox = (w - (x1 - x0) * k) / 2 - x0 * k, oy = (h - (y1 - y0) * k) / 2 - y0 * k;
    function scr(x, z, y) { var p = proj(x, z, y); return [ox + p[0] * k, oy + p[1] * k, p[2]]; }
    out.plate = [scr(0, 0, 0), scr(L, 0, 0), scr(L, D, 0), scr(0, D, 0)].map(function (p) { return [p[0], p[1]]; });
    var m0 = 0.04 * L, span = L - 2 * m0;
    for (var i = 0; i < n; i++) {
        var f = history[i] || [], m = Math.max(f.length, 2), x = m0 + (n > 1 ? i / (n - 1) : 1) * span;
        var fade = 0.12 + 0.88 * Math.pow(n > 1 ? i / (n - 1) : 1, 1.6), top = [], base = [];
        for (var j = 0; j < m; j++) {
            var t = j / (m - 1), z = D * (0.06 + 0.88 * t), env = Math.min(1, 4 * t * (1 - t) * 1.6);
            var a = scr(x, z, (f[j] || 0) * H * fade * env), b = scr(x, z, 0);
            top.push([a[0], a[1]]); base.push([b[0], b[1]]);
        }
        out.traces.push({ top: top, base: base, age: n > 1 ? 1 - i / (n - 1) : 0, depth: scr(x, D / 2, 0)[2] });
    }
    out.traces.sort(function (a, b) { return b.depth - a.depth; });
    return out;
}
