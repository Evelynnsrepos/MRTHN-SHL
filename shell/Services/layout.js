.pragma library
// Layout, timings and per-screen options from config.json. Like config.js: the file is user data,
// never code; anything unknown or out of range is dropped with a warning and the default stays.

var EDGES = ["top", "bottom", "left", "right"];
var STYLES = ["none", "band", "bar", "floating", "islands"];
var AUTOHIDE = ["off", "hover"];
var SIDEBAR_MODES = ["off", "pinned", "slide"];
var DOCK_MODES = ["off", "always", "autohide"];
// dock looks: the cell drawn behind each icon, the running marker, where it sits along its edge, hover motion
var DOCK_CELLS = ["box", "ticks", "plate", "ring", "bare"];
var DOCK_MARKS = ["bar", "dot", "tick", "count"];
// how the icons are laid out: a row, or one of Frame/DockShape.qml's (top and bottom edges), and their color
var DOCK_SHAPES = ["row", "ability", "loot", "strip", "nodes", "orbit", "shuffle", "names", "stubs", "checker", "pile"];
var DOCK_TONES = ["auto", "app", "main", "accent", "grey"];
var DOCK_HOVER = ["none", "grow", "lift"];
// sidebar looks: the panel (the bar looks without slant) and the cards in it (like the dashboard tiles)
var SIDEBAR_LOOKS = ["plain", "plate", "wire", "ruler", "console", "slab"];
var SIDEBAR_ARRANGE = ["column", "pile", "tabs"];
var CARD_LOOKS = ["box", "ticks", "plate", "bare"];
var SLOTS = ["start", "center", "end"];
var PRESET_NAMES = ["instrument", "plate", "wire", "islands", "ruler", "console", "hud", "tabs", "footer", "lean", "notch", "vault", "pixel", "breaking", "shingle", "cable", "stairs", "type", "helmet", "pile", "cinema", "frame", "bar", "dock", "sidebar", "vertical", "none"];
// How an edge is drawn on top of its style: plain, or one of the bar looks (Frame/Edge.qml)
var LOOKS = ["plain", "plate", "wire", "slant", "ruler", "console"];
// Whole-bar looks on top of those (Frame/BarLook.qml): they draw the bar and the plates its widgets sit on.
var BAR_LOOKS = LOOKS.concat(["hud", "tabs", "footer", "lean", "notch", "vault", "pixel", "breaking", "shingle", "cable", "stairs", "type"]);
// What each widget on a bar sits on, picked apart from the bar's look: any background with any plates,
// and one widget can take its own ({ id: "clock", plates: "cell" }). auto = the ones the look was drawn with.
var PLATES = ["auto", "none", "cell", "solid", "shingle", "steps", "plugs"];
var LOOK_PLATES = { tabs: "cell", footer: "cell", hud: "solid", breaking: "solid", type: "solid", shingle: "shingle", stairs: "steps", cable: "plugs" };
function platesOf(e, w) {
    var own = w && typeof w === "object" && PLATES.indexOf(w.plates) > 0 ? w.plates : "";
    return own || (e.plates && e.plates !== "auto" ? e.plates : LOOK_PLATES[e.look] || "none");
}
// the plates worth offering: one that is what auto already gives is left out, unless it is picked
function platesFor(look, now) { return PLATES.filter(function (p) { return p === "auto" || p === now || p !== (LOOK_PLATES[look] || "none"); }); }
// On the left and right edges a widget stands upright or lies on its side; these only have one shape
// and always lie. For the edge, or for one widget ({ id: "clock", turn: "sideways" }).
var TURNS = ["upright", "sideways"];
var ONLY_SIDEWAYS = ["heading", "contract", "wallet", "hints", "strip", "readout", "marquee", "ticker"];
function liesDown(e, w) {
    var own = w && typeof w === "object" ? w.turn : undefined;
    return ONLY_SIDEWAYS.indexOf(widgetId(w)) >= 0 || (TURNS.indexOf(own) >= 0 ? own : e.turn) === "sideways";
}
// how far a look reaches past the bar's own thickness, over your windows (px)
var OVERHANG = { hud: 26, notch: 42, pixel: 27, cable: 24, stairs: 30 };
// Every widget an edge slot can hold. Widgets/<File>.qml draws each one; the id is never used as a path directly.
var WIDGETS = {
    workspaces: "Workspaces", workspaceName: "WorkspaceName", windowTitle: "WindowTitle", taskbar: "Taskbar",
    launcher: "LauncherButton", media: "Media", clock: "Clock", date: "DateText", tray: "Tray",
    volume: "Volume", mic: "Mic", network: "Network", bluetooth: "BluetoothChip", battery: "Battery",
    keyboard: "Keyboard", cpu: "Cpu", ram: "Ram", notifications: "NotifCount", dnd: "Dnd",
    dashboard: "DashButton", settings: "SettingsButton", keys: "KeysButton", calendar: "CalendarButton", idleInhibit: "IdleInhibit", clipboard: "ClipButton",
    screenshot: "ShotButton", power: "PowerButton", codes: "Codes", counts: "Counts", label: "Label",
    marquee: "MarqueeText", visualizer: "Visualizer", telemetry: "TelemetryText", netRate: "NetRate", rules: "RulesMini",
    target: "TargetMini", events: "EventsMini", ticker: "TickerMini", spacer: "Spacer", divider: "Divider",
    strip: "StripMap", readout: "Readout", record: "Record", nightLight: "NightLight", brightness: "Brightness", weather: "Weather", oni: "OniButton", mixer: "MixerButton", privacy: "Privacy", read4u: "Read4U",
    heading: "Heading", runTimer: "RunTimer", contract: "Contract", wallet: "Wallet", hints: "Hints"
};
// The field kit: big widgets for the sidebar and the desktop layer (Widgets/Kit/<File>.qml).
var KIT = {
    spectrum: "Spectrum", orbitClock: "OrbitClock", telemetryFan: "TelemetryFan", telemetryArcs: "TelemetryArcs",
    harness: "Harness", sectorRules: "SectorRules", wordWall: "WordWall", target: "Target", lattice: "Lattice",
    ticker: "Ticker", media: "MediaCard", notifications: "NotifList", toggles: "Toggles",
    weather: "WeatherCard", agenda: "Agenda", graph: "Graph",
    // from the game's own interface
    vitals: "Vitals", crew: "Crew", ammo: "Ammo", tiles: "Tiles", contracts: "Contracts", loot: "Loot", runClock: "RunClock",
    vault: "Vault", tracks: "Tracks", rank: "Rank", menu: "Menu", triple: "Triple", globe: "Globe", inspect: "Inspect",
    banner: "Banner", slab: "Slab", titleCard: "TitleCard", cradle: "Cradle", rail: "Rail", shells: "Shells", ping: "Ping",
    // from the intro film, like the older ones
    defrag: "Defrag", mosaic: "Mosaic", trajectory: "Trajectory", frames: "FrameStack", breaking: "Breaking", outline: "OutlineDate",
    ghost: "Ghost", halftone: "Halftone", shutter: "Shutter", patchBay: "PatchBay", sweep: "Sweep", pass: "Pass", ruleClock: "RuleClock",
    odometer: "Odometer", checker: "Checker", schematic: "Schematic", barcode: "Barcode", seismo: "Seismo", year: "Year", slice: "Slice",
    twin: "Twin", wordFlood: "WordFlood", holdRing: "HoldRing", fax: "Fax"
};

// Anything goes anywhere: a bar also takes the big widgets, shrunk to its thickness (Widgets/KitPiece),
// and the sidebar and the desktop also take the bar ones (Kit/BarPiece). Where both have a widget of
// one name (ticker, target, media, weather, notifications), each place uses its own.
var ALL_WIDGETS = Object.assign({}, KIT, WIDGETS), ALL_KIT = Object.assign({}, WIDGETS, KIT);
// the add menus: [title, ids]
var KIT_GROUPS = (function () {
    var ids = Object.keys(KIT), game = ids.indexOf("vitals"), film = ids.indexOf("defrag");
    return [["Field kit", ids.slice(0, game)], ["From the game", ids.slice(game, film)], ["From the intro", ids.slice(film)]];
})();
function addGroups(place) {
    var bar = ["Bar widgets", Object.keys(WIDGETS)];
    return place === "bar" ? [bar].concat(KIT_GROUPS.map(function (g) { return [g[0], g[1].filter(function (i) { return !WIDGETS[i]; })]; }))
                           : KIT_GROUPS.concat([[bar[0], bar[1].filter(function (i) { return !KIT[i]; })]]);
}

function edge(style, size, slots) {
    var e = { style: style, size: size, margin: 0, opacity: 1, autohide: "off", look: "plain", plates: "auto", turn: "upright", start: [], center: [], end: [] };
    for (var k in (slots || {})) e[k] = slots[k];
    return e;
}
function none() { return edge("none", 0); }
function looked(e, look) { e.look = look; return e; }
var SIDEBAR_OFF = { side: "right", mode: "off", width: 420, widgets: ["media", { id: "spectrum", style: "bars" }, "orbitClock", "lattice", "telemetryArcs", "notifications", "toggles"],
                    look: "plain", card: "box", arrange: "column" };
var DOCK_OFF = { edge: "bottom", mode: "off", iconSize: 48, pinned: ["firefox", "kitty", "org.gnome.Nautilus", "steam", "spotify", "discord"], running: true, launcher: true,
                 shape: "row", tone: "auto", look: "plain", cell: "box", marker: "bar", align: "center", hover: "none", start: [], end: [] };
function clone(o) { return JSON.parse(JSON.stringify(o)); }
function frameEdges() {
    return {
        top: edge("band", 30, { start: ["codes"], center: [{ id: "visualizer", style: "bars", width: 220 }], end: ["tray", "keyboard", "volume", "mic", "notifications", "clock", "calendar", "dashboard", "settings", "keys", "power"] }),
        bottom: edge("band", 30, { start: ["counts"], center: ["windowTitle"], end: ["clock"] }),
        left: edge("band", 46, { start: ["workspaces"], end: ["workspaceName"] }),
        right: edge("band", 30, { center: [{ id: "label", text: "SECURE LINE // 加密线路" }] })
    };
}
// a profile with only a top bar in one look
function topLook(look, size, slots) {
    return { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: { top: looked(edge("bar", size, slots), look), bottom: none(), left: none(), right: none() } };
}
function floats(id, x, y, size) { return { id: id, x: x, y: y, size: size, fit: true, layer: "windows" }; }
function docked(shape, tone) { var d = clone(DOCK_OFF); d.mode = "always"; d.shape = shape; d.tone = tone; return d; }
// Each preset is a full profile. "instrument" is the default: a live map of niri's strip on top, a
// 22 px line of readings at the bottom; the shell marks the focused window itself (Frame/Targets.qml).
// "frame" is exactly the look from before layouts existed.
var PRESETS = {
    instrument: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: edge("bar", 40, { start: [{ id: "workspaceName", size: 13 }, "strip"], end: ["tray", "notifications", "settings", { id: "clock", format: "", seconds: true }] }),
        bottom: edge("bar", 22, { start: ["media"], end: ["readout"] }),
        left: none(), right: none() } },
    // the five bar looks: the same widgets, drawn as label plates, a hairline wire, slanted islands,
    // a measured ruler, or a two-tier console
    plate: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: looked(edge("bar", 40, { start: ["workspaceName", "workspaces", "windowTitle"], end: ["telemetry", "tray", "notifications", "settings", { id: "clock", seconds: true, format: "" }] }), "plate"),
        bottom: edge("bar", 22, { start: ["media"], end: ["readout"] }), left: none(), right: none() } },
    wire: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: looked(edge("bar", 24, { start: ["workspaces", "workspaceName", "windowTitle"], center: [{ id: "ticker", width: 520 }], end: ["telemetry", "volume", "settings", { id: "clock", seconds: true, format: "" }] }), "wire"),
        bottom: none(), left: none(), right: none() } },
    islands: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: (function () { var e = looked(edge("islands", 34, { start: ["workspaces", "workspaceName"], center: ["windowTitle"], end: ["telemetry", "volume", "tray", "notifications", "settings", { id: "clock", format: "" }] }), "slant"); e.margin = 8; e.opacity = 0.9; return e; })(),
        bottom: none(), left: none(), right: none() } },
    ruler: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: looked(edge("bar", 36, { start: ["workspaces", "windowTitle"], center: [{ id: "clock", seconds: true, format: "" }], end: ["telemetry", "tray", "notifications", "settings"] }), "ruler"),
        bottom: none(), left: none(), right: none() } },
    console: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: looked(edge("bar", 56, { start: ["workspaceName", "workspaces", "windowTitle"], end: ["tray", "notifications", "settings", { id: "clock", format: "" }] }), "console"),
        bottom: none(), left: none(), right: none() } },
    // the looks from the game's own interface and the ones that break out of the bar
    hud: topLook("hud", 44, { start: ["runTimer", "workspaceName"], center: ["heading"], end: ["contract", "tray", "notifications"] }),
    tabs: topLook("tabs", 44, { start: ["wallet"], end: [{ id: "workspaces", look: "tabs" }, "tray", "notifications", "settings", { id: "clock", format: "" }] }),
    footer: (function () { var p = topLook("footer", 40, {}); p.edges.bottom = looked(edge("bar", 40, { start: ["hints"], end: ["network", "volume", "tray", "notifications", "settings", { id: "clock", format: "" }] }), "footer"); p.edges.top = none(); return p; })(),
    lean: topLook("lean", 52, { start: ["workspaceName", "windowTitle"], end: ["telemetry", "volume", "tray", "notifications", { id: "clock", format: "" }] }),
    notch: topLook("notch", 34, { start: ["workspaceName", "windowTitle"], center: [{ id: "clock", format: "" }], end: ["telemetry", "volume", "tray", "notifications"] }),
    vault: topLook("vault", 62, { start: ["taskbar"], end: ["ram", "tray", "notifications", { id: "clock", format: "" }] }),
    pixel: topLook("pixel", 38, { start: ["workspaceName"], center: [{ id: "clock", format: "" }], end: ["telemetry", "volume", "tray", "notifications"] }),
    breaking: topLook("breaking", 44, { start: ["workspaceName"], end: ["tray", "notifications", { id: "clock", format: "" }] }),
    shingle: topLook("shingle", 46, { start: [{ id: "workspaces", look: "shingle" }, "windowTitle"], end: ["volume", "tray", "notifications", { id: "clock", format: "" }] }),
    cable: topLook("cable", 44, { start: ["workspaces", "windowTitle"], center: [{ id: "clock", format: "" }], end: ["cpu", "volume", "tray", "notifications"] }),
    stairs: topLook("stairs", 42, { start: ["workspaceName", "windowTitle", "media", "telemetry"], end: ["tray", "notifications", { id: "clock", format: "" }] }),
    type: topLook("type", 60, { start: ["windowTitle"], end: ["telemetry", "volume", "tray", "notifications", { id: "clock", format: "" }] }),
    // whole desktops with widgets that overlap. x and y are shares of the screen, fit grows them with it (size is for 1920x1080)
    helmet: Object.assign(topLook("hud", 44, { start: ["runTimer", "workspaceName"], center: ["heading"], end: ["contract", "tray", "notifications"] }), { desktop: [
        floats("crew", 0.03, 0.28, 1), floats("vitals", 0.03, 0.84, 1.15), floats("tiles", 0.4, 0.86, 1), floats("ammo", 0.73, 0.85, 1.1),
        floats("contracts", 0.77, 0.09, 1), floats("loot", 0.77, 0.52, 1)] }),
    pile: { corners: false, sidebar: SIDEBAR_OFF, edges: { top: none(), bottom: none(), left: none(), right: none() },
        dock: docked("ability", "grey"), desktop: [
        { id: "globe", x: 0.25, y: 0, size: 3.6, fit: true }, { id: "slab", x: 0, y: 0, size: 2.1, fit: true }, { id: "rank", tone: "ink", x: 0.23, y: 0.05, size: 1, fit: true, tilt: 6 },
        { id: "inspect", x: 0.26, y: 0.39, size: 1.2, fit: true }, { id: "pass", x: 0.02, y: 0.58, size: 1.2, fit: true, tilt: -6 }, { id: "titleCard", tone: "ink", x: 0.6, y: 0.06, size: 1.2, fit: true },
        { id: "vault", x: 0.69, y: 0.54, size: 1.1, fit: true }, { id: "banner", x: 0.13, y: 0.82, size: 1, fit: true }] },
    cinema: Object.assign(topLook("type", 60, { start: ["windowTitle"], end: ["telemetry", "volume", "tray", "notifications", { id: "clock", format: "" }] }), {
        dock: docked("orbit", "auto"), desktop: [
        { id: "checker", x: 0.03, y: 0.1, size: 2, fit: true }, { id: "slice", x: 0.05, y: 0.36, size: 1.9, fit: true }, { id: "trajectory", x: 0.5, y: 0.12, size: 2, fit: true }, { id: "frames", x: 0.03, y: 0.56, size: 1.7, fit: true },
        { id: "spectrum", style: "ridge", x: 0.43, y: 0.5, size: 1.1, fit: true, tilt: -3 }, { id: "twin", x: 0.67, y: 0.56, size: 1.2, fit: true },
        { id: "holdRing", x: 0.83, y: 0.7, size: 1, fit: true }, { id: "pass", x: 0.62, y: 0.08, size: 0.9, fit: true, tilt: 3 }] }),
    frame: { edges: frameEdges(), corners: true, sidebar: SIDEBAR_OFF, dock: DOCK_OFF },
    bar: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        top: edge("bar", 38, { start: ["workspaces", "workspaceName", "windowTitle"], center: ["media", "visualizer"], end: ["tray", "cpu", "ram", "volume", "mic", "network", "keyboard", "notifications", "clock"] }),
        bottom: edge("bar", 34, { start: ["launcher", "taskbar"], end: ["dashboard", "power"] }),
        left: none(), right: none() } },
    dock: { corners: false, sidebar: SIDEBAR_OFF, edges: {
        top: (function () { var e = edge("islands", 32, { start: ["workspaces"], center: ["clock"], end: ["volume", "network", "notifications", "power"] }); e.margin = 8; return e; })(),
        bottom: none(), left: none(), right: none() },
        dock: (function () { var d = clone(DOCK_OFF); d.mode = "always"; return d; })() },
    sidebar: { corners: true, dock: DOCK_OFF, edges: (function () {
        var e = frameEdges(); e.right = none(); e.top.end = ["tray", "keyboard", "mic", "clock", "calendar", "dashboard", "settings", "keys", "power"]; return e; })(),
        sidebar: (function () { var s = clone(SIDEBAR_OFF); s.mode = "pinned"; return s; })() },
    vertical: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: {
        left: edge("bar", 44, { start: ["launcher", "workspaces"], center: ["taskbar"], end: ["tray", "volume", "network", "notifications", "clock", "power"] }),
        top: none(), bottom: none(), right: none() } },
    none: { corners: false, sidebar: SIDEBAR_OFF, dock: DOCK_OFF, edges: { top: none(), bottom: none(), left: none(), right: none() } }
};

function layoutDefaults() { return { preset: "instrument", monitors: {} }; }
function timingDefaults() {
    return { speed: 1, fast: 130, base: 240, slow: 380, stagger: 55, notification: 6000, osd: 1500, hud: 900,
             breaking: 3200, autohide: 600, boot: "once", glitch: true };
}
function screenDefaults() {
    return { notifications: { corner: "topRight", max: 5 }, osd: { position: "bottom" }, hud: true, breaking: true,
             monitor: "focused", targets: true, veil: true, rail: true,
             wsLabels: "name", frame: "none", outline: "brackets", wsLook: "band", toast: "message", meter: "disc" };
}

// Settings that pick one of a fixed list (first entry = default)
var SCREEN_CHOICES = {
    wsLabels: ["name", "number", "chinese", "japanese", "marathon"],
    frame: ["none", "corners", "ticks", "outline", "crosshair", "letterbox", "ruler", "lattice", "chassis"],
    outline: ["brackets", "reticle", "cable", "stepped", "ledger", "titlecard", "spill", "pixel", "crossed"],   // the focused-window marker
    toast: ["message", "loot", "briefing", "stub", "headline"],      // how a pop-up message is drawn
    meter: ["disc", "ammo", "checker", "ring", "crop"],              // the volume and brightness pop-up
    wsLook: ["band", "trajectory", "ring", "wall", "stack", "tabs", "shingle"]          // top-bar workspaces + the switch flash
};

// Bars mix and match: one widget can take its own look ({ id: "clock", look: "plate" }) over its bar's.
// The workspace indicator takes the workspace looks, every other widget the bar looks; unset = the bar's.
// Kit widgets with styles of their own step their `style` the same way (unset = their first style).
var KIT_STYLES = { spectrum: ["ring", "horizon", "ridge"], graph: ["ram", "gpu", "net"], holdRing: ["suspend", "reboot", "logout", "lock"] };   // unset = bars / cpu / shutdown
function lookKey(w) { return KIT_STYLES[widgetId(w)] ? "style" : "look"; }
function widgetLooks(w) { var id = widgetId(w); return KIT_STYLES[id] || (id === "workspaces" ? SCREEN_CHOICES.wsLook : id === "taskbar" ? LOOKS.concat(["vault"]) : LOOKS); }
function widgetLook(w) { return typeof w === "string" || widgetLooks(w).indexOf(w[lookKey(w)]) < 0 ? "" : w[lookKey(w)]; }
// the widget with its look stepped by dir through [bar's, …looks] (a string again once it has no options)
function stepLook(w, dir) {
    var looks = [""].concat(widgetLooks(w)), i = looks.indexOf(widgetLook(w)), k = lookKey(w);
    var next = looks[(i + dir + looks.length) % looks.length];
    var out = typeof w === "string" ? { id: w } : Object.assign({}, w);
    if (next) out[k] = next; else delete out[k];
    return Object.keys(out).length === 1 ? out.id : out;
}

// Everything one widget's menu in Settings offers besides moving it: [{ key, values }], unset = first,
// the default. A bar widget picks its look and its plate; a big one its style, color, card, tilt, and
// on the desktop whether it floats over the windows.
var TONES = ["main", "accent", "ink", "alarm"];
// the ones drawn in the plain text color; the others are drawn in the main one
var INKY = ["barcode", "pass", "clock", "windowTitle", "counts", "runTimer", "hints", "tiles", "breaking"], ACCENTED = ["nightLight", "oni", "brightness"];
function tonesFor(id, place) {
    var own = INKY.indexOf(id) >= 0 || (id === "ticker" && place === "bar") ? "ink" : ACCENTED.indexOf(id) >= 0 ? "accent" : "main";
    return TONES.filter(function (t) { return t !== own; });
}
var TILTS = [-15, -10, -6, -3, 3, 6, 10, 15];
// bar: the edge or the dock it sits on, which: that edge's name ("" = the dock, which has no plates)
function widgetOptions(w, place, bar, which) {
    if (bar) {
        var o = typeof w === "string" ? {} : w, same = { look: widgetId(w) === "workspaces" ? "" : bar.look, plates: platesOf(bar, "x"), turn: bar.turn };
        return widgetOptions(w, place).filter(function (r) {
            return r.key === "plates" ? !!which && widgetId(w) !== "divider" : r.key === "turn" ? (which === "left" || which === "right") && ONLY_SIDEWAYS.concat("workspaces").indexOf(widgetId(w)) < 0 : true;
        // what the bar already does is what "the bar's" means
        }).map(function (r) { return { key: r.key, values: r.values.filter(function (v) { return v === o[r.key] || v !== same[r.key] && !(v === "vault" && (which === "left" || which === "right")); }) }; });
    }
    var out = [], id = widgetId(w), sits = [{ key: "plates", values: PLATES.slice(1) }, { key: "turn", values: TURNS }];
    if (id === "spacer") return [];              // nothing to paint
    if (place === "bar" && WIDGETS[id]) return [{ key: "look", values: widgetLooks(w) }, { key: "tone", values: tonesFor(id, place) }].concat(sits);
    if (place !== "bar" && !KIT[id]) out.push({ key: "look", values: id === "workspaces" ? widgetLooks(w) : widgetLooks(w).slice(1) });
    if (KIT_STYLES[widgetId(w)]) out.push({ key: "style", values: KIT_STYLES[widgetId(w)] });
    if (place === "bar") return out.concat([{ key: "tone", values: tonesFor(id, place) }], sits);
    // on the desktop they have no card to begin with
    out.push({ key: "tone", values: tonesFor(id, place) }, { key: "card", values: place === "desktop" ? CARD_LOOKS.slice(0, 3) : CARD_LOOKS }, { key: "tilt", values: TILTS });
    if (place === "desktop") out.push({ key: "layer", values: ["windows"] });
    return out;
}
// the widget with one option set, or taken off when v is undefined or "" (a string again once it has none)
function setOption(w, key, v) {
    var out = typeof w === "string" ? { id: w } : Object.assign({}, w);
    if (v === undefined || v === "") delete out[key]; else out[key] = v;
    return Object.keys(out).length === 1 ? out.id : out;
}

// 1..99 in CJK numerals: 3 -> 三, 10 -> 十, 14 -> 十四, 20 -> 二十, 47 -> 四十七
function cjkNumber(n) {
    var d = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"];
    n = Math.floor(n);
    if (n <= 0 || n > 99) return String(n);
    if (n < 10) return d[n];
    return (n >= 20 ? d[Math.floor(n / 10)] : "") + "十" + d[n % 10];
}

// A workspace's label in the chosen style: "WORK // 03", "03", "三号区", "第三区画", "WORK // 三区"
function wsLabel(style, name, idx) {
    var nr = String(idx).padStart(2, "0"), k = cjkNumber(idx), word = name || "Sector";
    switch (style) {
    case "number": return nr;
    case "chinese": return k + "号区";
    case "japanese": return "第" + k + "区画";
    case "marathon": return word + " // " + k + "区";
    default: return word + " // " + nr;
    }
}

function isObj(v) { return !!v && typeof v === "object" && !Array.isArray(v); }
function str(v, max) { return typeof v === "string" && v.length > 0 && v.length <= (max || 200) && !/[\0\n]/.test(v); }
function num(v, lo, hi) { return typeof v === "number" && isFinite(v) && v >= lo && v <= hi; }
function short(v) { return String(v).slice(0, 32); }

// A widget is "name" or { id: "name", ...plain options }. Options are text/number/bool only.
function widget(w, where, warn, catalog) {
    catalog = catalog || ALL_WIDGETS;
    var id = typeof w === "string" ? w : (isObj(w) ? w.id : undefined);
    if (typeof id !== "string" || !Object.prototype.hasOwnProperty.call(catalog, id)) { warn(where + ": unknown widget '" + short(id) + "'"); return null; }
    if (typeof w === "string") return w;
    var out = { id: id }, n = 0;
    for (var k in w) {
        if (k === "id") continue;
        if (++n > 8) { warn(where + ": too many options on " + id); break; }
        var v = w[k];
        if (/^[A-Za-z]{1,24}$/.test(k) && (typeof v === "boolean" || num(v, -1e6, 1e6) || (typeof v === "string" && v.length <= 200 && !/[\0\n]/.test(v)))) out[k] = v;
        else warn(where + ": option " + short(k) + " on " + id + " ignored");
    }
    return out;
}
function widgetList(list, where, warn, max, catalog) {
    if (!Array.isArray(list)) { warn(where + " must be a list"); return null; }
    var out = [];
    for (var i = 0; i < list.length && out.length < (max || 24); i++) { var w = widget(list[i], where, warn, catalog); if (w !== null) out.push(w); }
    return out;
}

// Partial edge: only valid keys are copied.
function edgePatch(raw, where, warn) {
    var e = {};
    if (!isObj(raw)) { warn(where + " must be an object"); return e; }
    if (raw.style !== undefined) { if (STYLES.indexOf(raw.style) >= 0) e.style = raw.style; else warn(where + ".style must be one of " + STYLES.join(", ")); }
    if (raw.size !== undefined) { if (num(raw.size, 8, 160)) e.size = Math.round(raw.size); else warn(where + ".size must be 8-160"); }
    if (raw.margin !== undefined) { if (num(raw.margin, 0, 200)) e.margin = Math.round(raw.margin); else warn(where + ".margin must be 0-200"); }
    if (raw.opacity !== undefined) { if (num(raw.opacity, 0, 1)) e.opacity = raw.opacity; else warn(where + ".opacity must be 0-1"); }
    if (raw.autohide !== undefined) { if (AUTOHIDE.indexOf(raw.autohide) >= 0) e.autohide = raw.autohide; else warn(where + ".autohide must be off or hover"); }
    if (raw.look !== undefined) { if (BAR_LOOKS.indexOf(raw.look) >= 0) e.look = raw.look; else warn(where + ".look must be one of " + BAR_LOOKS.join(", ")); }
    if (raw.plates !== undefined) { if (PLATES.indexOf(raw.plates) >= 0) e.plates = raw.plates; else warn(where + ".plates must be one of " + PLATES.join(", ")); }
    if (raw.turn !== undefined) { if (TURNS.indexOf(raw.turn) >= 0) e.turn = raw.turn; else warn(where + ".turn must be upright or sideways"); }
    SLOTS.forEach(function (s) { if (raw[s] !== undefined) { var l = widgetList(raw[s], where + "." + s, warn); if (l) e[s] = l; } });
    return e;
}
function sidebarPatch(raw, warn) {
    var s = {};
    if (!isObj(raw)) { warn("sidebar must be an object"); return s; }
    if (raw.side !== undefined) { if (raw.side === "left" || raw.side === "right") s.side = raw.side; else warn("sidebar.side must be left or right"); }
    if (raw.mode !== undefined) { if (SIDEBAR_MODES.indexOf(raw.mode) >= 0) s.mode = raw.mode; else warn("sidebar.mode must be one of " + SIDEBAR_MODES.join(", ")); }
    if (raw.width !== undefined) { if (num(raw.width, 200, 900)) s.width = Math.round(raw.width); else warn("sidebar.width must be 200-900"); }
    if (raw.widgets !== undefined) { var l = widgetList(raw.widgets, "sidebar.widgets", warn, 24, ALL_KIT); if (l) s.widgets = l; }
    if (raw.look !== undefined) { if (SIDEBAR_LOOKS.indexOf(raw.look) >= 0) s.look = raw.look; else warn("sidebar.look must be one of " + SIDEBAR_LOOKS.join(", ")); }
    if (raw.arrange !== undefined) { if (SIDEBAR_ARRANGE.indexOf(raw.arrange) >= 0) s.arrange = raw.arrange; else warn("sidebar.arrange must be one of " + SIDEBAR_ARRANGE.join(", ")); }
    if (raw.card !== undefined) { if (CARD_LOOKS.indexOf(raw.card) >= 0) s.card = raw.card; else warn("sidebar.card must be one of " + CARD_LOOKS.join(", ")); }
    return s;
}
function dockPatch(raw, warn) {
    var d = {};
    if (!isObj(raw)) { warn("dock must be an object"); return d; }
    if (raw.edge !== undefined) { if (EDGES.indexOf(raw.edge) >= 0) d.edge = raw.edge; else warn("dock.edge must be top, bottom, left or right"); }
    if (raw.mode !== undefined) { if (DOCK_MODES.indexOf(raw.mode) >= 0) d.mode = raw.mode; else warn("dock.mode must be one of " + DOCK_MODES.join(", ")); }
    if (raw.iconSize !== undefined) { if (num(raw.iconSize, 16, 128)) d.iconSize = Math.round(raw.iconSize); else warn("dock.iconSize must be 16-128"); }
    if (raw.running !== undefined) { if (typeof raw.running === "boolean") d.running = raw.running; else warn("dock.running must be true or false"); }
    if (raw.launcher !== undefined) { if (typeof raw.launcher === "boolean") d.launcher = raw.launcher; else warn("dock.launcher must be true or false"); }
    function pick(key, list) { if (raw[key] !== undefined) { if (list.indexOf(raw[key]) >= 0) d[key] = raw[key]; else warn("dock." + key + " must be one of " + list.join(", ")); } }
    pick("shape", DOCK_SHAPES); pick("tone", DOCK_TONES); pick("look", LOOKS); pick("cell", DOCK_CELLS); pick("marker", DOCK_MARKS); pick("align", SLOTS); pick("hover", DOCK_HOVER);
    ["start", "end"].forEach(function (k) { if (raw[k] !== undefined) { var l = widgetList(raw[k], "dock." + k, warn, 12); if (l) d[k] = l; } });
    if (raw.pinned !== undefined) {
        if (!Array.isArray(raw.pinned)) warn("dock.pinned must be a list of app ids");
        else d.pinned = raw.pinned.filter(function (a) { var ok = str(a, 200); if (!ok) warn("dock.pinned: '" + short(a) + "' is not an app id"); return ok; }).slice(0, 40);
    }
    return d;
}
function profilePatch(raw, where, warn) {
    var p = {};
    if (!isObj(raw)) { warn(where + " must be an object"); return p; }
    if (raw.preset !== undefined) { if (PRESET_NAMES.indexOf(raw.preset) >= 0) p.preset = raw.preset; else warn(where + ".preset must be one of " + PRESET_NAMES.join(", ")); }
    if (raw.corners !== undefined) { if (typeof raw.corners === "boolean") p.corners = raw.corners; else warn(where + ".corners must be true or false"); }
    if (raw.edges !== undefined) {
        if (!isObj(raw.edges)) warn(where + ".edges must be an object");
        else { p.edges = {}; EDGES.forEach(function (e) { if (raw.edges[e] !== undefined) p.edges[e] = edgePatch(raw.edges[e], where + ".edges." + e, warn); }); }
    }
    if (raw.sidebar !== undefined) p.sidebar = sidebarPatch(raw.sidebar, function (m) { warn(where + "." + m); });
    if (raw.dock !== undefined) p.dock = dockPatch(raw.dock, function (m) { warn(where + "." + m); });
    // desktop layer: [{ id, x, y, size, ...options }], x/y as a share of the screen (0-1)
    if (raw.desktop !== undefined) { var d = widgetList(raw.desktop, where + ".desktop", warn, 32, ALL_KIT); if (d) p.desktop = d; }
    if (raw.desktopKept !== undefined) { var k = widgetList(raw.desktopKept, where + ".desktopKept", warn, 32, ALL_KIT); if (k) p.desktopKept = k; }
    return p;
}

function validateLayout(raw, warn) {
    var l = layoutDefaults();
    if (raw === undefined) return l;
    if (!isObj(raw)) { warn("layout must be an object, using the frame"); return l; }
    if (raw.preset !== undefined) { if (PRESET_NAMES.indexOf(raw.preset) >= 0) l.preset = raw.preset; else warn("layout.preset must be one of " + PRESET_NAMES.join(", ")); }
    if (raw.monitors !== undefined) {
        if (!isObj(raw.monitors)) warn("layout.monitors must be an object keyed by monitor name (or *)");
        else Object.keys(raw.monitors).slice(0, 16).forEach(function (name) {
            if (!str(name, 64)) { warn("layout.monitors: bad monitor name"); return; }
            l.monitors[name] = profilePatch(raw.monitors[name], "layout.monitors." + name, warn);
        });
    }
    return l;
}
function validateTimings(raw, warn) {
    var t = timingDefaults();
    if (raw === undefined) return t;
    if (!isObj(raw)) { warn("timings must be an object"); return t; }
    var ranges = { speed: [0.25, 4], fast: [0, 3000], base: [0, 3000], slow: [0, 3000], stagger: [0, 1000],
                   notification: [1000, 120000], osd: [300, 20000], hud: [100, 20000], breaking: [500, 20000], autohide: [0, 10000] };
    Object.keys(ranges).forEach(function (k) {
        if (raw[k] === undefined) return;
        if (num(raw[k], ranges[k][0], ranges[k][1])) t[k] = k === "speed" ? raw[k] : Math.round(raw[k]);
        else warn("timings." + k + " must be " + ranges[k][0] + "-" + ranges[k][1]);
    });
    if (raw.boot !== undefined) { if (["always", "once", "never"].indexOf(raw.boot) >= 0) t.boot = raw.boot; else warn("timings.boot must be always, once or never"); }
    if (raw.glitch !== undefined) { if (typeof raw.glitch === "boolean") t.glitch = raw.glitch; else warn("timings.glitch must be true or false"); }
    return t;
}
function validateScreens(raw, warn) {
    var s = screenDefaults();
    if (raw === undefined) return s;
    if (!isObj(raw)) { warn("screens must be an object"); return s; }
    var n = raw.notifications;
    if (n !== undefined) {
        if (!isObj(n)) warn("screens.notifications must be an object");
        else {
            if (n.corner !== undefined) { if (["topLeft", "topRight", "bottomLeft", "bottomRight"].indexOf(n.corner) >= 0) s.notifications.corner = n.corner; else warn("screens.notifications.corner must be topLeft, topRight, bottomLeft or bottomRight"); }
            if (n.max !== undefined) { if (num(n.max, 1, 10)) s.notifications.max = Math.round(n.max); else warn("screens.notifications.max must be 1-10"); }
        }
    }
    if (raw.osd !== undefined) {
        if (isObj(raw.osd) && ["top", "bottom", "off"].indexOf(raw.osd.position) >= 0) s.osd.position = raw.osd.position;
        else warn("screens.osd.position must be top, bottom or off");
    }
    ["hud", "breaking", "targets", "veil", "rail"].forEach(function (k) {
        if (raw[k] === undefined) return;
        if (typeof raw[k] === "boolean") s[k] = raw[k]; else warn("screens." + k + " must be true or false");
    });
    Object.keys(SCREEN_CHOICES).forEach(function (k) {
        if (raw[k] === undefined) return;
        if (SCREEN_CHOICES[k].indexOf(raw[k]) >= 0) s[k] = raw[k]; else warn("screens." + k + " must be " + SCREEN_CHOICES[k].join(", "));
    });
    if (raw.monitor !== undefined) { if (str(raw.monitor, 64)) s.monitor = raw.monitor; else warn("screens.monitor must be focused, primary or a monitor name"); }
    return s;
}

// Picking a preset starts a monitor's (or "*"'s) entry over, but never loses the widgets placed on its
// desktop: under a preset with a desktop of its own they wait in desktopKept, and come back after it.
// Picked for "*" it reaches every monitor, also the ones that had something of their own.
function pickPreset(l, o, target, v) {
    if (target === "*") Object.keys(l.monitors).forEach(function (m) { if (m !== "*") { pickPreset(l, l.monitors[m], m, v); delete l.monitors[m].preset; } });
    var now = target === "*" ? l.preset : o.preset || (l.monitors["*"] || {}).preset || l.preset;
    var mine = o.desktopKept || ((PRESETS[now] || {}).desktop ? null : o.desktop);
    Object.keys(o).forEach(function (k) { delete o[k]; });
    if (mine) o[PRESETS[v].desktop ? "desktopKept" : "desktop"] = mine;
    if (target === "*") l.preset = v; else o.preset = v;
}
// Sets one value (["edges", "top", "look"]) for a monitor, or for all of them with "*": then the monitors'
// own values for it go away, or the change would not show there. Widget lists of a desktop stay per monitor.
function setAt(l, target, path, v) {
    var o = l.monitors[target] || (l.monitors[target] = {}), last = path[path.length - 1];
    path.slice(0, -1).forEach(function (k) { o = o[k] || (o[k] = {}); });
    o[last] = v;
    if (target === "*" && last !== "desktop") Object.keys(l.monitors).forEach(function (m) {
        if (m === "*") return;
        var x = l.monitors[m];
        path.slice(0, -1).forEach(function (k) { x = x && x[k]; });
        if (x) delete x[last];
    });
}
// The profile one monitor uses: its preset (own, else "*", else the global one), then "*"'s changes,
// then its own. Edges, sidebar and dock merge key by key, so one changed slot keeps the rest of the preset.
function profileFor(layout, output) {
    layout = layout || layoutDefaults();
    var all = (layout.monitors || {})["*"] || {}, own = (layout.monitors || {})[output] || {};
    var p = clone(PRESETS[own.preset || all.preset || layout.preset] || PRESETS.instrument);
    // a monitor's own preset that comes with a desktop shows that one, not the "*" widgets
    var ownDesk = !!own.preset && !!(PRESETS[own.preset] || {}).desktop;
    [all, own].forEach(function (patch) {
        if (patch.corners !== undefined) p.corners = patch.corners;
        if (patch.edges) EDGES.forEach(function (e) { for (var k in (patch.edges[e] || {})) p.edges[e][k] = clone(patch.edges[e][k]); });
        ["sidebar", "dock"].forEach(function (sec) { for (var k in (patch[sec] || {})) p[sec][k] = clone(patch[sec][k]); });
        if (patch.desktop && !(ownDesk && patch === all)) p.desktop = clone(patch.desktop);
    });
    if (!p.desktop) p.desktop = [];
    // an edge with style none takes no space, whatever its size says
    EDGES.forEach(function (e) { if (p.edges[e].style === "none") p.edges[e].size = 0; });
    return p;
}
function widgetId(w) { return typeof w === "string" ? w : w.id; }
function widgetFile(w) { var id = widgetId(w); return WIDGETS[id] || (KIT[id] ? "KitPiece" : ""); }
function kitFile(w) { var id = widgetId(w); return KIT[id] || (WIDGETS[id] ? "BarPiece" : ""); }
function clamp(v, lo, hi, d) { return typeof v === "number" && isFinite(v) ? Math.max(lo, Math.min(hi, v)) : d; }
