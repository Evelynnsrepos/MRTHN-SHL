.pragma library
// Drawing helpers for the big widgets (Widgets/Kit). Pure, unit-tested where they decide something.

// the same number 0-1 for the same i, every time
function rnd(i) { var v = Math.sin(i * 127.1 + 3) * 43758.5; return v - Math.floor(v); }

// ordered dither: fills `cell` px squares of a w x h area where value(x, y) (0-1) beats the pattern.
// Neighbours in a row are drawn as one rectangle.
var BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
function dither(g, w, h, cell, value) {
    for (var y = 0; y * cell < h; y++) {
        var from = -1;
        for (var x = 0; x * cell <= w; x++) {
            var on = x * cell < w && value(x * cell, y * cell) > (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16;
            if (on && from < 0) from = x;
            if (!on && from >= 0) { g.fillRect(from * cell, y * cell, (x - from) * cell, cell); from = -1; }
        }
    }
}

// inventory cells for windows by memory (KiB, biggest first) in a cols x rows grid:
// [{ i, x, y, w, h }]. A cell shrinks until it fits; what finds no room at all is left out.
function pack(sizes, cols, rows) {
    var used = {}, out = [], shapes = [[3, 2], [2, 2], [2, 1], [1, 1]];
    function free(x, y, w, h) { for (var i = x; i < x + w; i++) for (var j = y; j < y + h; j++) if (i >= cols || j >= rows || used[i + "," + j]) return false; return true; }
    sizes.forEach(function (kb, i) {
        for (var s = kb > 4e6 ? 0 : kb > 1.5e6 ? 1 : kb > 6e5 ? 2 : 3; s < 4; s++) for (var y = 0; y < rows; y++) for (var x = 0; x < cols; x++) {
            var w = shapes[s][0], h = shapes[s][1];
            if (!free(x, y, w, h)) continue;
            for (var a = x; a < x + w; a++) for (var b = y; b < y + h; b++) used[a + "," + b] = true;
            out.push({ i: i, x: x, y: y, w: w, h: h });
            return;
        }
    });
    return out;
}
