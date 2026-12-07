.pragma library
// Config validation: the file is user data, never code. Anything unknown or wrong falls back to defaults.

var VERSION = 1;
var CHANNELS = ["RED", "LIME", "UPLINK", "SIGNAL", "VOX", "NEURO"];
var INTENSITIES = ["full", "calm", "off"];
var SOURCES = ["channel", "wallpaper"];
var COLOR_KEYS = ["bg", "main", "accent", "ink", "alarm"];
var HEX_RE = /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/;

function validPath(p) { return typeof p === "string" && p.length > 0 && p.length <= 4096 && !/[\0\n]/.test(p); }

function defaults() {
    return { version: VERSION, channel: "LIME", intensity: "full", clipboard: false, terminal: "",
             colors: { source: "channel", wallpaper: "", bg: "", main: "", accent: "", ink: "", alarm: "" } };
}

// Returns { config, warnings }. Never throws.
function validate(raw) {
    var d = defaults();
    var warnings = [];
    if (raw === null || raw === undefined) return { config: d, warnings: warnings };
    if (typeof raw !== "object" || Array.isArray(raw)) {
        return { config: d, warnings: ["config is not a JSON object, using defaults"] };
    }
    var c = d;
    if (raw.version !== undefined && raw.version !== VERSION) warnings.push("config version " + raw.version + " is not " + VERSION + ", reading what matches");
    if (raw.channel !== undefined) {
        if (CHANNELS.indexOf(raw.channel) >= 0) c.channel = raw.channel;
        else warnings.push("unknown channel '" + String(raw.channel).slice(0, 32) + "', using " + d.channel);
    }
    if (raw.intensity !== undefined) {
        if (INTENSITIES.indexOf(raw.intensity) >= 0) c.intensity = raw.intensity;
        else warnings.push("unknown intensity '" + String(raw.intensity).slice(0, 32) + "', using " + d.intensity);
    }
    // Clipboard history is opt-in (privacy): only a real boolean true turns it on.
    if (raw.clipboard !== undefined) {
        if (typeof raw.clipboard === "boolean") c.clipboard = raw.clipboard;
        else warnings.push("clipboard must be true or false, keeping it off");
    }
    // Terminal for Terminal=true apps: a program name or path, passed as one argv entry (never shell code).
    if (raw.terminal !== undefined) {
        if (typeof raw.terminal === "string" && raw.terminal.length <= 200 && !/[\0\n]/.test(raw.terminal)) c.terminal = raw.terminal.trim();
        else warnings.push("terminal must be a program name or path, detecting one instead");
    }
    // Colors: the channel by default; "wallpaper" picks them from an image; any of the five can be pinned.
    if (raw.colors !== undefined) {
        var rc = raw.colors;
        if (!rc || typeof rc !== "object" || Array.isArray(rc)) warnings.push("colors must be an object, using the channel");
        else {
            if (rc.source !== undefined) {
                if (SOURCES.indexOf(rc.source) >= 0) c.colors.source = rc.source;
                else warnings.push("colors.source must be channel or wallpaper");
            }
            if (rc.wallpaper !== undefined) {
                if (validPath(rc.wallpaper)) c.colors.wallpaper = rc.wallpaper.trim();
                else warnings.push("colors.wallpaper must be an image path");
            }
            COLOR_KEYS.forEach(function (k) {
                if (rc[k] === undefined || rc[k] === "") return;
                if (typeof rc[k] === "string" && HEX_RE.test(rc[k])) c.colors[k] = rc[k];
                else warnings.push("colors." + k + " must look like #RRGGBB or #AARRGGBB");
            });
        }
    }
    return { config: c, warnings: warnings };
}

function parse(text) {
    if (!text || !text.trim()) return validate(null);
    var raw;
    try { raw = JSON.parse(text); } catch (err) {
        var r = validate(null);
        r.warnings.push("config.json is not valid JSON, using defaults");
        return r;
    }
    return validate(raw);
}
