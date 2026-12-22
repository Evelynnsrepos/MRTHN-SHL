.pragma library
// Keybinds: the shell can't grab global keys on Wayland, so it writes a niri config fragment
// (binds.kdl) that niri includes and live-reloads. binds.json holds the user's choices.
// Everything that reaches the KDL file is validated here: action ids are fixed, chords match a
// strict pattern, strings are escaped. Nothing from the user becomes a command.

var VERSION = 1;

// Defaults avoid every key in Evelynn's niri config (Mod+O stays niri's own overview,
// Mod+Shift+S stays niri's freeze screenshot, Mod+V/Mod+Shift+V/Mod+Shift+P/Mod+Shift+L are taken).
var ACTIONS = [
    { id: "launcher",      label: "Launcher",              args: ["launcher"],                 def: "Mod+D" },
    { id: "overview",      label: "Overview",              args: ["overview"],                 def: "Mod+A" },
    { id: "dashboard",     label: "Dashboard",             args: ["dashboard"],                def: "Mod+S" },
    // takes Alt+Tab from niri's own switcher in the Marathon session; Mod+Tab stays niri's
    { id: "switcher",      label: "Window switcher",       args: ["switcher", "next"],         def: "Alt+Tab" },
    { id: "switcherBack",  label: "Window switcher back",  args: ["switcher", "prev"],         def: "Alt+Shift+Tab" },
    { id: "notifications", label: "Message history",       args: ["notifications", "toggle"],  def: "Mod+N" },
    { id: "dnd",           label: "Do not disturb",        args: ["notifications", "dnd"],     def: "Mod+Shift+N" },
    { id: "clipboard",     label: "Clipboard history",     args: ["clipboard"],                def: "Mod+Ctrl+V" },
    { id: "screenshot",    label: "Screenshot area",       args: ["screenshot"],               def: "Mod+Ctrl+S" },
    { id: "power",         label: "Power menu",            args: ["power"],                    def: "Mod+X" },
    { id: "lock",          label: "Lock",                  args: ["lock"],                     def: "Mod+Alt+L" },
    { id: "keybinds",      label: "Keybind editor",        args: ["keybinds"],                 def: "Mod+F2" },
    // overrides niri's Mod+H (focus-column-left) in the Marathon session only; Mod+Left still does that
    { id: "keymap",        label: "Hotkey hint",           args: ["keybinds"],                 def: "Mod+H" },
    { id: "settings",      label: "Settings",              args: ["settings"],                 def: "Mod+F3" },
    { id: "privacy",       label: "Privacy mode on/off",   args: ["privacy", "toggle"],        def: "" },
    { id: "signal",        label: "Privacy whitelist",     args: ["signal"],                   def: "" },
    { id: "volumeUp",      label: "Volume up",             args: ["volume", "up"],             def: "" },
    { id: "volumeDown",    label: "Volume down",           args: ["volume", "down"],           def: "" },
    { id: "mute",          label: "Mute",                  args: ["volume", "mute"],           def: "" },
    { id: "micMute",       label: "Mute microphone",       args: ["volume", "mic"],            def: "Mod+Shift+M" },
    { id: "oni",           label: "ONI",                   args: ["oni"],                      def: "Mod+F1" },
    { id: "mixer",         label: "Audio mixer",           args: ["mixer"],                    def: "Mod+F4" },
    { id: "links",         label: "Bluetooth + VPN",       args: ["links"],                    def: "Mod+F5" },
    { id: "optics",        label: "Display + idle",        args: ["optics"],                   def: "Mod+F6" },
    { id: "record",        label: "Record screen",         args: ["record"],                   def: "Mod+Ctrl+R" },
    { id: "replay",        label: "Save replay",           args: ["replay"],                   def: "Mod+Ctrl+Shift+R" },
    // unbound by default: the niri config binds Mod+Shift+R / Mod+Alt+R to r4u in every session
    { id: "read4uSel",     label: "Read selection aloud",  args: ["read4u", "sel"],            def: "" },
    { id: "read4uClip",    label: "Read clipboard aloud",  args: ["read4u", "clip"],           def: "" },
    { id: "read4uLook",    label: "Hover to read",         args: ["read4u", "look"],           def: "" },
    { id: "read4uStop",    label: "Stop reading",          args: ["read4u", "stop"],           def: "" },
    { id: "read4uBox",     label: "Draw a box to read",    args: ["read4u", "box"],            def: "" },
    { id: "read4uNext",    label: "Read next sentence",    args: ["read4u", "next"],           def: "" },
    { id: "read4uBack",    label: "Read sentence again",   args: ["read4u", "back"],           def: "" },
    { id: "read4uFaster",  label: "Read faster",           args: ["read4u", "speed +"],        def: "" },
    { id: "read4uSlower",  label: "Read slower",           args: ["read4u", "speed -"],        def: "" },
    { id: "read4uAdd",     label: "Read selection next",   args: ["read4u", "add sel"],        def: "" },
    { id: "read4uSkip",    label: "Skip to next in queue", args: ["read4u", "queue next"],     def: "" },
    { id: "read4uCaption", label: "Show reading caption",  args: ["read4u", "caption"],        def: "" },
    { id: "nightLight",    label: "Night light",           args: ["night", "toggle"],          def: "" },
    { id: "keepAwake",     label: "Keep awake",            args: ["idle", "wake"],             def: "" },
    { id: "brightUp",      label: "Brightness up",         args: ["brightness", "up", ""],        def: "" },
    { id: "brightDown",    label: "Brightness down",       args: ["brightness", "down", ""],      def: "" }
];

var MODIFIERS = ["Mod", "Super", "Ctrl", "Alt", "Shift"];
var MOD_ORDER = { Mod: 0, Super: 1, Ctrl: 2, Alt: 3, Shift: 4 };
var KEY_RE = /^[A-Za-z0-9_]{1,32}$/;
// keys that may be bound without a modifier; anything else bare would eat normal typing everywhere
var BARE_OK = /^(F[0-9]{1,2}|Print|Pause|Scroll_Lock|XF86[A-Za-z0-9_]+)$/;

function actionById(id) {
    for (var i = 0; i < ACTIONS.length; i++) if (ACTIONS[i].id === id) return ACTIONS[i];
    return null;
}

// "" (unbound) or a normalized chord like "Mod+Ctrl+V"; null when invalid.
function normalize(chord) {
    if (chord === "") return "";
    if (typeof chord !== "string" || chord.length > 80) return null;
    var parts = chord.split("+");
    var key = parts.pop();
    if (!KEY_RE.test(key)) return null;
    var mods = [];
    for (var i = 0; i < parts.length; i++) {
        var m = parts[i];
        if (m === "Control") m = "Ctrl";
        if (MODIFIERS.indexOf(m) < 0 || mods.indexOf(m) >= 0) return null;
        mods.push(m);
    }
    // Shift alone is still typing (Shift+D is "D")
    if (mods.filter(function (x) { return x !== "Shift"; }).length === 0 && !BARE_OK.test(key)) return null;
    mods.sort(function (a, b) { return MOD_ORDER[a] - MOD_ORDER[b]; });
    if (key.length === 1) key = key.toUpperCase();
    return mods.concat([key]).join("+");
}

function defaults() {
    var m = {};
    ACTIONS.forEach(function (a) { m[a.id] = a.def; });
    return m;
}

// binds.json text -> { binds, warnings }. Unknown actions and bad chords fall back to defaults.
function parse(text) {
    var b = defaults(), warnings = [];
    if (!text || !text.trim()) return { binds: b, warnings: warnings };
    var raw;
    try { raw = JSON.parse(text); } catch (e) { return { binds: b, warnings: ["binds.json is not valid JSON, using defaults"] }; }
    var src = raw && typeof raw === "object" && raw.binds && typeof raw.binds === "object" ? raw.binds : null;
    if (!src) return { binds: b, warnings: ["binds.json has no binds object, using defaults"] };
    Object.keys(src).forEach(function (id) {
        if (!actionById(id)) { warnings.push("unknown action '" + String(id).slice(0, 32) + "' ignored"); return; }
        var n = normalize(src[id]);
        if (n === null) warnings.push("bad chord for " + id + ", using " + (b[id] || "nothing"));
        else b[id] = n;
    });
    return { binds: b, warnings: warnings };
}

function serialize(binds) {
    var out = {};
    ACTIONS.forEach(function (a) { out[a.id] = binds[a.id] || ""; });
    return JSON.stringify({ version: VERSION, binds: out }, null, 2) + "\n";
}

// chord -> [action ids] for chords used more than once
function conflicts(binds) {
    var seen = {}, out = {};
    ACTIONS.forEach(function (a) {
        var c = binds[a.id];
        if (!c) return;
        var k = c.toLowerCase();
        (seen[k] = seen[k] || []).push(a.id);
    });
    Object.keys(seen).forEach(function (k) { if (seen[k].length > 1) seen[k].forEach(function (id) { out[id] = true; }); });
    return out;
}

function kdlString(s) {
    return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/[\u0000-\u001f]/g, "") + '"';
}

// cli: the command that reaches this shell's IPC, e.g. "/nix/store/…/bin/mrthn-shl".
function toKdl(binds, cli) {
    var lines = ["// Written by MRTHN-SHL's keybind editor. Edit binds in the shell (or binds.json), not here.", "binds {"];
    ACTIONS.forEach(function (a) {
        var c = normalize(binds[a.id] || "");
        if (!c) return;
        var argv = [cli, "ipc"].concat(a.args).map(kdlString).join(" ");
        lines.push("    " + c + " hotkey-overlay-title=" + kdlString("MRTHN: " + a.label) + " { spawn " + argv + "; }");
    });
    lines.push("}");
    return lines.join("\n") + "\n";
}

// Qt key event -> key name niri understands, or "" when the key can't be bound.
var NAMED = {
    16777220: "Return", 16777221: "KP_Enter", 16777216: "Escape", 16777217: "Tab", 32: "space",
    16777219: "BackSpace", 16777223: "Delete", 16777222: "Insert", 16777232: "Home", 16777233: "End",
    16777238: "Page_Up", 16777239: "Page_Down", 16777234: "Left", 16777235: "Up", 16777236: "Right", 16777237: "Down",
    16777225: "Print", 44: "Comma", 46: "Period", 45: "Minus", 43: "Plus", 47: "Slash", 59: "Semicolon",
    39: "Apostrophe", 91: "BracketLeft", 93: "BracketRight", 92: "Backslash", 61: "Equal", 96: "Grave"
};
// shifted digits on US and German layouts give symbols; niri binds use the digit
var SHIFTED = { "!": "1", "@": "2", "\"": "2", "#": "3", "§": "3", "$": "4", "%": "5", "^": "6", "&": "6", "/": "7", "*": "8", "(": "8", ")": "9", "=": "0" };
var MODIFIER_KEYS = [16777248, 16777249, 16777250, 16777251, 16777299, 16777252, 16781571];

function keyName(qtKey, text) {
    if (MODIFIER_KEYS.indexOf(qtKey) >= 0) return "";
    if (qtKey >= 65 && qtKey <= 90) return String.fromCharCode(qtKey);          // A-Z
    if (qtKey >= 48 && qtKey <= 57) return String.fromCharCode(qtKey);          // 0-9
    if (qtKey >= 16777264 && qtKey <= 16777287) return "F" + (qtKey - 16777264 + 1);
    if (NAMED[qtKey]) return NAMED[qtKey];
    if (text && SHIFTED[text]) return SHIFTED[text];
    return "";
}

// Qt modifier flags -> chord prefix list
function modsFrom(flags) {
    var m = [];
    if (flags & 0x10000000) m.push("Mod");      // Qt.MetaModifier = Super
    if (flags & 0x04000000) m.push("Ctrl");
    if (flags & 0x08000000) m.push("Alt");
    if (flags & 0x02000000) m.push("Shift");
    return m;
}
