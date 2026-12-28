.pragma library
.import "layout.js" as LayoutJs
.import "features.js" as FeaturesJs
// Config validation: the file is user data, never code. Anything unknown or wrong falls back to defaults.

var VERSION = 1;
var CHANNELS = ["RED", "LIME", "UPLINK", "SIGNAL", "VOX", "NEURO", "CYBERACME", "NUCALORIC", "TRAXUS", "MIDA", "ARACHNE", "SEKIGUCHI"];
var INTENSITIES = ["full", "calm", "off"];
var SOURCES = ["channel", "wallpaper"];
var COLOR_KEYS = ["bg", "main", "accent", "ink", "alarm"];
var HEX_RE = /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/;

function validPath(p) { return typeof p === "string" && p.length > 0 && p.length <= 4096 && !/[\0\n]/.test(p); }

function defaults() {
    var f = FeaturesJs.defaults();
    return { version: VERSION, channel: "LIME", intensity: "full", clipboard: false, terminal: "",
             background: true, appTheme: false, calendar: false, wallpaperDir: "~/Pictures/Wallpapers",
             colors: { source: "channel", wallpaper: "", bg: "", main: "", accent: "", ink: "", alarm: "" },
             layout: LayoutJs.layoutDefaults(), timings: LayoutJs.timingDefaults(), screens: LayoutJs.screenDefaults(),
             wallpaper: f.wallpaper, idle: f.idle, nightLight: f.nightLight, brightness: f.brightness, gameMode: f.gameMode, audio: f.audio, media: f.media,
             bluetooth: f.bluetooth, record: f.record, weather: f.weather, oni: f.oni, launcher: f.launcher, dashboard: f.dashboard, settingsPanel: f.settingsPanel, read4u: f.read4u, notifs: f.notifs };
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
    // The shell draws colors.wallpaper as the desktop background only when asked (another tool may own it).
    if (raw.background !== undefined) {
        if (typeof raw.background === "boolean") c.background = raw.background;
        else warnings.push("background must be true or false, leaving it off");
    }
    // Theming other apps (GTK, Qt/KDE, Steam, terminals) writes into their config files, so it is opt-in.
    if (raw.appTheme !== undefined) {
        if (typeof raw.appTheme === "boolean") c.appTheme = raw.appTheme;
        else warnings.push("appTheme must be true or false, leaving it off");
    }
    // Calendar events (read from evolution-data-server) are opt-in.
    if (raw.calendar !== undefined) {
        if (typeof raw.calendar === "boolean") c.calendar = raw.calendar;
        else warnings.push("calendar must be true or false, leaving it off");
    }
    if (raw.wallpaperDir !== undefined && raw.wallpaperDir !== "") {
        if (validPath(raw.wallpaperDir)) c.wallpaperDir = raw.wallpaperDir.trim();
        else warnings.push("wallpaperDir must be a folder path");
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
            if (rc.wallpaper !== undefined && rc.wallpaper !== "") {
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
    // Layout (edges, widgets, sidebar, dock), timings and per-screen options: layout.js
    var warn = function (m) { warnings.push(m); };
    c.layout = LayoutJs.validateLayout(raw.layout, warn);
    c.timings = LayoutJs.validateTimings(raw.timings, warn);
    c.screens = LayoutJs.validateScreens(raw.screens, warn);
    // idle, night light, brightness, game mode, audio, Bluetooth, capture, weather, ONI, launcher, notifications
    FeaturesJs.validateInto(c, raw, warn);
    return { config: c, warnings: warnings };
}

// The settings screen writes the file: current config + changes, validated again, so the
// screen can never write something the shell would refuse to read.
function withChanges(config, changes) {
    var raw = JSON.parse(JSON.stringify(config || defaults()));
    Object.keys(changes || {}).forEach(function (k) {
        if (k === "colors") Object.keys(changes.colors).forEach(function (ck) { raw.colors[ck] = changes.colors[ck]; });
        else if (FeaturesJs.SCHEMA[k]) Object.keys(changes[k]).forEach(function (fk) { raw[k][fk] = changes[k][fk]; });
        else raw[k] = changes[k];
    });
    return validate(raw);
}
function serialize(config) { return JSON.stringify(config, null, 2) + "\n"; }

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
