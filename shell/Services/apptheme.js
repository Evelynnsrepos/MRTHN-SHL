.pragma library
// App theming: the shell's five colors -> a Material-style token set (the names matugen and Noctalia use,
// so their templates and the Steam Material-Theme read it), plus the text edits that hook each app up.
// Pure functions only; AppTheme.qml does the file reading and writing.

var BLACK = "#000000", WHITE = "#FFFFFF";

function rgb(h) {
    var s = String(h).replace("#", "");
    if (s.length === 8) s = s.slice(2);          // Qt's #AARRGGBB: alpha first
    var n = parseInt(s, 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}
function toHex(c) { return "#" + c.map(function (v) { var n = Math.max(0, Math.min(255, Math.round(v))); return (n < 16 ? "0" : "") + n.toString(16).toUpperCase(); }).join(""); }
function mix(a, b, t) { var x = rgb(a), y = rgb(b); return toHex([0, 1, 2].map(function (i) { return x[i] + (y[i] - x[i]) * t; })); }
function lum(h) {
    var c = rgb(h).map(function (v) { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); });
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}
function contrast(a, b) { var x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
// text on a filled color: whichever of black/white reads better
function onColor(h) { return contrast(h, BLACK) >= contrast(h, WHITE) ? BLACK : WHITE; }
// a color used as text or a highlight on the background must stay readable: pull it toward the ink until it is
function readable(c, bg, ink) {
    for (var t = 0; t <= 1.0001; t += 0.1) { var m = mix(c, ink, t); if (contrast(m, bg) >= 3) return m; }
    return ink;
}
function hueShift(h, deg) {
    var c = rgb(h).map(function (v) { return v / 255; });
    var max = Math.max.apply(null, c), min = Math.min.apply(null, c), l = (max + min) / 2, d = max - min;
    if (d === 0) return h;
    var s = d / (1 - Math.abs(2 * l - 1));
    var hue = max === c[0] ? ((c[1] - c[2]) / d) % 6 : max === c[1] ? (c[2] - c[0]) / d + 2 : (c[0] - c[1]) / d + 4;
    hue = ((hue * 60 + deg) % 360 + 360) % 360;
    var C = (1 - Math.abs(2 * l - 1)) * s, X = C * (1 - Math.abs((hue / 60) % 2 - 1)), m = l - C / 2;
    var p = hue < 60 ? [C, X, 0] : hue < 120 ? [X, C, 0] : hue < 180 ? [0, C, X] : hue < 240 ? [0, X, C] : hue < 300 ? [X, 0, C] : [C, 0, X];
    return toHex(p.map(function (v) { return (v + m) * 255; }));
}

// Red, green and yellow keep their meaning whatever the palette, so diffs and errors still read. Blue, magenta
// and cyan are what prompts, fish and eza use as plain accents, so those follow the shell's colors (tokens()).
var ANSI = { red: "#FF2A1F", green: "#3CF05A", yellow: "#F2EA10" };

// { bg, main, accent, ink, alarm } -> { dark, tokens: { name: "#RRGGBB" } }
function tokens(c) {
    var bg = toHex(rgb(c.bg)), ink = toHex(rgb(c.ink));
    var dark = lum(bg) < lum(ink);
    var deep = dark ? BLACK : WHITE;                    // further from the ink than the background
    var s = function (t) { return mix(bg, ink, t); };    // a surface step toward the ink
    var primary = readable(toHex(rgb(c.main)), bg, ink);
    var secondary = readable(toHex(rgb(c.accent)), bg, ink);
    var tertiary = readable(hueShift(primary, 45), bg, ink);
    var error = readable(toHex(rgb(c.alarm)), bg, ink);
    var t = {
        background: bg, on_background: ink, surface: bg, on_surface: ink,
        surface_dim: mix(bg, deep, 0.3), surface_bright: s(0.16),
        surface_container_lowest: mix(bg, deep, 0.5), surface_container_low: s(0.03), surface_container: s(0.06),
        surface_container_high: s(0.09), surface_container_highest: s(0.12),
        surface_variant: s(0.10), on_surface_variant: mix(ink, bg, 0.3),
        outline: s(0.4), outline_variant: s(0.25), shadow: BLACK, scrim: BLACK,
        inverse_surface: ink, inverse_on_surface: bg, inverse_primary: mix(primary, bg, 0.4),
        surface_tint: primary, source_color: primary
    };
    [["primary", primary], ["secondary", secondary], ["tertiary", tertiary]].forEach(function (p) {
        var n = p[0], v = p[1];
        t[n] = v; t["on_" + n] = onColor(v);
        t[n + "_container"] = mix(v, bg, 0.65); t["on_" + n + "_container"] = mix(v, ink, 0.75);
        t[n + "_fixed"] = mix(v, WHITE, 0.5); t[n + "_fixed_dim"] = mix(v, WHITE, 0.25);
        t["on_" + n + "_fixed"] = mix(v, BLACK, 0.8); t["on_" + n + "_fixed_variant"] = mix(v, BLACK, 0.65);
    });
    t.error = error; t.on_error = onColor(error);
    t.error_container = mix(error, bg, 0.65); t.on_error_container = mix(error, ink, 0.75);
    t.hover = tertiary; t.on_hover = t.on_tertiary;     // Steam Material-Theme's extra pair
    t.terminal_background = bg; t.terminal_foreground = ink; t.terminal_cursor = primary; t.terminal_cursor_text = onColor(primary);
    t.terminal_selection_bg = mix(primary, bg, 0.6); t.terminal_selection_fg = ink;
    t.terminal_normal_black = s(0.12); t.terminal_bright_black = s(0.4);
    t.terminal_normal_white = mix(ink, bg, 0.2); t.terminal_bright_white = ink;
    var ansi = { blue: primary, magenta: tertiary, cyan: secondary };
    Object.keys(ANSI).forEach(function (k) { ansi[k] = dark ? ANSI[k] : mix(ANSI[k], BLACK, 0.45); });
    Object.keys(ansi).forEach(function (k) {
        var v = ansi[k];
        t["terminal_normal_" + k] = readable(v, bg, ink);
        t["terminal_bright_" + k] = readable(mix(v, dark ? WHITE : BLACK, 0.25), bg, ink);
    });
    return { dark: dark, tokens: t };
}

function fmt(h, f) {
    if (f === "hex") return h;
    if (f === "hex_stripped") return h.slice(1);
    var c = rgb(h);
    return f === "rgb" ? "rgb(" + c.join(", ") + ")" : c.join(",");   // rgb_csv
}

// The subset of matugen's syntax the bundled templates use. Throws on a name it does not know,
// so a broken template fails the tests instead of writing half a theme.
function render(tpl, t) {
    return tpl.replace(/\{\{\s*colors\.([a-z_]+)\.default\.(hex_stripped|hex|rgb_csv|rgb)\s*\}\}/g, function (m, name, f) {
        if (!t[name]) throw new Error("unknown color " + name);
        return fmt(t[name], f);
    });
}

// Steam (Millennium's Material-Theme) reads every token as --md-sys-color-<name>
function steamCss(t) {
    var out = [':root {', '    --theme-color: "Matugen";', '    --hue-rotate: 220deg;'];
    Object.keys(t).sort().forEach(function (k) {
        out.push("    --md-sys-color-" + k.replace(/_/g, "-") + ": " + fmt(t[k], "rgb") + ";");
    });
    return out.join("\n") + "\n}\n";
}

// Spotify (Spicetify): one [mrthn] scheme; each key becomes --spice-<key> for Spotify and for our user.css.
// button-text and tab-active-text are our own keys: what reads on the button and tab-active colors.
function spicetifyIni(t) {
    var k = [["text", t.on_surface], ["subtext", t.on_surface_variant], ["main", t.background], ["main-elevated", t.surface_container],
             ["highlight", t.surface_container_high], ["highlight-elevated", t.outline_variant], ["sidebar", t.background],
             ["player", t.surface_container], ["card", t.surface_container], ["shadow", "#000000"], ["selected-row", t.on_surface_variant],
             ["button", t.primary], ["button-active", t.primary], ["button-disabled", t.outline_variant], ["button-text", t.on_primary],
             ["tab-active", t.secondary], ["tab-active-text", t.on_secondary], ["notification", t.secondary],
             ["notification-error", t.error], ["misc", t.tertiary]];
    return ["; " + HEAD, "[mrthn]"].concat(k.map(function (p) { return p[0] + " = " + fmt(p[1], "hex_stripped"); })).join("\n") + "\n";
}

// Noctalia v5's config.toml -> its user templates: [{ input, output, hook }], "~/" expanded against `home`.
// Reads only [theme.templates.user.<name>] tables and their plain "..." string values.
function noctaliaTemplates(text, home) {
    var out = [], cur = null;
    var path = function (v) { return v.indexOf("~/") === 0 ? home + v.slice(1) : v; };
    (text || "").split("\n").forEach(function (l) {
        var sec = /^\s*\[([^\]]+)\]\s*(#.*)?$/.exec(l);
        if (sec) { cur = /^theme\.templates\.user\.[\w-]+$/.test(sec[1].trim()) ? {} : null; if (cur) out.push(cur); return; }
        var kv = cur && /^\s*(input_path|output_path|post_hook)\s*=\s*"((?:[^"\\]|\\.)*)"\s*(#.*)?$/.exec(l);
        if (kv) cur[{ input_path: "input", output_path: "output", post_hook: "hook" }[kv[1]]] = kv[1] === "post_hook" ? kv[2] : path(kv[2]);
    });
    return out.filter(function (t) { return t.input && t.output && t.output.charAt(0) === "/"; });
}

function ansiLines(t, sep, keyN, keyB, strip) {
    var order = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"], out = [];
    order.forEach(function (k, i) { out.push(keyN(i) + sep + fmt(t["terminal_normal_" + k], strip ? "hex_stripped" : "hex")); });
    order.forEach(function (k, i) { out.push(keyB(i) + sep + fmt(t["terminal_bright_" + k], strip ? "hex_stripped" : "hex")); });
    return out;
}
var HEAD = "Generated by mrthn-shl from the shell's colors. Edits are overwritten; turn appTheme off in config.json to keep your own.";
function foot(t) {
    return ["# " + HEAD, "[colors-dark]", "background=" + fmt(t.terminal_background, "hex_stripped"), "foreground=" + fmt(t.terminal_foreground, "hex_stripped"),
            "cursor=" + fmt(t.terminal_cursor_text, "hex_stripped") + " " + fmt(t.terminal_cursor, "hex_stripped"),
            "selection-background=" + fmt(t.terminal_selection_bg, "hex_stripped"), "selection-foreground=" + fmt(t.terminal_selection_fg, "hex_stripped")]
        .concat(ansiLines(t, "=", function (i) { return "regular" + i; }, function (i) { return "bright" + i; }, true)).join("\n") + "\n";
}
function kitty(t) {
    return ["# " + HEAD, "background " + t.terminal_background, "foreground " + t.terminal_foreground, "cursor " + t.terminal_cursor,
            "cursor_text_color " + t.terminal_cursor_text, "selection_background " + t.terminal_selection_bg, "selection_foreground " + t.terminal_selection_fg,
            "active_border_color " + t.primary, "inactive_border_color " + t.outline, "active_tab_background " + t.primary, "active_tab_foreground " + t.on_primary,
            "inactive_tab_background " + t.surface_container, "inactive_tab_foreground " + t.on_surface_variant]
        .concat(ansiLines(t, " ", function (i) { return "color" + i; }, function (i) { return "color" + (i + 8); }, false)).join("\n") + "\n";
}
function ghostty(t) {
    return ["# " + HEAD, "background = " + t.terminal_background, "foreground = " + t.terminal_foreground, "cursor-color = " + t.terminal_cursor,
            "cursor-text = " + t.terminal_cursor_text, "selection-background = " + t.terminal_selection_bg, "selection-foreground = " + t.terminal_selection_fg]
        .concat(ansiLines(t, "", function (i) { return "palette = " + i + "="; }, function (i) { return "palette = " + (i + 8) + "="; }, false)).join("\n") + "\n";
}

// ---- hooking apps up: text edits on the user's own config files. Each returns the new text, or
// null when the file already has what it needs (so nothing is written). ----

// append a line unless a line equal to it (ignoring surrounding space) is already there
function ensureLine(text, line) {
    var lines = (text || "").split("\n");
    for (var i = 0; i < lines.length; i++) if (lines[i].trim() === line) return null;
    var body = (text || "").replace(/\s+$/, "");
    return (body ? body + "\n\n" : "") + line + "\n";
}

// foot: `include=` is a [main] option and later lines win, so ours goes right after the last include
// (Noctalia's, if there is one), or first in the file (before any section, which is [main]).
// `re` (optional) picks the lines ours goes after instead of include=; CSS passes @import.
function ensureFootInclude(text, line, re) {
    var lines = (text || "").split("\n"), last = -1;
    for (var i = 0; i < lines.length; i++) {
        if (lines[i].trim() === line) return null;
        if ((re || /^\s*include\s*=/).test(lines[i])) last = i;
    }
    if (last >= 0) lines.splice(last + 1, 0, line);
    else if (!text || !text.trim()) return line + "\n";
    else lines.unshift(line);
    return lines.join("\n");
}

// INI merge for kdeglobals / qt6ct.conf: set each key of `sets` ({ section: { key: value } }) in place,
// keep every other line (comments, order, unknown keys) as it was; add missing sections at the end.
function iniMerge(text, sets) {
    var todo = {}, out = [], section = null, changed = false;
    Object.keys(sets).forEach(function (s) { todo[s] = Object.assign({}, sets[s]); });
    // add the keys this section still lacks, above its trailing blank lines
    function close() {
        if (section === null || !todo[section]) return;
        var keys = Object.keys(todo[section]), tail = [];
        while (out.length && out[out.length - 1].trim() === "") tail.unshift(out.pop());
        keys.forEach(function (k) { out.push(k + "=" + todo[section][k]); changed = true; });
        out = out.concat(tail);
        delete todo[section];
    }
    (text || "").split("\n").forEach(function (l) {
        var m = /^\s*\[([^\]]+)\]\s*$/.exec(l);
        if (m) { close(); section = m[1]; out.push(l); return; }
        var kv = /^([^=#;\s][^=]*?)\s*=(.*)$/.exec(l);
        if (section !== null && kv && todo[section] && Object.prototype.hasOwnProperty.call(todo[section], kv[1])) {
            var want = String(todo[section][kv[1]]);
            if (kv[2] !== want) { out.push(kv[1] + "=" + want); changed = true; } else out.push(l);
            delete todo[section][kv[1]];
            return;
        }
        out.push(l);
    });
    close();
    Object.keys(todo).forEach(function (s) {
        var keys = Object.keys(todo[s]);
        if (!keys.length) return;
        while (out.length && out[out.length - 1].trim() === "") out.pop();
        if (out.length) out.push("");
        out.push("[" + s + "]");
        keys.forEach(function (k) { out.push(k + "=" + todo[s][k]); });
        changed = true;
    });
    if (!changed) return null;
    while (out.length && out[out.length - 1] === "") out.pop();
    return out.join("\n") + "\n";
}

// a rendered .colors file -> the same { section: { key: value } } shape iniMerge takes
function iniParse(text) {
    var r = {}, section = null;
    (text || "").split("\n").forEach(function (l) {
        var m = /^\s*\[([^\]]+)\]\s*$/.exec(l);
        if (m) { section = m[1]; r[section] = r[section] || {}; return; }
        var kv = /^([^=#;\s][^=]*?)\s*=(.*)$/.exec(l);
        if (section !== null && kv) r[section][kv[1]] = kv[2];
    });
    return r;
}
