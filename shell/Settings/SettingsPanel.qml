import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.AppTheme
import qs.Components
import qs.Effects
import "../Services/palette.js" as PaletteJs
import "../Services/layout.js" as LayoutJs
import "../Services/features.js" as FeaturesJs
import "../Services/settings.js" as SetJs
import "../Services/privacy.js" as PrivacyJs
import "../Services/read4u.js" as Read4UJs

// Settings, mouse first. Categories down the left (with a search over every setting), the picked
// category's settings on the right in plain words: a menu for each choice that says what every option
// does, switches, sliders, fields, and the widget zones of each bar as chips (click one for its look,
// to move it or remove it; + opens a menu of every widget with a line on what it shows). Every change
// is written to config.json at once (the same file you can edit by hand) and applies live.
// settingsPanel.mode picks the whole screen or a side panel that keeps the desktop in view.
PanelWindow {
    id: root
    property bool open: false
    property int current: 0
    property string mode: ""                // "" | "pick" (wallpaper grid)
    property string query: ""               // search over every page
    property var menu: null                 // the open menu: { x, y, w, items: [{ label, note, on, act }] }
    readonly property bool side: (Config.fileConfig.settingsPanel ? Config.fileConfig.settingsPanel.mode : "full") === "side"
    property string flash: ""
    property int pickIndex: 0
    property point hoverAt: Qt.point(-1, -1)  // last pointer spot over the picker: arrow keys scroll tiles under a still pointer
    property int page: 0
    property string target: "*"             // which monitor the layout pages edit ("*" = all)
    property var panels                     // shell.qml's panels (desktop edit mode)
    signal rowHit()

    // the categories down the left; settings.js PAGES has one line each
    readonly property var pages: ["Bars", "Sidebar", "Dock", "Desktop widgets", "Wallpaper", "Windows", "Alerts", "Volume meter", "Launcher", "Colors", "Motion", "Away", "Services", "Recording", "ONI", "Privacy", "Read4U"]
    readonly property var pageRows: [layoutRows, sideRows, dockRows, deskRows, wallRows, windowRows, alertRows, meterRows, launcherRows, colorRows, timingRows, awayRows, serviceRows, captureRows, oniRows, privacyRows, read4uRows]
    // search: every setting whose name, help or group holds the words (view-only lines left out)
    readonly property var rows: {
        const q = query.trim().toLowerCase();
        if (!q) return pageRows[page];
        const out = [], seen = {};
        pageRows.forEach(list => list.forEach(r => {
            if (!r || r.view || seen[r.hid]) return;
            const hay = (r.label + " " + groupOf(r) + " " + SetJs.help(r.hid).help).toLowerCase();
            if (q.split(/\s+/).every(w => hay.indexOf(w) >= 0)) { seen[r.hid] = true; out.push(r); }
        }));
        return out;
    }
    // feature settings come straight from features.js's schema: one row per setting
    function fRow(sec, key, show) {
        const f = FeaturesJs.SCHEMA[sec][key];
        const h = SetJs.help(sec + "." + key);
        const r = { hid: sec + "." + key, group: SetJs.GROUPS[sec], label: h.label || f.label, kind: f.kind === "int" ? "number" : f.kind === "time" ? "text" : f.kind, choices: f.choices, min: f.min, max: f.max, step: f.step,
                    get: () => Config.fileConfig[sec][key],
                    set: v => { const o = {}; o[sec] = {}; o[sec][key] = f.kind === "time" ? String(v) : v; return Config.save(o); } };
        if (show) r.show = show;
        else if (f.kind === "text") r.show = v => v || "AUTO";
        return r;
    }
    function fRows(sec, keys) { return (keys || Object.keys(FeaturesJs.SCHEMA[sec])).map(k => fRow(sec, k)); }
    readonly property var awayRows: fRows("idle").concat(fRows("nightLight"))
    function lookPick(keys) { return keys.map(k => lookRows.find(r => r.key === k)); }
    readonly property var serviceRows: fRows("media").concat(fRows("bluetooth"), fRows("weather"), lookPick(["clipboard", "calendar"]))
    readonly property var launcherRows: fRows("launcher").concat(lookPick(["terminal"]), fRows("dashboard"))
    readonly property var wallRows: lookPick(["wallpaper", "wallpaperDir", "background"])
    readonly property var colorRows: lookPick(["channel", "source", "main", "accent", "bg", "ink", "alarm", "appTheme"])
    readonly property var captureRows: fRows("record")
    readonly property var oniRows: {
        const dflt = () => FeaturesJs.oniDefaults(Config.fileConfig.oni.provider);
        return [fRow("oni", "enabled"), fRow("oni", "provider"),
                fRow("oni", "model", v => v || dflt().model + " (DEFAULT)"),
                fRow("oni", "endpoint", v => v || dflt().endpoint + " (DEFAULT)"),
                fRow("oni", "keyFile"), fRow("oni", "voice")];
    }
    // privacy mode: sealed on or off, and the whitelist as chips (click one to remove it, + adds an installed app)
    readonly property var privacyRows: [
        { hid: "privacy.sealed", group: "Privacy mode", label: "Sealed", kind: "bool", get: () => Privacy.armed,
          set: v => { if (!Privacy.installed) return ["the privacy module is not installed"]; v ? Privacy.arm() : Privacy.disarm(); return []; } },
        { hid: "privacy.apps", group: "Whitelist", label: "Allowed while sealed", kind: "apps", get: () => Privacy.allowed.map(a => a.name),
          chipName: n => n.toUpperCase() + (Privacy.accountNote(n) ? " · ACCOUNT" : ""),
          chipMenu: (item, i) => { const n = Privacy.allowed[i].name; openMenu(item, [{ label: "REMOVE " + n.toUpperCase(), note: "It can't reach the web while sealed any more.", alarm: true, act: () => privacyDo(Privacy.deny(n), "REMOVED // " + n) }], 300); },
          addMenu: item => openMenu(item, privacyApps().map(a => ({ label: a.label.toUpperCase(), note: Privacy.accountNote(a.name) ? "ACCOUNT // " + Privacy.accountNote(a.name) : a.name, alarm: !!Privacy.accountNote(a.name), act: () => privacyAsk(item, a.name) })), 420) }
    ]
    // installed apps not on the list yet, one per whitelist name
    function privacyApps() {
        const have = Privacy.allowed.map(a => a.name), seen = {}, out = [];
        for (const a of DesktopEntries.applications.values) {
            const n = a.noDisplay ? "" : PrivacyJs.appName(a.command);
            if (!n || seen[n] || have.indexOf(n) >= 0) continue;
            seen[n] = true;
            out.push({ name: n, label: a.name || n });
        }
        return out.sort((x, y) => x.label.localeCompare(y.label));
    }
    // an app tied to an account asks once more, in red, before it goes on the list
    function privacyAsk(item, n) {
        const note = Privacy.accountNote(n);
        if (!note) return privacyDo(Privacy.allow(n, false), "ALLOWED // " + n);
        openMenu(item, [{ label: "ALLOW " + n.toUpperCase() + " ANYWAY", note: "It needs an account. " + note, alarm: true, act: () => privacyDo(Privacy.allow(n, true), "ALLOWED // " + n) },
                        { label: "CANCEL", note: "Leave it blocked.", act: () => {} }], 420);
    }
    function privacyDo(ok, what) { flash = ok ? what.toUpperCase() : "REFUSED // NOT A NAME THE HELPER TAKES"; cut.cut(2); }
    // Read4U: the mode is the shell's own setting; the rest is asked from r4u and set through it
    readonly property var read4uRows: [
        { hid: "read4u.status", group: "Read4U", label: "Read4U", kind: "status", get: () => Read4U.state,
          show: v => { const i = Read4U.info; return v === "ok" && i ? [i.version, i.app ? "JUST FOR MRTHN-SHL" : "MY READ4U SETTINGS", i.running ? "RUNNING" : "NOT RUNNING"].join(" · ") : v === "old" ? "UPDATE IT" : v === "missing" ? "NOT INSTALLED" : "ASKING…"; } },
        fRow("read4u", "mode", v => v === "own" ? "JUST FOR MRTHN-SHL" : "MY READ4U SETTINGS")
    ].concat(Read4U.menu ? read4uSets(JSON.parse(Read4U.menu)) : [])
    // m: what this Read4U offers (read4u.js parseInfo); an older one has no speed settings or reading controls
    function read4uSets(m) {
        // a setting that `r4u COMMAND VALUE` changes and `r4u info` shows
        const row = (r, args) => Object.assign({ get: () => Read4U.value(r.key) ?? "", set: v => Read4U.change(r.key, v, args(v)) }, r, { key: undefined });
        const speeds = !m.speeds ? [] : [
            row({ hid: "read4u.quality", key: "quality", group: "Speed", label: "Quality", kind: "choice", choices: Read4UJs.QUALITIES }, v => ["quality", v]),
            row({ hid: "read4u.threads", key: "threads", group: "Speed", label: "Processor threads", kind: "number", min: 0, max: 256, step: 1 }, v => ["threads", String(v)])
        ];
        const controls = !m.controls ? [] : [
            row({ hid: "read4u.speed", key: "speed", group: "Reading", label: "Reading speed", kind: "number", min: 0.5, max: 4, step: 0.1 }, v => ["speed", String(v)]),
            row({ hid: "read4u.caption", key: "caption", group: "Reading", label: "Caption strip", kind: "bool" }, v => ["caption", v ? "on" : "off"]),
            { hid: "read4u.sleep", group: "Reading", label: "Sleep timer", kind: "choice", choices: Read4UJs.SLEEP, get: () => Read4U.wanted.sleep ?? Read4U.sleep, set: v => Read4U.setSleep(v),
              show: v => v === "off" ? "OFF" : v === "end" ? "END OF THE CHAPTER" : v + " MIN" },
            { hid: "read4u.queue", group: "Reading", label: "Queue", kind: "button", button: () => Read4U.waiting ? "EMPTY IT · " + Read4U.waiting + " WAITING" : "NOTHING WAITING", act: () => { if (Read4U.waiting) Read4U.run("queue clear"); } },
            { hid: "read4u.orca", group: "Screen reader", label: "Voices for Orca", kind: "bool", get: () => (Read4U.wanted.orca ?? Read4U.orca) === "on", set: v => Read4U.setOrca(v) }
        ];
        return [
            row({ hid: "read4u.voice", key: "voice", group: "Voice", label: "Hotkey voice", kind: "choice", choices: m.voices, show: v => v }, v => ["use", v]),
            row({ hid: "read4u.device", key: "device", group: "Voice", label: "Runs on", kind: "choice", choices: Read4UJs.DEVICES }, v => ["device", v])
        ].concat(speeds, controls, m.langs.map(l => {
            const r = { hid: "read4u.voice." + l.lang, key: "voice." + l.lang, group: "Other languages", label: Read4UJs.LANGS[l.lang] };
            return l.extra ? Object.assign(r, { kind: "status", get: () => "extra", show: () => "ADD " + l.extra + " TO READ4U_EXTRA" })
                           : row(Object.assign(r, { kind: "choice", choices: l.voices, show: v => v }), v => ["use", v, "--lang", l.lang]);
        }), [{ hid: "read4u.setup", group: "More", label: "Open Read4U's own window", kind: "button", act: () => { Read4U.setup(); open = false; } }]);
    }
    readonly property bool read4uPage: pages[page] === "Read4U" && !query
    // asked when the page (or a search, which looks through its rows) opens, then every 5 s while the page
    // shows. Once per opening when it is too old: a Read4U without `info` reads the word "info" out loud.
    Timer {
        property bool asked: false
        running: root.open && (root.read4uPage || !!root.query && Read4U.state !== "old")
        repeat: root.read4uPage; interval: 5000; triggeredOnStart: true
        onRunningChanged: if (!running) asked = false
        onTriggered: if (!asked || Read4U.state !== "old") { asked = true; Read4U.refresh(); }
    }
    // a change r4u refused comes back after write() said SAVED
    Connections { target: Read4U; function onErrorChanged() { if (root.open && Read4U.error) root.flash = "REFUSED // " + Read4U.error.toUpperCase(); } }
    onPageChanged: {
        if (pages[page] === "Privacy") Privacy.reloadList();
        current = 0; mode = ""; flash = "";
        // desktop widgets: a screen with its own list ignores the ALL SCREENS one, so edit that screen's
        const own = Config.fileConfig.layout.monitors[root.screen ? root.screen.name : ""];
        if (pages[page] === "Desktop widgets" && own && own.desktop !== undefined) target = root.screen.name;
    }

    // ── layout pages: rows read and write layout.monitors[target] ──
    readonly property var monitors: ["*"].concat(Quickshell.screens.map(s => s.name))
    readonly property var prof: { Config.fileConfig; return Config.profileFor(target); }
    property string edgeSel: "top"
    function patchLayout(fn) {
        const l = JSON.parse(JSON.stringify(Config.fileConfig.layout));
        const own = l.monitors[target] || (l.monitors[target] = {});
        fn(l, own);
        return Config.save({ layout: l });
    }
    function edgeSet(key, v) { return patchLayout((l, o) => { o.edges = o.edges || {}; o.edges[edgeSel] = o.edges[edgeSel] || {}; o.edges[edgeSel][key] = v; }); }
    function secSet(sec, key, v) { return patchLayout((l, o) => { o[sec] = o[sec] || {}; o[sec][key] = v; }); }
    function timingSet(key, v) { const t = JSON.parse(JSON.stringify(Config.timings)); t[key] = v; return Config.save({ timings: t }); }
    function screenSet(path, v) {
        const t = JSON.parse(JSON.stringify(Config.screens));
        if (path.length === 2) t[path[0]][path[1]] = v; else t[path[0]] = v;
        return Config.save({ screens: t });
    }
    readonly property var monitorRow: ({ hid: "layout.monitor", view: true, group: "Which screen", key: "monitor", label: "Screen", kind: "choice", choices: monitors, get: () => target, set: v => { target = v; return []; }, show: v => v === "*" ? "ALL SCREENS" : v })
    // the edge lines' group title follows the Edge row, so it is a function
    function edgeGroup() { return "Edge // " + edgeSel; }
    readonly property var layoutRows: [
        monitorRow,
        { hid: "layout.preset", group: "Whole screen", label: "Preset", kind: "choice", choices: Config.presets,
          get: () => (Config.fileConfig.layout.monitors[target] || {}).preset || (target === "*" ? Config.fileConfig.layout.preset : (Config.fileConfig.layout.monitors["*"] || {}).preset || Config.fileConfig.layout.preset),
          // a preset starts this target over (its desktop widgets stay)
          set: v => patchLayout((l, o) => { const d = o.desktop; Object.keys(o).forEach(k => delete o[k]); if (d) o.desktop = d; if (target === "*") l.preset = v; else o.preset = v; }) },
        { hid: "layout.bottom", group: "Whole screen", label: "Bottom line", kind: "choice", choices: LayoutJs.BOTTOM_MODES, get: () => LayoutJs.bottomMode(prof.edges.bottom),
          set: v => patchLayout((l, o) => { o.edges = o.edges || {}; o.edges.bottom = Object.assign(o.edges.bottom || {}, LayoutJs.bottomPatch(v)); }) },
        { hid: "layout.corners", group: "Whole screen", label: "Corner squares", kind: "bool", get: () => prof.corners, set: v => patchLayout((l, o) => o.corners = v) },
        { hid: "layout.edge", view: true, group: edgeGroup, label: "Edge", kind: "choice", choices: LayoutJs.EDGES, get: () => edgeSel, set: v => { edgeSel = v; return []; } },
        { hid: "layout.move", group: edgeGroup, label: "Move this bar to", kind: "choice", choices: LayoutJs.EDGES, get: () => edgeSel, set: v => {
            const from = edgeSel, a = prof.edges[from], b = prof.edges[v];
            if (v === from) return [];
            const r = patchLayout((l, o) => { o.edges = o.edges || {}; o.edges[v] = JSON.parse(JSON.stringify(a)); o.edges[from] = JSON.parse(JSON.stringify(b)); });
            edgeSel = v; return r; } },
        { hid: "layout.style", group: edgeGroup, label: "Style", kind: "choice", choices: LayoutJs.STYLES, get: () => prof.edges[edgeSel].style, set: v => edgeSet("style", v) },
        { hid: "layout.look", group: edgeGroup, label: "Look", kind: "choice", choices: LayoutJs.BAR_LOOKS, get: () => prof.edges[edgeSel].look || "plain", set: v => edgeSet("look", v) },
        { hid: "layout.plates", group: edgeGroup, label: "Widget plates", kind: "choice", choices: LayoutJs.PLATES, get: () => prof.edges[edgeSel].plates || "auto", set: v => edgeSet("plates", v) },
        { hid: "layout.turn", group: edgeGroup, label: "Widgets on the sides", kind: "choice", choices: LayoutJs.TURNS, get: () => prof.edges[edgeSel].turn || "upright", set: v => edgeSet("turn", v) },
        { hid: "layout.size", group: edgeGroup, label: "Thickness", kind: "number", min: 8, max: 160, step: 2, get: () => prof.edges[edgeSel].size || LayoutJs.PRESETS.bar.edges.top.size, set: v => edgeSet("size", v) },
        { hid: "layout.margin", group: edgeGroup, label: "Margin", kind: "number", min: 0, max: 200, step: 2, get: () => prof.edges[edgeSel].margin, set: v => edgeSet("margin", v) },
        { hid: "layout.opacity", group: edgeGroup, label: "Opacity", kind: "number", min: 0, max: 1, step: 0.05, get: () => prof.edges[edgeSel].opacity, set: v => edgeSet("opacity", v) },
        { hid: "layout.autohide", group: edgeGroup, label: "Autohide", kind: "choice", choices: LayoutJs.AUTOHIDE, get: () => prof.edges[edgeSel].autohide, set: v => edgeSet("autohide", v) },
        { hid: "layout.start", group: edgeGroup, label: "Start", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.edges[edgeSel].start, set: v => edgeSet("start", v) },
        { hid: "layout.center", group: edgeGroup, label: "Center", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.edges[edgeSel].center, set: v => edgeSet("center", v) },
        { hid: "layout.end", group: edgeGroup, label: "End", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.edges[edgeSel].end, set: v => edgeSet("end", v) }
    ]
    readonly property var sideRows: [
        monitorRow,
        { hid: "side.mode", group: "Sidebar", label: "Sidebar", kind: "choice", choices: LayoutJs.SIDEBAR_MODES, get: () => prof.sidebar.mode, set: v => secSet("sidebar", "mode", v) },
        { hid: "side.side", group: "Sidebar", label: "Side", kind: "choice", choices: ["left", "right"], get: () => prof.sidebar.side, set: v => secSet("sidebar", "side", v) },
        { hid: "side.width", group: "Sidebar", label: "Width", kind: "number", min: 200, max: 900, step: 10, get: () => prof.sidebar.width, set: v => secSet("sidebar", "width", v) },
        { hid: "side.look", group: "Sidebar // Look", label: "Look", kind: "choice", choices: LayoutJs.SIDEBAR_LOOKS, get: () => prof.sidebar.look, set: v => secSet("sidebar", "look", v) },
        { hid: "side.arrange", group: "Sidebar // Look", label: "Arranged as", kind: "choice", choices: LayoutJs.SIDEBAR_ARRANGE, get: () => prof.sidebar.arrange || "column", set: v => secSet("sidebar", "arrange", v) },
        { hid: "side.card", group: "Sidebar // Look", label: "Cards", kind: "choice", choices: LayoutJs.CARD_LOOKS, get: () => prof.sidebar.card, set: v => secSet("sidebar", "card", v) },
        { hid: "side.widgets", group: "Sidebar", label: "Widgets", kind: "widgets", kit: true, catalog: LayoutJs.ALL_KIT, get: () => prof.sidebar.widgets, set: v => secSet("sidebar", "widgets", v) }
    ]
    readonly property var dockRows: [
        monitorRow,
        { hid: "dock.mode", group: "Dock", label: "Dock", kind: "choice", choices: LayoutJs.DOCK_MODES, get: () => prof.dock.mode, set: v => secSet("dock", "mode", v) },
        { hid: "dock.edge", group: "Dock", label: "Edge", kind: "choice", choices: LayoutJs.EDGES, get: () => prof.dock.edge, set: v => secSet("dock", "edge", v) },
        { hid: "dock.iconSize", group: "Dock", label: "Icon size", kind: "number", min: 16, max: 128, step: 2, get: () => prof.dock.iconSize, set: v => secSet("dock", "iconSize", v) },
        { hid: "dock.running", group: "Dock", label: "Running apps", kind: "bool", get: () => prof.dock.running, set: v => secSet("dock", "running", v) },
        { hid: "dock.launcher", group: "Dock", label: "Launcher button", kind: "bool", get: () => prof.dock.launcher, set: v => secSet("dock", "launcher", v) },
        { hid: "dock.pinned", group: "Dock", label: "Pinned apps", kind: "text", get: () => prof.dock.pinned.join(", "), set: v => secSet("dock", "pinned", v.split(",").map(x => x.trim()).filter(x => x)) },
        { hid: "dock.shape", group: "Dock // Look", label: "Shape", kind: "choice", choices: LayoutJs.DOCK_SHAPES, get: () => prof.dock.shape, set: v => secSet("dock", "shape", v) },
        { hid: "dock.tone", group: "Dock // Look", label: "Colors", kind: "choice", choices: LayoutJs.DOCK_TONES, get: () => prof.dock.tone, set: v => secSet("dock", "tone", v) },
        { hid: "dock.align", group: "Dock // Look", label: "Position", kind: "choice", choices: LayoutJs.SLOTS, get: () => prof.dock.align, set: v => secSet("dock", "align", v) },
        { hid: "dock.look", group: "Dock // Look", label: "Look", kind: "choice", choices: LayoutJs.LOOKS, get: () => prof.dock.look, set: v => secSet("dock", "look", v) },
        { hid: "dock.cell", group: "Dock // Look", label: "Icon cells", kind: "choice", choices: LayoutJs.DOCK_CELLS, get: () => prof.dock.cell, set: v => secSet("dock", "cell", v) },
        { hid: "dock.marker", group: "Dock // Look", label: "Open marker", kind: "choice", choices: LayoutJs.DOCK_MARKS, get: () => prof.dock.marker, set: v => secSet("dock", "marker", v) },
        { hid: "dock.hover", group: "Dock // Look", label: "Hover", kind: "choice", choices: LayoutJs.DOCK_HOVER, get: () => prof.dock.hover, set: v => secSet("dock", "hover", v) },
        { hid: "dock.start", group: "Dock // Widgets", label: "Before icons", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.dock.start, set: v => secSet("dock", "start", v) },
        { hid: "dock.end", group: "Dock // Widgets", label: "After icons", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.dock.end, set: v => secSet("dock", "end", v) }
    ]
    readonly property var deskRows: [
        monitorRow,
        { hid: "desk.widgets", group: "Desktop", label: "Desktop widgets", kind: "widgets", kit: true, place: "desktop", catalog: LayoutJs.ALL_KIT, get: () => prof.desktop, set: v => patchLayout((l, o) => o.desktop = v) },
        { hid: "desk.move", group: "Desktop", label: "Move widgets", kind: "bool", get: () => !!panels && panels.desktopEdit, set: v => { if (panels) panels.desktopEdit = v; if (v) open = false; return []; } }
    ]
    function tRow(label, key, min, max, step, group) { return { hid: "timings." + key, group: group, label: label, kind: "number", min: min, max: max, step: step, get: () => Config.timings[key], set: v => timingSet(key, v) }; }
    readonly property var timingRows: [
        { hid: "look.intensity", group: "Motion", label: "Motion", kind: "choice", choices: Config.intensities, get: () => Config.fileConfig.intensity, set: v => Config.save({ intensity: v }) },
        tRow("Speed", "speed", 0.25, 4, 0.05, "Motion"),
        tRow("Quick moves", "fast", 0, 3000, 10, "Motion"), tRow("Ordinary moves", "base", 0, 3000, 10, "Motion"),
        tRow("Big moves", "slow", 0, 3000, 10, "Motion"), tRow("Stagger", "stagger", 0, 1000, 5, "Motion"),
        { hid: "timings.glitch", group: "Motion", label: "Glitch + flash", kind: "bool", get: () => Config.timings.glitch, set: v => timingSet("glitch", v) },
        { hid: "timings.boot", group: "Motion", label: "Boot sequence", kind: "choice", choices: ["always", "once", "never"], get: () => Config.timings.boot, set: v => timingSet("boot", v) },
        tRow("Hide bars again after", "autohide", 0, 10000, 50, "Bars")
    ]
    readonly property var windowRows: [
        { hid: "screens.targets", group: "Windows", label: "Focus brackets", kind: "bool", get: () => Config.screens.targets, set: v => screenSet(["targets"], v) },
        { hid: "screens.veil", group: "Windows", label: "Halftone on others", kind: "bool", get: () => Config.screens.veil, set: v => screenSet(["veil"], v) },
        { hid: "screens.frame", group: "Windows", label: "Screen frame", kind: "choice", choices: Config.screenChoices.frame, get: () => Config.screens.frame, set: v => screenSet(["frame"], v) },
        { hid: "screens.outline", group: "Windows", label: "Window outline", kind: "choice", choices: Config.screenChoices.outline, get: () => Config.screens.outline, set: v => screenSet(["outline"], v) },
        { hid: "screens.wsLabels", group: "Workspaces", label: "Workspace names", kind: "choice", choices: Config.screenChoices.wsLabels, get: () => Config.screens.wsLabels, set: v => screenSet(["wsLabels"], v) },
        { hid: "screens.wsLook", group: "Workspaces", label: "Workspace look", kind: "choice", choices: Config.screenChoices.wsLook, get: () => Config.screens.wsLook, set: v => screenSet(["wsLook"], v) },
        { hid: "screens.hud", group: "Workspaces", label: "Workspace band", kind: "bool", get: () => Config.screens.hud, set: v => screenSet(["hud"], v) },
        tRow("Workspace band stays", "hud", 100, 20000, 100, "Workspaces"),
        { hid: "screens.rail", group: "Overview", label: "Readings in overview", kind: "bool", get: () => Config.screens.rail, set: v => screenSet(["rail"], v) }
    ]
    readonly property var alertRows: [
        { hid: "screens.toast", group: "Popups", label: "Popup look", kind: "choice", choices: Config.screenChoices.toast, get: () => Config.screens.toast, set: v => screenSet(["toast"], v) },
        { hid: "screens.corner", group: "Popups", label: "Popup corner", kind: "choice", choices: ["topLeft", "topRight", "bottomLeft", "bottomRight"], get: () => Config.screens.notifications.corner, set: v => screenSet(["notifications", "corner"], v) },
        { hid: "screens.max", group: "Popups", label: "Max popups", kind: "number", min: 1, max: 10, step: 1, get: () => Config.screens.notifications.max, set: v => screenSet(["notifications", "max"], v) },
        tRow("Popup stays", "notification", 1000, 120000, 500, "Popups"),
        { hid: "screens.breaking", group: "Critical", label: "Critical band", kind: "bool", get: () => Config.screens.breaking, set: v => screenSet(["breaking"], v) },
        tRow("Critical band runs", "breaking", 500, 20000, 100, "Critical")
    ].concat(fRows("gameMode"), fRows("notifs"))
    readonly property var meterRows: [
        { hid: "screens.meter", group: "Meter", label: "Meter look", kind: "choice", choices: Config.screenChoices.meter, get: () => Config.screens.meter, set: v => screenSet(["meter"], v) },
        { hid: "screens.osd", group: "Meter", label: "Volume meter", kind: "choice", choices: ["top", "bottom", "off"], get: () => Config.screens.osd.position, set: v => screenSet(["osd", "position"], v) },
        tRow("Meter stays", "osd", 300, 20000, 100, "Meter")
    ].concat(fRows("audio"), fRows("brightness"))

    readonly property var lookRows: [
        { hid: "look.channel", group: "Colors", key: "channel",    label: "Channel",          kind: "choice", choices: Config.channels },
        { hid: "look.intensity", group: "Colors", key: "intensity",  label: "Motion",           kind: "choice", choices: Config.intensities },
        { hid: "look.source", group: "Colors", key: "source",     label: "Colors from",      kind: "choice", choices: ["channel", "wallpaper"] },
        { hid: "look.main", group: "Colors", key: "main",       label: "Main color",       kind: "color" },
        { hid: "look.accent", group: "Colors", key: "accent",     label: "Accent color",     kind: "color" },
        { hid: "look.bg", group: "Colors", key: "bg",         label: "Background color", kind: "color" },
        { hid: "look.ink", group: "Colors", key: "ink",        label: "Text color",       kind: "color" },
        { hid: "look.alarm", group: "Colors", key: "alarm",      label: "Alarm color",      kind: "color" },
        { hid: "look.wallpaperDir", group: "Wallpaper", key: "wallpaperDir", label: "Wallpaper folder", kind: "text" },
        { hid: "look.wallpaper", group: "Wallpaper", key: "wallpaper",  label: "Wallpaper",        kind: "wallpaper" },
        { hid: "look.background", group: "Wallpaper", key: "background", label: "Draw wallpaper",   kind: "bool" },
        { hid: "look.clipboard", group: "Extras", key: "clipboard",  label: "Clipboard history", kind: "bool" },
        { hid: "look.appTheme", group: "Extras", key: "appTheme",   label: "Theme other apps", kind: "bool" },
        { hid: "look.calendar", group: "Extras", key: "calendar",   label: "Calendar events",  kind: "bool" },
        { hid: "look.terminal", group: "Extras", key: "terminal",   label: "Terminal",         kind: "text" }
    ]

    function value(r) {
        if (r.get) { Config.fileConfig; return r.get(); }
        const c = Config.fileConfig;
        if (r.kind === "color") return c.colors[r.key] || "";
        if (r.key === "source") return c.colors.source;
        if (r.key === "wallpaper") return c.colors.wallpaper || "";
        return c[r.key];
    }
    function wname(w) { return (typeof w === "string" ? w : w.id).replace(/([A-Z])/g, " $1").toUpperCase(); }
    // a value as a person reads it ("15 MIN", "TOP RIGHT", "NEVER"); v defaults to the current one
    function shown(r, v) {
        if (v === undefined) v = value(r);
        if (r.show) return r.show(v);
        if (r.kind === "widgets" || r.kind === "apps") return v.length ? v.map(wname).join(" · ") : "EMPTY";
        if (r.key === "appTheme" && v) return "ON · " + AppTheme.summary;
        if (r.kind === "color") return v ? v.toUpperCase() : "AUTO";
        if (r.kind === "wallpaper") return v ? v.split("/").pop() : "NONE";
        return SetJs.human(r.hid, r.kind, v);
    }
    function groupOf(r) { return r ? (typeof r.group === "function" ? r.group() : r.group || "") : ""; }
    // Del puts these back to automatic
    function clearable(r) { return !!r && (r.kind === "color" || r.kind === "text" || r.kind === "wallpaper") && !r.set; }
    function changes(r, v) {
        if (r.kind === "color" || r.key === "source" || r.key === "wallpaper") {
            const o = {}; o[r.key === "source" ? "source" : r.key] = v; return { colors: o };
        }
        const o = {}; o[r.key] = v; return o;
    }
    function write(r, v) {
        const before = shown(r);
        const w = r.set ? r.set(v) : Config.save(changes(r, v));
        flash = w.length ? "REFUSED // " + w[0].toUpperCase() : (r.view ? "NOW EDITING // " : "SAVED // ") + r.label.toUpperCase() + " // " + before + " ▶ " + shown(r, v);
        cut.cut(2);
        rowHit();
    }
    // widget lists: one change to a copy of the list, then save it
    function listEdit(r, fn) { const l = value(r).slice(); fn(l); write(r, l); }
    function chipName(w) { const lk = LayoutJs.widgetLook(w); return wname(w) + (lk ? " · " + lk.toUpperCase() : ""); }
    // bar widgets take a look of their own over the bar's (mix and match); kit widgets only where they have styles
    function looksFor(r, w) { return !r.kit || !!LayoutJs.KIT_STYLES[LayoutJs.widgetId(w)]; }
    function textOk(r, t) {
        if (r.kind === "color" && t !== "" && !PaletteJs.isColor(t)) { flash = "REFUSED // USE #RRGGBB OR #AARRGGBB"; cut.cut(2); return false; }
        return true;
    }
    // a menu next to `item`: the row's choices, each with what it does
    function openMenu(item, items, w) {
        const p = item.mapToItem(sheet, 0, item.height + 4);
        menu = { x: p.x, y: p.y, w: Math.max(w || 0, item.width), items: items };
    }
    function choiceMenu(item, r) {
        const v = value(r);
        openMenu(item, r.choices.map(c => ({ label: r.show ? r.show(c) : SetJs.human(r.hid, "choice", c), note: SetJs.about(r.hid, c), on: c === v, act: () => write(r, c) })), 380);
    }
    function chipMenu(item, r, i) {
        const l = value(r), w = l[i], items = [];
        LayoutJs.widgetOptions(w, r.place || (r.kit ? "side" : "bar")).forEach(o => {
            const cur = typeof w === "object" ? w[o.key] : undefined;
            items.push({ label: SetJs.optionLabel(o.key) + " ▸ " + SetJs.optionValue(o.key, cur, w), note: SetJs.help("widget." + o.key).help, act: () => Qt.callLater(optionMenu, item, r, i, o) });
        });
        if (i > 0) items.push({ label: "◄ MOVE LEFT", note: "", act: () => listEdit(r, x => { const t = x[i]; x[i] = x[i - 1]; x[i - 1] = t; }) });
        if (i < l.length - 1) items.push({ label: "MOVE RIGHT ►", note: "", act: () => listEdit(r, x => { const t = x[i]; x[i] = x[i + 1]; x[i + 1] = t; }) });
        items.push({ label: "REMOVE", note: "Takes it off; add it again with +.", alarm: true, act: () => listEdit(r, x => x.splice(i, 1)) });
        openMenu(item, items, 300);
    }
    // one option of one widget: its default, then every value
    function optionMenu(item, r, i, o) {
        const w = value(r)[i], cur = typeof w === "object" ? w[o.key] : undefined;
        openMenu(item, [undefined].concat(o.values).map(v => ({
            label: SetJs.optionValue(o.key, v, w), note: v === undefined ? "" : SetJs.optionAbout(o.key, v, w), on: v === cur,
            act: () => listEdit(r, x => x[i] = LayoutJs.setOption(x[i], o.key, v))
        })), 380);
    }
    function addMenu(item, r) {
        const kit = !!r.kit;     // a flag: the catalog object is copied on its way through the row, so === never matches
        openMenu(item, LayoutJs.addGroups(kit ? "kit" : "bar").map(g => ({ label: g[0].toUpperCase() + " ▸", note: g[1].length + " widgets", act: () => Qt.callLater(groupMenu, item, r, g[1], kit) })), 300);
    }
    function groupMenu(item, r, ids, kit) {
        openMenu(item, ids.map(id => ({ label: wname(id), note: SetJs.widgetAbout(id, kit), act: () => listEdit(r, x => x.push(id)) })), 420);
    }
    function pickWallpaper() {
        if (wallFiles.count === 0) return;
        const p = wallFiles.get(pickIndex, "filePath");
        mode = "";
        // picking a wallpaper means "show it": turn on drawing too (it is off when another tool owned the desktop)
        const before = Config.colors.wallpaper ? Config.colors.wallpaper.split("/").pop() : "NONE";
        const w = Config.save({ colors: { wallpaper: p }, background: true });
        flash = w.length ? "REFUSED // " + w[0].toUpperCase() : "SAVED // WALLPAPER // " + before + " ▶ " + p.split("/").pop();
        cut.cut(2);
        rowHit();
    }

    // ── controls ──
    // a choice: the value now in a box; click for the menu of every option with what it does
    component ChoiceBox: Rectangle {
        id: cb
        required property var row
        implicitWidth: 260; implicitHeight: 34
        color: cbHover.containsMouse ? Qt.alpha(Theme.main, 0.12) : Qt.alpha(Theme.bg, 0.6)
        border.color: Theme.main
        MText {
            anchors { left: parent.left; leftMargin: 12; right: arrow.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            raw: root.shown(cb.row); maxLength: 80
            font.family: Theme.micro; font.pixelSize: 12; font.letterSpacing: 1
        }
        MText { id: arrow; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "▾"; color: Theme.main }
        MouseArea {
            id: cbHover
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: root.choiceMenu(cb, cb.row)
            onWheel: wheel => { const c = cb.row.choices, i = c.indexOf(root.value(cb.row)); root.write(cb.row, c[(i + (wheel.angleDelta.y > 0 ? c.length - 1 : 1)) % c.length]); }
        }
    }
    component Switch: Rectangle {
        id: sw
        required property var row
        readonly property bool on: !!root.value(row)
        implicitWidth: 58; implicitHeight: 28
        color: on ? Theme.main : "transparent"
        border.color: on ? Theme.main : Qt.alpha(Theme.ink, 0.5)
        Rectangle {
            width: 20; height: 20; y: 4
            x: sw.on ? sw.width - width - 4 : 4
            color: sw.on ? Theme.bg : Qt.alpha(Theme.ink, 0.7)
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.write(sw.row, !sw.on) }
    }
    // a number: drag or click along the track, scroll for one step, the value read out beside it
    component Slider: Row {
        id: sl
        required property var row
        readonly property real v: Number(root.value(row)) || 0
        readonly property real f: (v - row.min) / Math.max(1e-9, row.max - row.min)
        spacing: 12
        Item {
            width: 200; height: 28
            Rectangle { y: 13; width: parent.width; height: 2; color: Qt.alpha(Theme.main, 0.3) }
            Rectangle { y: 13; width: parent.width * sl.f; height: 2; color: Theme.main }
            Rectangle { x: parent.width * sl.f - 6; y: 6; width: 12; height: 16; color: Theme.ink }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                function at(mx) {
                    const r = sl.row, raw = r.min + Math.max(0, Math.min(1, mx / width)) * (r.max - r.min);
                    return Math.round(Math.round(raw / r.step) * r.step * 1000) / 1000;
                }
                onPressed: mouse => root.write(sl.row, at(mouse.x))
                onPositionChanged: mouse => { if (pressed) { const n = at(mouse.x); if (n !== sl.v) root.write(sl.row, n); } }
                onWheel: wheel => root.write(sl.row, SetJs.nextValue(sl.row, sl.v, wheel.angleDelta.y > 0 ? 1 : -1))
            }
        }
        MText { anchors.verticalCenter: parent.verticalCenter; width: 90; raw: root.shown(sl.row); maxLength: 30; font.family: Theme.micro; font.pixelSize: 12 }
    }
    // text and colors: type, Enter saves; × puts it back to automatic
    component Field: Row {
        id: fd
        required property var row
        spacing: 8
        Rectangle {
            visible: fd.row.kind === "color"
            width: 34; height: 34
            color: PaletteJs.isColor(input.text) ? input.text : "transparent"
            border.color: Qt.alpha(Theme.ink, 0.4)
        }
        Rectangle {
            width: fd.row.kind === "color" ? 160 : 260; height: 34
            color: Qt.alpha(Theme.bg, 0.6)
            border.color: input.activeFocus ? Theme.accent : Theme.main
            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Theme.ink; selectionColor: Theme.main; selectedTextColor: Theme.bg
                font.family: Theme.mono; font.pixelSize: 13
                maximumLength: fd.row.kind === "color" ? 9 : 400
                text: String(root.value(fd.row) ?? "")
                onAccepted: { const t = text.trim(); if (root.textOk(fd.row, t)) root.write(fd.row, t); focus = false; }
                Keys.onEscapePressed: { text = String(root.value(fd.row) ?? ""); focus = false; }
            }
            MText {
                visible: !input.text && !input.activeFocus
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                raw: "auto: " + (SetJs.help(fd.row.hid).auto || "default"); maxLength: 80
                color: Qt.alpha(Theme.ink, 0.4); font.pixelSize: 12
            }
        }
        Chip { visible: root.clearable(fd.row) && !!root.value(fd.row); anchors.verticalCenter: parent.verticalCenter; label: "×"; onClicked: root.write(fd.row, "") }
    }
    // a bar zone or a widget column: the widgets as chips, + adds one
    component Zone: Flow {
        id: zn
        required property var row
        readonly property var list: root.value(row) || []
        spacing: 6
        Repeater {
            model: zn.list
            Rectangle {
                id: chip
                required property var modelData
                required property int index
                width: chipText.implicitWidth + 22; height: 30
                color: chipHover.containsMouse ? Qt.alpha(Theme.main, 0.18) : Qt.alpha(Theme.bg, 0.6)
                border.color: zn.row.chipName ? (Privacy.accountNote(modelData) ? Theme.alarm : Theme.main) : LayoutJs.widgetLook(modelData) ? Theme.accent : Theme.main
                MText { id: chipText; anchors.centerIn: parent; raw: zn.row.chipName ? zn.row.chipName(chip.modelData) : root.chipName(chip.modelData); maxLength: 60; font.family: Theme.micro; font.pixelSize: 11 }
                MouseArea {
                    id: chipHover
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: zn.row.chipMenu ? zn.row.chipMenu(chip, chip.index) : root.chipMenu(chip, zn.row, chip.index)
                    onWheel: wheel => { if (!zn.row.chipMenu && root.looksFor(zn.row, chip.modelData)) root.listEdit(zn.row, x => x[chip.index] = LayoutJs.stepLook(x[chip.index], wheel.angleDelta.y > 0 ? -1 : 1)); }
                }
            }
        }
        Rectangle {
            id: plus
            width: 30; height: 30
            color: plusHover.containsMouse ? Theme.main : "transparent"
            border.color: Theme.main
            MText { anchors.centerIn: parent; text: "+"; font.pixelSize: 16; color: plusHover.containsMouse ? Theme.bg : Theme.main }
            MouseArea { id: plusHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: zn.row.addMenu ? zn.row.addMenu(plus) : root.addMenu(plus, zn.row) }
        }
    }

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    property real life: open ? 1 : 0
    Behavior on life { NumberAnimation { duration: Theme.dur(root.open ? Theme.tBase : Theme.tFast); easing.type: Easing.OutCubic } }
    visible: open || life > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: side ? ExclusionMode.Normal : ExclusionMode.Ignore      // the side panel sits beside the bars, not over them
    WlrLayershell.namespace: "mrthn-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // side panel: only the panel takes clicks, the desktop beside it stays usable. Full mode has no
    // mask (a Region without an item is empty and would let every click through).
    mask: root.side ? sideMask : null
    Region { id: sideMask; item: sheet }

    function toggle() { open = !open; }
    onOpenChanged: {
        mode = ""; flash = ""; menu = null; query = "";
        if (open && panels) panels.desktopEdit = false;
        if (open) keys.forceActiveFocus();
    }

    FolderListModel {
        id: wallFiles
        folder: root.open ? "file://" + Config.wallpaperDir.split("/").map(encodeURIComponent).join("/") : ""
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    MouseArea { anchors.fill: parent; enabled: !root.side; onClicked: if (root.menu) root.menu = null; else root.open = false }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.open
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Escape) {
                if (root.menu) root.menu = null;
                else if (root.mode === "pick") root.mode = "";
                else if (root.query) root.query = "";
                else root.open = false;
            } else if (root.mode === "pick" && wallFiles.count) {
                const n = wallFiles.count, cols = grid.columns;
                if (k === Qt.Key_Return || k === Qt.Key_Enter) root.pickWallpaper();
                else if (k === Qt.Key_Right) root.pickIndex = Math.min(n - 1, root.pickIndex + 1);
                else if (k === Qt.Key_Left) root.pickIndex = Math.max(0, root.pickIndex - 1);
                else if (k === Qt.Key_Down) root.pickIndex = Math.min(n - 1, root.pickIndex + cols);
                else if (k === Qt.Key_Up) root.pickIndex = Math.max(0, root.pickIndex - cols);
                else return;
            } else if (k === Qt.Key_Tab) root.page = (root.page + 1) % root.pages.length;
            else if (k === Qt.Key_Backtab) root.page = (root.page + root.pages.length - 1) % root.pages.length;
            else if (event.text && event.text.charCodeAt(0) > 32 && !(event.modifiers & Qt.ControlModifier)) { search.forceActiveFocus(); search.text += event.text; }
            else return;
            event.accepted = true;
        }
    }

    // the window itself: the whole screen (centered sheet) or a panel on the right
    Rectangle {
        id: sheet
        readonly property real full: Math.min(root.width - 80, 1500)
        width: root.side ? Math.min(660, root.width * 0.45) : full
        height: root.side ? root.height - 24 : Math.min(root.height - 80, 1000)
        x: root.side ? root.width - width - 12 + (1 - root.life) * 60 : (root.width - width) / 2
        y: root.side ? 12 : (root.height - height) / 2 + (1 - root.life) * 20
        opacity: root.life
        color: Qt.alpha(Theme.bg, root.side ? 0.95 : 0.98)
        border.color: Qt.alpha(Theme.main, 0.5)
        MouseArea { anchors.fill: parent; onClicked: { root.menu = null; keys.forceActiveFocus(); } }

        // ── categories ──
        Column {
            id: rail
            x: 18; y: 18
            width: root.side ? 170 : 250
            spacing: 4
            Headline { text: "Settings"; font.pixelSize: root.side ? 20 : 34 }
            Item { width: 1; height: 8 }
            Rectangle {
                width: parent.width; height: 34
                color: "transparent"; border.color: search.activeFocus ? Theme.accent : Qt.alpha(Theme.main, 0.6)
                TextInput {
                    id: search
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true; maximumLength: 60
                    color: Theme.ink; font.family: Theme.mono; font.pixelSize: 13
                    text: root.query
                    onTextChanged: root.query = text
                    Keys.onEscapePressed: { root.query = ""; keys.forceActiveFocus(); }
                }
                MText { visible: !search.text; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "Search settings"; color: Qt.alpha(Theme.ink, 0.45); font.pixelSize: 12 }
            }
            Item { width: 1; height: 8 }
            Repeater {
                model: root.pages
                Rectangle {
                    id: cat
                    required property string modelData
                    required property int index
                    readonly property bool sel: !root.query && root.page === index
                    width: rail.width; height: 32
                    color: sel ? Theme.main : catHover.containsMouse ? Qt.alpha(Theme.main, 0.15) : "transparent"
                    MText {
                        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        text: cat.modelData.toUpperCase()
                        font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 13
                        color: cat.sel ? Theme.bg : Theme.ink
                    }
                    MouseArea { id: catHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.query = ""; root.page = cat.index; root.mode = ""; root.menu = null; } }
                }
            }
        }
        // full screen or side panel, and where the file lives
        Column {
            anchors { left: rail.left; bottom: parent.bottom; bottomMargin: 18 }
            width: rail.width
            spacing: 6
            MText { text: "WINDOW"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
            Row {
                Repeater {
                    model: [["full", "FULL"], ["side", "SIDE"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool sel: (modelData[0] === "side") === root.side
                        width: rail.width / 2; height: 28
                        color: sel ? Theme.main : "transparent"; border.color: Theme.main
                        MText { anchors.centerIn: parent; text: parent.modelData[1]; font.family: Theme.micro; font.pixelSize: 11; color: parent.sel ? Theme.bg : Theme.main }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.save({ settingsPanel: { mode: parent.modelData[0] } }) }
                    }
                }
            }
            MText { width: parent.width; raw: Config.path; maxLength: 200; elide: Text.ElideMiddle; font.family: Theme.micro; font.pixelSize: 9; color: Qt.alpha(Theme.ink, 0.45) }
        }

        // ── the picked category ──
        Item {
            id: content
            x: rail.x + rail.width + (root.side ? 18 : 36)
            y: 18
            width: sheet.width - x - 18
            height: sheet.height - 36
            readonly property bool narrow: width < 720
            visible: root.mode === ""

            Headline { id: pageHead; text: root.query ? "Search" : root.pages[root.page]; font.pixelSize: root.side ? 26 : 34 }
            MText {
                id: pageNote
                anchors { top: pageHead.bottom; topMargin: 4 }
                width: parent.width
                wrapMode: Text.Wrap
                raw: root.query ? (root.rows.length ? root.rows.length + " settings match “" + root.query + "”." : "Nothing matches “" + root.query + "”.") : SetJs.PAGES[root.page]
                maxLength: 300
                color: Qt.alpha(Theme.ink, 0.65)
            }
            MText {
                id: flashLine
                anchors { top: pageNote.bottom; topMargin: 6 }
                width: parent.width
                raw: root.flash; maxLength: 200
                font.family: Theme.micro; font.pixelSize: 10
                color: root.flash.indexOf("REFUSED") === 0 ? Theme.alarm : Theme.main
            }
            Flickable {
                id: flick
                anchors { top: flashLine.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                contentHeight: rowsCol.implicitHeight + 40
                boundsBehavior: Flickable.StopAtBounds
                onContentYChanged: root.menu = null
                Column {
                    id: rowsCol
                    width: flick.width
                    spacing: 0
                    Repeater {
                        model: root.rows
                        Item {
                            id: line
                            required property var modelData
                            required property int index
                            readonly property var r: modelData
                            readonly property string grp: root.groupOf(r)
                            readonly property bool newGroup: index === 0 || root.groupOf(root.rows[index - 1]) !== grp
                            readonly property bool wide: r.kind === "widgets" || r.kind === "apps" || content.narrow
                            readonly property string now: r.kind === "choice" || r.kind === "bool" || r.kind === "status" ? SetJs.about(r.hid, root.value(r)) : ""
                            width: rowsCol.width
                            height: (newGroup ? 40 : 0) + body.height + 20
                            MText {
                                visible: line.newGroup
                                y: 14
                                raw: line.grp.toUpperCase(); maxLength: 60
                                font.family: Theme.micro; font.pixelSize: 11; font.letterSpacing: 2
                                color: Theme.main
                            }
                            Rectangle { visible: line.newGroup; y: 34; width: parent.width; height: 1; color: Qt.alpha(Theme.main, 0.35) }
                            Item {
                                id: body
                                y: (line.newGroup ? 40 : 0) + 10
                                width: parent.width
                                height: line.wide ? text.height + 10 + ctl.height : Math.max(text.height, ctl.height)
                                Column {
                                    id: text
                                    width: line.wide ? parent.width : parent.width - ctl.width - 24
                                    spacing: 3
                                    MText { width: parent.width; raw: line.r.label; maxLength: 80; font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 15 }
                                    MText { width: parent.width; wrapMode: Text.Wrap; raw: SetJs.help(line.r.hid).help || (line.r.view ? "Picks what the settings below change." : ""); maxLength: 300; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.6) }
                                    MText { visible: line.now !== ""; width: parent.width; wrapMode: Text.Wrap; raw: "Now: " + line.now; maxLength: 300; font.pixelSize: 12; color: Theme.main }
                                }
                                Loader {
                                    id: ctl
                                    x: line.wide ? 0 : parent.width - width
                                    y: line.wide ? text.height + 10 : 0
                                    width: line.r.kind === "widgets" || line.r.kind === "apps" ? parent.width : implicitWidth
                                    sourceComponent: ({ choice: choiceC, bool: switchC, number: sliderC, text: fieldC, color: fieldC, widgets: zoneC, apps: zoneC, wallpaper: wallC, status: statusC, button: buttonC })[line.r.kind] || null
                                    Component { id: choiceC; ChoiceBox { row: line.r } }
                                    Component { id: switchC; Switch { row: line.r } }
                                    Component { id: sliderC; Slider { row: line.r } }
                                    Component { id: fieldC; Field { row: line.r } }
                                    Component { id: zoneC; Zone { row: line.r; width: body.width } }
                                    Component {
                                        id: statusC
                                        // in an Item: the Loader would squeeze a bare text to the 0 px it starts with
                                        Item {
                                            implicitWidth: word.implicitWidth; implicitHeight: word.implicitHeight
                                            MText { id: word; raw: root.shown(line.r); maxLength: 80; font.family: Theme.micro; font.pixelSize: 12; color: line.now ? Theme.alarm : Theme.main }
                                        }
                                    }
                                    Component { id: buttonC; Chip { label: line.r.button ? line.r.button() : "OPEN"; onClicked: line.r.act() } }
                                    Component {
                                        id: wallC
                                        Rectangle {
                                            implicitWidth: 260; implicitHeight: 110
                                            color: "transparent"; border.color: Theme.main
                                            Image {
                                                anchors { fill: parent; margins: 3; bottomMargin: 26 }
                                                source: Config.wallpaper ? "file://" + Config.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
                                                sourceSize: Qt.size(320, 180); fillMode: Image.PreserveAspectCrop; asynchronous: true
                                            }
                                            MText { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 } raw: "CHANGE · " + root.shown(line.r); maxLength: 80; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.mode = "pick"; root.pickIndex = Math.max(0, wallFiles.indexOf("file://" + Config.wallpaper)); keys.forceActiveFocus(); } }
                                        }
                                    }
                                }
                            }
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(Theme.ink, 0.07) }
                        }
                    }
                }
            }
        }

        // ── wallpaper picker: the folder's images as a grid; click one to use it ──
        Item {
            visible: root.mode === "pick"
            x: content.x; y: content.y; width: content.width; height: content.height

            Row {
                id: pickHead
                spacing: 14
                Chip { anchors.verticalCenter: parent.verticalCenter; label: "◄ BACK"; onClicked: root.mode = "" }
                Headline { text: "Wallpaper"; font.pixelSize: root.side ? 26 : 34 }
            }
            MText {
                id: pickNote
                anchors { top: pickHead.bottom; topMargin: 4 }
                width: parent.width
                raw: wallFiles.count + " images in " + Config.wallpaperDir + ". Click one to use it."
                maxLength: 300
                color: Qt.alpha(Theme.ink, 0.65)
            }
            // the colors the pointed-at image would give (colors from wallpaper)
            ColorQuantizer {
                id: previewQ
                source: root.mode === "pick" && wallFiles.count ? "file://" + String(wallFiles.get(root.pickIndex, "filePath")).split("/").map(encodeURIComponent).join("/") : ""
                depth: 4
                rescaleSize: 128
            }
            Row {
                id: pal
                readonly property var p: PaletteJs.fromSwatches(previewQ.colors)
                anchors { top: pickNote.bottom; topMargin: 8 }
                spacing: 4
                MText { anchors.verticalCenter: parent.verticalCenter; text: Config.colorSource === "wallpaper" ? "COLORS  " : "COLORS IF FROM WALLPAPER  "; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
                Repeater {
                    model: ["bg", "main", "accent", "ink"]
                    Rectangle { required property string modelData; width: 40; height: 18; color: pal.p ? pal.p[modelData] : "transparent"; border.color: Qt.alpha(Theme.ink, 0.4) }
                }
            }
            MText {
                visible: wallFiles.count === 0
                anchors.centerIn: parent
                raw: "No images in " + Config.wallpaperDir + ". Set the folder under Wallpaper."
                maxLength: 300
                color: Theme.alarm
            }
            GridView {
                id: grid
                readonly property int columns: Math.max(1, Math.floor(width / cellWidth))
                anchors { top: pal.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                cellWidth: root.side ? 230 : 280; cellHeight: root.side ? 150 : 180
                model: wallFiles
                currentIndex: root.pickIndex
                highlightFollowsCurrentItem: false
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
                delegate: Item {
                    id: tile
                    required property int index
                    required property string filePath
                    required property string fileName
                    readonly property bool sel: index === root.pickIndex
                    readonly property bool inUse: !!Config.colors.wallpaper && filePath === Config.wallpaper
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors { fill: parent; margins: tile.sel ? 2 : 8 }
                        Behavior on anchors.margins { NumberAnimation { duration: Theme.dur(Theme.tFast) } }
                        color: Theme.bg
                        border.color: tile.inUse ? Theme.main : tile.sel ? Theme.accent : Qt.alpha(Theme.main, 0.35)
                        border.width: tile.sel || tile.inUse ? 3 : 1
                        Image {
                            anchors { fill: parent; margins: 3; bottomMargin: 24 }
                            source: "file://" + tile.filePath.split("/").map(encodeURIComponent).join("/")
                            sourceSize: Qt.size(320, 180)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                        }
                        MText {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 5 }
                            raw: (tile.inUse ? "IN USE · " : "") + tile.fileName
                            maxLength: 120
                            font.family: Theme.micro; font.pixelSize: 10
                            color: tile.sel ? Theme.accent : Theme.ink
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // pointing selects (the colors follow); only a real move counts, so arrow keys win when tiles scroll under a still pointer
                        onPositionChanged: mouse => { const p = mapToItem(null, mouse.x, mouse.y); if (p.x !== root.hoverAt.x || p.y !== root.hoverAt.y) { root.hoverAt = p; root.pickIndex = tile.index; } }
                        onClicked: { root.pickIndex = tile.index; root.pickWallpaper(); }
                    }
                }
            }
        }

        // ── the open menu, over everything in the sheet ──
        Rectangle {
            id: menuBox
            visible: !!root.menu
            z: 100
            readonly property var m: root.menu || ({ x: 0, y: 0, w: 300, items: [] })
            width: Math.min(m.w, sheet.width - 24)
            height: Math.min(menuList.contentHeight + 12, 460, sheet.height - 24)
            x: Math.max(12, Math.min(m.x, sheet.width - width - 12))
            // below the control when it fits, else above it
            y: m.y + height < sheet.height - 12 ? m.y : Math.max(12, m.y - height - 44)
            color: Theme.bg
            border.color: Theme.main
            MouseArea { anchors.fill: parent }
            ListView {
                id: menuList
                anchors { fill: parent; margins: 6 }
                clip: true
                model: menuBox.m.items
                boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle {
                    id: opt
                    required property var modelData
                    width: menuList.width
                    height: optCol.implicitHeight + 14
                    color: optHover.containsMouse ? Qt.alpha(Theme.main, 0.18) : opt.modelData.on ? Qt.alpha(Theme.main, 0.08) : "transparent"
                    Rectangle { visible: !!opt.modelData.on; width: 3; height: parent.height; color: Theme.main }
                    Column {
                        id: optCol
                        x: 12; y: 7
                        width: parent.width - 24
                        spacing: 2
                        MText {
                            width: parent.width
                            raw: opt.modelData.label + (opt.modelData.on ? "  ✓" : ""); maxLength: 80
                            font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 13
                            color: opt.modelData.alarm ? Theme.alarm : opt.modelData.on ? Theme.main : Theme.ink
                        }
                        MText { visible: !!opt.modelData.note; width: parent.width; wrapMode: Text.Wrap; raw: opt.modelData.note || ""; maxLength: 200; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.6) }
                    }
                    MouseArea {
                        id: optHover
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { const act = opt.modelData.act; root.menu = null; act(); }
                    }
                }
            }
        }
    }
    Cut { id: cut }
}
