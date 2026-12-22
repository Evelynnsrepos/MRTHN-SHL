.pragma library
// Where a dock shape puts its icons (Frame/DockShape.qml draws them). Everything is worked out for a
// dock on the bottom edge, in px, from the icon size u:
//   { w, h, base, cells: [{ x, y, w, h, z, rot }] }   base = how much of h it keeps free for itself;
// the rest (a card standing up, a torn-off stub) reaches over your windows.
// focus, hover: index or -1. turn: which icon sits on top of the orbit.

// the loot grid: two rows, mixed cells [col, row, cols, rows], six apps to a block of eight columns
var LOOT = {
    1: [[0, 0, 2, 2]],
    2: [[0, 0, 2, 2], [2, 0, 2, 2]],
    3: [[0, 0, 3, 2], [3, 0, 2, 1], [3, 1, 2, 1]],
    4: [[0, 0, 3, 2], [3, 0, 2, 1], [3, 1, 2, 1], [5, 0, 2, 2]],
    5: [[0, 0, 3, 2], [3, 0, 2, 1], [5, 0, 1, 1], [3, 1, 1, 1], [4, 1, 2, 1]],
    6: [[0, 0, 3, 2], [3, 0, 2, 1], [5, 0, 1, 1], [6, 0, 2, 2], [3, 1, 1, 1], [4, 1, 2, 1]]
};
function cols(block) { return block.reduce(function (m, c) { return Math.max(m, c[0] + c[2]); }, 0); }

function row(n, u, w, h, gap, focus, fw, fh) {
    var x = 0, top = Math.max(h, fh), cells = [];
    for (var i = 0; i < n; i++) {
        var on = i === focus, cw = on ? fw : w, ch = on ? fh : h;
        cells.push({ x: x, y: top - ch, w: cw, h: ch, z: 0, rot: 0 });
        x += cw + gap;
    }
    return { w: Math.max(0, x - gap), h: top, base: h, cells: cells };
}

function place(shape, n, u, focus, hover, turn, open) {
    var r, i, x, c, cells = [];
    n = Math.max(0, n);
    switch (shape) {
    case "ability":
        r = row(n, u, 1.6 * u, 1.2 * u, 5, focus, 2.5 * u, 1.2 * u);
        r.h += 26; r.base = r.h;                                    // the window counts under the tiles
        return r;
    case "loot":
        c = 1.2 * u; x = 0;
        for (i = 0; i < n; i += 6) {
            var block = LOOT[Math.min(6, n - i)];
            block.forEach(function (b) { cells.push({ x: x + b[0] * (c + 4), y: b[1] * (c + 4), w: b[2] * (c + 4) - 4, h: b[3] * (c + 4) - 4, z: 0, rot: 0 }); });
            x += cols(block) * (c + 4);
        }
        return { w: Math.max(0, x - 4), h: 2 * c + 4, base: 2 * c + 4, cells: cells };
    case "strip": return row(n, u, 1.6 * u, 2.3 * u, 5, focus, 3.1 * u, 3.5 * u);
    case "nodes":
        for (i = 0; i < n; i++) cells.push({ x: 6 + i * 2.35 * u, y: 6, w: 1.3 * u, h: 1.3 * u, z: 0, rot: 0 });
        return { w: n ? (n - 1) * 2.35 * u + 1.3 * u + 12 : 0, h: 1.3 * u + 12, base: 1.3 * u + 12, cells: cells };
    case "orbit":
        var R = 5.6 * u, W = 2 * R * Math.sin(1.05) + 1.2 * u, cy = 0.9 * u + R;
        for (i = 0; i < n; i++) {
            var a = (i - turn) * 0.3, s = i === turn ? 1.55 * u : 1.1 * u;
            cells.push({ x: W / 2 + R * Math.sin(a) - s / 2, y: cy - R * Math.cos(a) - s / 2, w: s, h: s, z: i === turn ? 2 : 1, rot: 0, off: Math.abs(a) > 1.06 });
        }
        return { w: W, h: 3.5 * u, base: 0, cells: cells, R: R, cy: cy };
    case "shuffle":
        for (i = 0; i < n; i++) {
            var up = i === focus || i === hover;
            cells.push({ x: 0.3 * u + i * 1.8 * u, y: up ? 0 : 0.6 * u, w: 2.45 * u, h: 2.6 * u, z: i === hover ? n + 1 : i === focus ? n : i, rot: 0 });
        }
        return { w: n ? (n - 1) * 1.8 * u + 3.05 * u : 0, h: 3.2 * u, base: 2.6 * u, cells: cells };
    case "stubs":
        for (i = 0; i < n; i++) {
            var torn = !!(open && open[i]);
            cells.push({ x: i * 2.1 * u, y: torn ? 4 : 0.55 * u, w: 2.1 * u, h: 2.35 * u, z: torn ? 1 : 0, rot: torn ? -7 : 0 });
        }
        return { w: n * 2.1 * u, h: 2.9 * u, base: 2.35 * u, cells: cells };
    case "checker":
        for (i = 0; i < n; i++) cells.push({ x: 1.1 * u + i * 2.2 * u, y: 0, w: 1.65 * u, h: 1.65 * u, z: 1, rot: 0 });
        return { w: n ? (n - 1) * 2.2 * u + 3.85 * u : 0, h: 2.6 * u, base: 2.6 * u, cells: cells };
    case "pile":
        // spreads out while touched
        var step = (hover >= 0 ? 1.14 : 0.62) * u, full = (n - 1) * 1.14 * u + 1.08 * u, H = (n - 1) * step + 1.08 * u;
        for (i = 0; i < n; i++) cells.push({ x: i * 0.95 * u, y: full - H + i * step, w: 5.2 * u, h: 1.08 * u, z: i === hover ? n : i, rot: 0 });
        return { w: n ? (n - 1) * 0.95 * u + 5.2 * u : 0, h: Math.max(0, full), base: 0, cells: cells };
    }
    return { w: 0, h: 0, base: 0, cells: [] };
}
