.pragma library
// Wallpaper colors -> a Marathon-style channel: one loud main color, one accent, a near-black
// background tinted toward the main hue, paper ink. Input: swatches from Quickshell's ColorQuantizer
// ({r, g, b} in 0..1). Pure, so it is unit-tested; the shell falls back to the chosen channel
// when nothing usable comes out.

var PAPER = "#F2F2EE";

function hsl(c) {
    var r = c.r, g = c.g, b = c.b;
    var max = Math.max(r, g, b), min = Math.min(r, g, b), l = (max + min) / 2, d = max - min;
    if (d === 0) return { h: 0, s: 0, l: l };
    var s = d / (1 - Math.abs(2 * l - 1));
    var h = max === r ? ((g - b) / d) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
    h *= 60; if (h < 0) h += 360;
    return { h: h, s: s, l: l };
}

function hex(h, s, l) {
    var c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs((h / 60) % 2 - 1)), m = l - c / 2;
    var rgb = h < 60 ? [c, x, 0] : h < 120 ? [x, c, 0] : h < 180 ? [0, c, x] : h < 240 ? [0, x, c] : h < 300 ? [x, 0, c] : [c, 0, x];
    return "#" + rgb.map(function (v) { var n = Math.round((v + m) * 255); return (n < 16 ? "0" : "") + n.toString(16).toUpperCase(); }).join("");
}

function hueGap(a, b) { var d = Math.abs(a - b) % 360; return d > 180 ? 360 - d : d; }

// vivid, mid-light colors score highest; greys and near-black/white score 0
function score(x) { return x.s < 0.2 || x.l < 0.12 || x.l > 0.9 ? 0 : x.s * (1 - Math.abs(x.l - 0.5) * 1.4); }

// Pushed toward the flat, loud look: saturated, mid lightness.
function loud(x) { return hex(x.h, Math.max(x.s, 0.75), Math.min(0.62, Math.max(0.5, x.l))); }

// Each swatch stands for an equal share of the image, so the hue most swatches lean to is the
// image's color, even when it is dark (a deep-blue space scene is blue, not its small cyan glow).
function tinted(x) { return x.s >= 0.3 && x.l >= 0.03 && x.l <= 0.9; }
function weight(all, h) { return all.reduce(function (n, y) { return n + (tinted(y) && hueGap(y.h, h) <= 25 ? y.s : 0); }, 0); }

// swatches -> { bg, main, accent, ink } or null when the image has no usable color
function fromSwatches(swatches) {
    if (!swatches || !swatches.length) return null;
    var all = [], c = [];
    for (var i = 0; i < swatches.length; i++) {
        var s = swatches[i];
        if (!s || typeof s.r !== "number" || typeof s.g !== "number" || typeof s.b !== "number") continue;
        var x = hsl(s);
        x.score = score(x);
        all.push(x);
        if (x.score > 0) c.push(x);
    }
    if (!c.length) return null;
    c.sort(function (a, b) { return b.score - a.score; });
    // the main color comes from the heaviest hue; within it, the most vivid swatch
    var best = null, bestW = -1;
    all.forEach(function (x) { if (!tinted(x)) return; var w = weight(all, x.h); if (w > bestW) { bestW = w; best = x; } });
    var main = c[0];
    if (best && weight(all, best.h) > weight(all, c[0].h)) {
        // keep that hue; take lightness and saturation from its most vivid swatch
        var family = all.filter(function (y) { return tinted(y) && hueGap(y.h, best.h) <= 25; });
        family.sort(function (a, b) { return b.score - a.score || b.s - a.s; });
        main = { h: best.h, s: family[0].s, l: family[0].l, score: family[0].score };
    }
    var acc = null;
    for (var j = 1; j < c.length; j++) if (hueGap(c[j].h, main.h) >= 40 && c[j].score >= 0.15) { acc = c[j]; break; }   // a washed-out tint makes a poor accent
    return {
        bg: hex(main.h, 0.35, 0.04),
        main: loud(main),
        accent: acc ? loud(acc) : PAPER,
        ink: PAPER
    };
}

// a steady loud color for an app, from its id, kept away from the main color's own hue
function appTone(appId, main) {
    var s = String(appId || "?"), h = 7;
    for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 9973;
    var m = main && typeof main === "object" ? hsl(main).h : 0;
    return hex((m + 40 + h * 137 % 280) % 360, 0.85, 0.58);
}

var HEX_RE = /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/;
function isColor(v) { return typeof v === "string" && HEX_RE.test(v); }
