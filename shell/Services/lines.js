.pragma library
// Geometry for the decorative line kit (Effects/Leader, Cable, RuleBank, Counter). Pure, so it is unit-tested.

// Part [t0, t1] of a cubic bezier p = [x0,y0, x1,y1, x2,y2, x3,y3], as the same 8 numbers (de Casteljau).
function subCubic(p, t0, t1) {
    function split(q, t) {          // first part [0, t] of q
        var a = lerp2(q, 0, 2, t), b = lerp2(q, 2, 4, t), c = lerp2(q, 4, 6, t);
        var ab = mid(a, b, t), bc = mid(b, c, t), m = mid(ab, bc, t);
        return [q[0], q[1], a[0], a[1], ab[0], ab[1], m[0], m[1]];
    }
    function rev(q) { return [q[6], q[7], q[4], q[5], q[2], q[3], q[0], q[1]]; }
    t0 = Math.max(0, Math.min(1, t0)); t1 = Math.max(t0, Math.min(1, t1));
    var head = split(p, t1);                                    // [0, t1]
    if (t0 <= 0 || t1 <= 0) return head;
    return rev(split(rev(head), 1 - t0 / t1));                  // drop [0, t0] from it
}
function lerp2(q, i, j, t) { return [q[i] + (q[j] - q[i]) * t, q[i + 1] + (q[j + 1] - q[i + 1]) * t]; }
function mid(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]; }

// A cable from (x1,y1) to (x2,y2) that leaves and lands level (or plumb when `vertical`), like the
// video's harness curves.
function cable(x1, y1, x2, y2, bend, vertical) {
    var k = bend === undefined ? 0.5 : bend;
    if (vertical) { var dy = (y2 - y1) * k; return [x1, y1, x1, y1 + dy, x2, y2 - dy, x2, y2]; }
    var dx = (x2 - x1) * k;
    return [x1, y1, x1 + dx, y1, x2 - dx, y2, x2, y2];
}

// Lengths 0..1 for a bank of hairlines with ragged ends; the same seed always gives the same bank.
function ragged(count, seed, min) {
    var out = [], s = (seed >>> 0) || 1;
    min = min === undefined ? 0.25 : min;
    for (var i = 0; i < count; i++) {
        s = (Math.imul(s, 1103515245) + 12345) >>> 0;
        out.push(min + (1 - min) * ((s >>> 8) % 1000) / 999);
    }
    return out;
}

// How far row i of n has drawn when the whole bank is at `progress` 0..1: rows start one after another
// and each takes `span` rows' worth of time.
function stagger(progress, i, n, span) {
    span = span || 4;
    var v = progress * (n + span) - i;
    return Math.max(0, Math.min(1, v / span));
}

// The video's counters jump by whole digits (2, 24, 247, 2472) instead of rolling: the value shown
// at `progress` 0..1, as text, zero padded to `pad` digits when given. A string steps through as is ("0.52").
function stepDigits(value, progress, pad) {
    var s = typeof value === "string" ? value : String(Math.max(0, Math.round(value)));
    while (pad && s.length < pad) s = "0" + s;
    if (progress >= 1) return s;
    var n = Math.max(1, Math.ceil(Math.max(0, progress) * s.length));
    return s.slice(0, n);
}
