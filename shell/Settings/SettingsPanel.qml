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
import qs.Widgets.Kit
import "../Services/palette.js" as PaletteJs
import "../Services/layout.js" as LayoutJs
import "../Services/features.js" as FeaturesJs
import "../Services/settings.js" as SetJs
import "../Services/privacy.js" as PrivacyJs
import "../Services/read4u.js" as Read4UJs

// Settings, mouse first, on a panel beside the desktop so every change shows as it is made. Pages down
// the left (with a search over every setting), the picked page's settings on the right in plain words.
// Choices are buttons, or tiles with a picture of what they do (Settings/pics, painted in your colors);
// long lists open on a page of their own. A setting that would do nothing right now is left out, and
// the foot of the page says why and what brings it back (settings.js off). What only shows for a
// moment (popups, the meter, the launcher) is shown at once. Every change is written to config.json
// (the same file you can edit by hand) and UNDO takes it back.
PanelWindow {
    id: root
    property bool open: false
    property string mode: ""                // "" | "wall" (wallpaper grid) | "pick" (a long list) | "widget" (one widget's options)
    property string query: ""               // search over every page
    readonly property string place: Config.fileConfig.settingsPanel.mode      // right | left | wide
    readonly property bool side: place !== "wide"
    property string flash: ""
    property int pickIndex: 0
    property point hoverAt: Qt.point(-1, -1)  // last pointer spot over the picker: arrow keys scroll tiles under a still pointer
    property int page: 0
    property string target: "*"             // which monitor the layout pages edit ("*" = all)
    property var panels                     // shell.qml's panels
    property var frames: []                 // the monitors' Frames (live widget tiles need one)
    readonly property var frame: frames.find(f => screen && f.output === screen.name) || frames[0] || null
    property bool peek: false               // wide: see through the window for a moment after a change
    Timer { id: peekEnd; interval: 1100; onTriggered: root.peek = false }

    // [name, heading above it, rows]
    readonly property var pages: [
        ["Layout", "Desktop", presetRows], ["Bars", "", layoutRows], ["Dock", "", dockRows], ["Sidebar", "", sideRows], ["Desktop widgets", "", deskRows],
        ["Wallpaper", "Look", wallRows], ["Colors", "", colorRows], ["Motion", "", timingRows], ["Windows", "", windowRows], ["Workspaces", "", wsRows],
        ["Popups", "Things that pop up", alertRows], ["Volume & light", "", meterRows], ["Launcher", "", launcherRows],
        ["Services", "Tools", serviceRows], ["Recording", "", captureRows], ["Read4U", "", read4uRows], ["ONI", "", oniRows],
        ["Away", "Safety", awayRows], ["Privacy", "", privacyRows]
    ]
    readonly property string pageName: pages[page][0]
    // search: every setting whose name, help or group holds the words (view-only lines left out)
    readonly property var rows: {
        const q = query.trim().toLowerCase();
        if (!q) return pages[page][2];
        const out = [], seen = {};
        pages.forEach(p => p[2].forEach(r => {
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
    readonly property var launcherRows: [showing(fRow("launcher", "style"), () => demoPanel("launcher")), fRow("launcher", "emoji"), fRow("launcher", "windows")].concat(lookPick(["terminal"]), showing(fRow("dashboard", "style"), () => demoPanel("dashboard")))
    readonly property var wallRows: lookPick(["wallpaper"]).concat(fRows("wallpaper"), [
        // an empty list as its value: the status line then says CHANGED
        { hid: "wallpaper.reset", group: SetJs.GROUPS.wallpaper, label: "Undo all edits", kind: "button", button: () => "RESET", get: () => [], show: () => "", set: () => Config.save({ wallpaper: FeaturesJs.defaults().wallpaper }), act: () => write(wallRows.find(r => r.hid === "wallpaper.reset")) }
    ], lookPick(["wallpaperDir", "background"]))
    readonly property string wallUrl: Config.wallpaper ? "file://" + Config.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
    readonly property var colorRows: lookPick(["source", "channel", "main", "accent", "bg", "ink", "alarm", "appTheme"])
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
          chipMenu: i => { const n = Privacy.allowed[i].name; openPick("Remove " + n + "?", [{ label: "REMOVE IT", note: "It can't reach the web while sealed any more.", alarm: true, act: () => { mode = ""; privacyDo(Privacy.deny(n), "REMOVED // " + n); } }]); },
          addMenu: () => openPick("Allow an app", privacyApps().map(a => ({ label: a.label.toUpperCase(), note: Privacy.accountNote(a.name) ? "ACCOUNT // " + Privacy.accountNote(a.name) : a.name, alarm: !!Privacy.accountNote(a.name), act: () => privacyAsk(a.name) }))) }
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
    function privacyAsk(n) {
        const note = Privacy.accountNote(n), allow = sure => { mode = ""; privacyDo(Privacy.allow(n, sure), "ALLOWED // " + n); };
        if (!note) return allow(false);
        openPick("Allow " + n + "?", [{ label: "ALLOW IT ANYWAY", note: "It needs an account. " + note, alarm: true, act: () => allow(true) }]);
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
    readonly property bool read4uPage: pageName === "Read4U" && !query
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
    onPageChanged: { mode = ""; flash = ""; opened(); }
    property bool ownTarget: false          // the desktop page picked the screen, not you
    function opened() {
        if (pageName === "Privacy") Privacy.reloadList();
        if (ownTarget) { target = "*"; ownTarget = false; }
        // desktop widgets: a screen with its own list ignores the ALL SCREENS one, so edit that screen's
        const own = Config.fileConfig.layout.monitors[screen ? screen.name : ""];
        if (pageName === "Desktop widgets" && own && own.desktop !== undefined && target === "*") { target = screen.name; ownTarget = true; }
        // bars: start on an edge that has one
        if (pageName === "Bars" && prof.edges[edgeSel].style === "none") edgeSel = LayoutJs.EDGES.find(e => prof.edges[e].style !== "none") || edgeSel;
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
    function layoutSet(path, v) { return patchLayout(l => LayoutJs.setAt(l, target, path, v)); }
    function edgeSet(key, v) { return layoutSet(["edges", edgeSel, key], v); }
    function secSet(sec, key, v) { return layoutSet([sec, key], v); }
    function timingSet(key, v) { const t = JSON.parse(JSON.stringify(Config.timings)); t[key] = v; return Config.save({ timings: t }); }
    function screenSet(path, v) {
        const t = JSON.parse(JSON.stringify(Config.screens));
        if (path.length === 2) t[path[0]][path[1]] = v; else t[path[0]] = v;
        return Config.save({ screens: t });
    }
    readonly property var monitorRow: ({ hid: "layout.monitor", view: true, group: "Which screen", key: "monitor", label: "Screen", kind: "choice", choices: monitors, hidden: monitors.length < 3, get: () => target, set: v => { target = v; return []; }, show: v => v === "*" ? "ALL SCREENS" : v })
    // the edge lines' group title follows the picked edge, so it is a function
    function edgeGroup() { return edgeSel + " bar"; }
    readonly property var presetRows: [
        monitorRow,
        { hid: "layout.preset", group: "Ready-made layouts", label: "Layout", kind: "choice", inline: true, choices: Config.presets,
          get: () => (Config.fileConfig.layout.monitors[target] || {}).preset || (target === "*" ? Config.fileConfig.layout.preset : (Config.fileConfig.layout.monitors["*"] || {}).preset || Config.fileConfig.layout.preset),
          // a preset starts this target over (its desktop widgets are kept)
          set: v => patchLayout((l, o) => LayoutJs.pickPreset(l, o, target, v)) }
    ]
    readonly property var layoutRows: [
        monitorRow,
        { hid: "layout.edge", view: true, group: "Which bar", label: "Edge", kind: "edges", get: () => edgeSel, set: v => { edgeSel = v; return []; } },
        { hid: "layout.style", group: edgeGroup, label: "Style", kind: "choice", choices: LayoutJs.STYLES, get: () => prof.edges[edgeSel].style,
          // floating with no gap looks just like a bar, so it gets one
          set: v => patchLayout(l => { LayoutJs.setAt(l, target, ["edges", edgeSel, "style"], v); if ((v === "floating" || v === "islands") && !prof.edges[edgeSel].margin) LayoutJs.setAt(l, target, ["edges", edgeSel, "margin"], 12); }) },
        { hid: "layout.look", group: edgeGroup, label: "Look", kind: "choice", choices: LayoutJs.BAR_LOOKS, get: () => prof.edges[edgeSel].look || "plain", set: v => edgeSet("look", v) },
        { hid: "layout.plates", group: edgeGroup, label: "Widget plates", kind: "choice", choices: LayoutJs.platesFor(prof.edges[edgeSel].look, prof.edges[edgeSel].plates), get: () => prof.edges[edgeSel].plates || "auto", set: v => edgeSet("plates", v) },
        { hid: "layout.turn", group: edgeGroup, label: "Widgets on the sides", kind: "choice", choices: LayoutJs.TURNS, get: () => prof.edges[edgeSel].turn || "upright", set: v => edgeSet("turn", v) },
        { hid: "layout.size", group: edgeGroup, label: "Thickness", kind: "number", min: 8, max: 160, step: 2, get: () => prof.edges[edgeSel].size || LayoutJs.PRESETS.bar.edges.top.size, set: v => edgeSet("size", v) },
        { hid: "layout.margin", group: edgeGroup, label: "Margin", kind: "number", min: 0, max: 200, step: 2, get: () => prof.edges[edgeSel].margin, set: v => edgeSet("margin", v) },
        { hid: "layout.opacity", group: edgeGroup, label: "Opacity", kind: "number", min: 0, max: 1, step: 0.05, get: () => prof.edges[edgeSel].opacity, set: v => edgeSet("opacity", v) },
        { hid: "layout.autohide", group: edgeGroup, label: "Autohide", kind: "choice", choices: LayoutJs.AUTOHIDE, get: () => prof.edges[edgeSel].autohide, set: v => edgeSet("autohide", v) },
        { hid: "layout.start", group: edgeGroup, label: "Start", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.edges[edgeSel].start, set: v => edgeSet("start", v) },
        { hid: "layout.center", group: edgeGroup, label: "Center", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.edges[edgeSel].center, set: v => edgeSet("center", v) },
        { hid: "layout.end", group: edgeGroup, label: "End", kind: "widgets", catalog: LayoutJs.ALL_WIDGETS, get: () => prof.edges[edgeSel].end, set: v => edgeSet("end", v) },
        { hid: "layout.move", group: edgeGroup, label: "Move this bar to", kind: "choice", choices: LayoutJs.EDGES, get: () => edgeSel, set: v => {
            const from = edgeSel, a = prof.edges[from], b = prof.edges[v];
            if (v === from) return [];
            const r = patchLayout(l => { LayoutJs.setAt(l, target, ["edges", v], JSON.parse(JSON.stringify(a))); LayoutJs.setAt(l, target, ["edges", from], JSON.parse(JSON.stringify(b))); });
            edgeSel = v; return r; } },
        { hid: "layout.corners", group: "Screen corners", label: "Corner squares", kind: "bool", get: () => prof.corners, set: v => layoutSet(["corners"], v) }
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
        { hid: "dock.pinned", group: "Dock", label: "Pinned apps", kind: "apps", get: () => prof.dock.pinned, set: v => secSet("dock", "pinned", v),
          chipName: id => appLabel(id).toUpperCase(), chipMenu: i => pinned(i), addMenu: () => addPinned() },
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
    readonly property var pinRow: dockRows.find(r => r.hid === "dock.pinned")
    function appLabel(id) { const a = DesktopEntries.heuristicLookup(id); return a && a.name || id; }
    function pinned(i) {
        const move = by => listEdit(pinRow, x => { const t = x[i]; x[i] = x[i + by]; x[i + by] = t; }), n = prof.dock.pinned.length;
        openPick(appLabel(prof.dock.pinned[i]), [{ label: "REMOVE FROM THE DOCK", alarm: true, act: () => { mode = ""; listEdit(pinRow, x => x.splice(i, 1)); } }]
            .concat(i > 0 ? [{ label: "MOVE EARLIER", act: () => { mode = ""; move(-1); } }] : [], i < n - 1 ? [{ label: "MOVE LATER", act: () => { mode = ""; move(1); } }] : []));
    }
    function addPinned() {
        const has = id => prof.dock.pinned.indexOf(id) >= 0;
        openPick("Pin apps to the dock", DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((x, y) => x.name.localeCompare(y.name)).map(a => ({
            label: a.name, note: a.comment || a.id, on: () => has(a.id), act: () => listEdit(pinRow, x => { const k = x.indexOf(a.id); if (k < 0) x.push(a.id); else x.splice(k, 1); }) })));
    }
    readonly property var deskRows: [
        monitorRow,
        { hid: "desk.widgets", group: "Desktop", label: "Desktop widgets", kind: "widgets", kit: true, place: "desktop", catalog: LayoutJs.ALL_KIT, get: () => prof.desktop, set: v => layoutSet(["desktop"], v) },
        { hid: "desk.move", group: "Desktop", label: "Move widgets", kind: "bool", get: () => !!panels && panels.desktopEdit, set: v => { if (panels) panels.desktopEdit = v; if (v) open = false; return []; } }
    ]
    function tRow(label, key, min, max, step, group, more) { return { hid: "timings." + key, group: group, more: more, label: label, kind: "number", min: min, max: max, step: step, get: () => Config.timings[key], set: v => timingSet(key, v) }; }
    readonly property var timingRows: [
        showing({ hid: "look.intensity", group: "Motion", label: "Motion", kind: "choice", choices: Config.intensities, get: () => Config.fileConfig.intensity, set: v => Config.save({ intensity: v }) }, demoSwitch, true),
        showing(tRow("Speed", "speed", 0.25, 4, 0.05, "Motion"), demoSwitch, true),
        { hid: "timings.glitch", group: "Motion", label: "Glitch + flash", kind: "bool", get: () => Config.timings.glitch, set: v => timingSet("glitch", v) },
        showing({ hid: "timings.boot", group: "Motion", label: "Boot sequence", kind: "choice", choices: ["always", "once", "never"], get: () => Config.timings.boot, set: v => timingSet("boot", v) }, () => panels.boot.start(true)),
        tRow("Hide bars again after", "autohide", 0, 10000, 50, "Bars that hide"),
        tRow("Quick moves", "fast", 0, 1000, 10, "Fine tuning", true), tRow("Ordinary moves", "base", 0, 1500, 10, "Fine tuning", true),
        tRow("Big moves", "slow", 0, 2000, 10, "Fine tuning", true), tRow("Stagger", "stagger", 0, 500, 5, "Fine tuning", true)
    ]
    readonly property var windowRows: [
        { hid: "screens.targets", group: "Windows", label: "Focus brackets", kind: "bool", get: () => Config.screens.targets, set: v => screenSet(["targets"], v) },
        { hid: "screens.veil", group: "Windows", label: "Halftone on others", kind: "bool", get: () => Config.screens.veil, set: v => screenSet(["veil"], v) },
        { hid: "screens.frame", group: "Windows", label: "Screen frame", kind: "choice", choices: Config.screenChoices.frame, get: () => Config.screens.frame, set: v => screenSet(["frame"], v) },
        { hid: "screens.outline", group: "Windows", label: "Window outline", kind: "choice", choices: Config.screenChoices.outline, get: () => Config.screens.outline, set: v => screenSet(["outline"], v) },
        showing({ hid: "screens.rail", group: "Overview", label: "Readings in overview", kind: "bool", get: () => Config.screens.rail, set: v => screenSet(["rail"], v) }, () => demoPanel("overview"))
    ]
    readonly property var wsRows: [
        { hid: "screens.wsLabels", group: "Workspaces", label: "Workspace names", kind: "choice", choices: Config.screenChoices.wsLabels, get: () => Config.screens.wsLabels, set: v => screenSet(["wsLabels"], v) },
        showing({ hid: "screens.wsLook", group: "Workspaces", label: "Workspace look", kind: "choice", choices: Config.screenChoices.wsLook, get: () => Config.screens.wsLook, set: v => screenSet(["wsLook"], v) }, demoSwitch, true),
        { hid: "screens.hud", group: "Workspaces", label: "Workspace band", kind: "bool", get: () => Config.screens.hud, set: v => screenSet(["hud"], v) },
        showing(tRow("Workspace band stays", "hud", 100, 5000, 100, "Workspaces"), demoSwitch)
    ]
    readonly property var alertRows: [
        showing({ hid: "screens.toast", group: "Popups", label: "Popup look", kind: "choice", choices: Config.screenChoices.toast, get: () => Config.screens.toast, set: v => screenSet(["toast"], v) }, demoToast, true),
        showing({ hid: "screens.corner", group: "Popups", label: "Popup corner", kind: "choice", choices: ["topLeft", "topRight", "bottomLeft", "bottomRight"], get: () => Config.screens.notifications.corner, set: v => screenSet(["notifications", "corner"], v) }, demoToast, true),
        { hid: "screens.max", group: "Popups", label: "Max popups", kind: "number", min: 1, max: 10, step: 1, get: () => Config.screens.notifications.max, set: v => screenSet(["notifications", "max"], v) },
        showing(tRow("Popup stays", "notification", 1000, 30000, 500, "Popups"), demoToast),
        showing({ hid: "screens.breaking", group: "Critical", label: "Critical band", kind: "bool", get: () => Config.screens.breaking, set: v => screenSet(["breaking"], v) }, demoBreaking),
        showing(tRow("Critical band runs", "breaking", 500, 10000, 100, "Critical"), demoBreaking)
    ].concat(fRows("gameMode"), fRows("notifs"))
    readonly property var meterRows: [
        showing({ hid: "screens.meter", group: "Meter", label: "Meter look", kind: "choice", choices: Config.screenChoices.meter, get: () => Config.screens.meter, set: v => screenSet(["meter"], v) }, demoMeter, true),
        showing({ hid: "screens.osd", group: "Meter", label: "Meter position", kind: "choice", choices: ["top", "bottom", "off"], get: () => Config.screens.osd.position, set: v => screenSet(["osd", "position"], v) }, demoMeter, true),
        showing(tRow("Meter stays", "osd", 300, 10000, 100, "Meter"), demoMeter)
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
        { hid: "look.terminal", group: "Launcher", key: "terminal",   label: "Terminal",         kind: "text" }
    ]

    // ── what only shows for a moment: SHOW ME on its row, and at once after a change (auto) ──
    function showing(r, demo, auto) { r.demo = demo; r.auto = !!auto; return r; }
    function demoToast() { Quickshell.execDetached(["notify-send", "-a", "Settings", "This is a popup", "This is how messages look and where they show."]); }
    function demoMeter() { Audio.changed("volume"); }
    function demoSwitch() { frames.forEach(f => f.flashWorkspace()); }
    function demoBreaking() { Notifs.breaking({ app: "Settings", summary: "Only a test", body: "" }); }
    // panels take this window's place, so it comes back once they close
    property var shownPanel: null
    function demoPanel(name) { shownPanel = panels[name]; shownPanel.open = true; }
    Connections { target: root.shownPanel; function onOpenChanged() { if (!root.shownPanel.open) { root.shownPanel = null; root.open = true; } } }

    // ── undo: the whole config before each change ──
    property var past: []                   // [{ label, hid, at, config }]
    function undo() {
        const p = past[past.length - 1];
        if (!p) return;
        past = past.slice(0, -1);
        Config.save(p.config);
        say("TOOK BACK // " + p.label.toUpperCase());
    }
    function say(t) { flash = t; if (!side) { peek = true; peekEnd.restart(); } }

    // ── settings that would do nothing right now (settings.js off) ──
    readonly property var state: ({ c: Config.fileConfig, edge: prof.edges[edgeSel], which: edgeSel, edges: prof.edges, side: prof.sidebar, dock: prof.dock, wall: !!Config.wallpaper })
    property bool more: false               // the fine tuning rows
    function offWhy(r) { return SetJs.off(r.hid, state); }
    function shows(r) { return query ? true : !r.hidden && !(r.more && !more) && !offWhy(r); }
    readonly property var shownRows: rows.filter(shows)
    // the rest, by reason: [{ why, names, fix }]
    readonly property var leftOut: {
        const out = [];
        if (!query) rows.forEach(r => {
            const o = r.hidden ? null : offWhy(r);
            if (!o) return;
            let g = out.find(x => x.off.why === o.why);
            if (!g) out.push(g = { off: o, names: [] });
            g.names.push(r.label);
        });
        return out;
    }
    function repair(o) { const r = pages.reduce((f, p) => f || p[2].find(x => x.hid === o.hid), null); if (r) write(r, o.value); }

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
        const before = shown(r), was = Config.fileConfig, old = JSON.stringify(was), last = past[past.length - 1];
        const w = r.set ? r.set(v) : Config.save(changes(r, v));
        // dragging a slider is one step to take back
        if (JSON.stringify(Config.fileConfig) !== old) {
            if (last && last.hid === r.hid && r.kind === "number" && Date.now() - last.at < 1500) last.at = Date.now();
            else past = past.concat([{ label: r.label, hid: r.hid, at: Date.now(), config: JSON.parse(old) }]).slice(-50);
        }
        say(w.length ? "REFUSED // " + w[0].toUpperCase() : r.view ? "" : r.label.toUpperCase() + " // " + (Array.isArray(r.get && r.get()) ? "CHANGED" : before + " ▶ " + shown(r, v)));
        if (w.length) cut.cut(2);
        else if (r.demo && r.auto) r.demo();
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
    // ── a page for one long list: { title, items: [{ label, note, on(), act, group, pic, spec, alarm }] } ──
    property var pick: ({ title: "", items: [] })
    property string pickGroup: ""
    property string pickQuery: ""
    readonly property var pickGroups: pick.items.reduce((l, i) => !i.group || l.indexOf(i.group) >= 0 ? l : l.concat([i.group]), [])
    readonly property var pickItems: {
        const q = pickQuery.trim().toLowerCase();
        return pick.items.filter(i => q ? (i.label + " " + (i.note || "")).toLowerCase().indexOf(q) >= 0 : !pickGroup || i.group === pickGroup);
    }
    property string backTo: ""              // where BACK leads from there
    function openPick(title, items, extra) { backTo = mode === "widget" ? mode : ""; pick = Object.assign({ title: title, items: items }, extra || {}); pickQuery = ""; pickGroup = pickGroups[0] || ""; mode = "pick"; }
    function choiceLabel(r, c) { return r.show ? r.show(c) : SetJs.human(r.hid, "choice", c); }
    function choiceNote(r, c) { return r.about ? r.about(c) : SetJs.about(r.hid, c); }
    // the picture set a choice row uses: its own, or the bar's for a widget's look
    function picSet(r) { return r.pics !== undefined ? r.pics : SetJs.PICS[r.hid] ? r.hid : ""; }
    function choicePic(r, c) { return c === "" ? "" : SetJs.pic(picSet(r), c); }
    function choiceItem(r, c) { return { label: choiceLabel(r, c), note: choiceNote(r, c), pic: choicePic(r, c), on: () => value(r) === c, act: () => write(r, c) }; }
    function openChoices(r) { openPick(r.label, r.choices.map(c => choiceItem(r, c)), { hid: r.hid, pics: picSet(r) }); }

    // ── one widget's options, as rows ──
    property var editing: null              // { row, i }
    readonly property var editList: editing ? value(editing.row) || [] : []
    readonly property var editSpec: editing ? editList[editing.i] : undefined
    property var editRows: []
    function openWidget(r, i) {
        editing = { row: r, i: i };
        const w = value(r)[i], onDock = r.hid.indexOf("dock.") === 0;
        editRows = LayoutJs.widgetOptions(w, r.place || (r.kit ? "side" : "bar"), r.kit || r.place ? null : onDock ? prof.dock : prof.edges[edgeSel], onDock ? "" : edgeSel).map(o => ({
            hid: "widget." + o.key, label: SetJs.optionLabel(o.key), kind: "choice", choices: [""].concat(o.values), at: o.key,
            pics: o.key === "look" ? (LayoutJs.widgetId(w) === "workspaces" ? "screens.wsLook" : "layout.look") : o.key === "plates" ? "layout.plates" : "",
            get: () => (typeof editSpec === "object" ? editSpec[o.key] : undefined) ?? "",
            set: v => { const e = editing; return e.row.set(value(e.row).map((x, n) => n === e.i ? LayoutJs.setOption(x, o.key, v) : x)); },
            show: v => editSpec === undefined ? "" : SetJs.optionValue(o.key, v, editSpec), about: v => v === "" || editSpec === undefined ? "" : SetJs.optionAbout(o.key, v, editSpec)
        }));
        mode = "widget";
    }
    function moveWidget(by) { const e = editing; listEdit(e.row, x => { const t = x[e.i]; x[e.i] = x[e.i + by]; x[e.i + by] = t; }); editing = { row: e.row, i: e.i + by }; }
    function removeWidget() { const e = editing; mode = ""; editing = null; listEdit(e.row, x => x.splice(e.i, 1)); }
    function addWidget(r) {
        const kit = !!r.kit;     // a flag: the catalog object is copied on its way through the row, so === never matches
        openPick("Add to " + (r.kit ? r.label.toLowerCase() : groupOf(r).toLowerCase() + ", " + r.label.toLowerCase()), LayoutJs.addGroups(kit ? "kit" : "bar").reduce((l, g) => l.concat(g[1].map(id => ({
            label: wname(id), note: SetJs.widgetAbout(id, kit), group: g[0], spec: id, on: () => (value(r) || []).some(w => LayoutJs.widgetId(w) === id), act: () => listEdit(r, x => x.push(id))
        }))), []));
    }
    function pickWallpaper() {
        if (wallFiles.count === 0) return;
        const p = wallFiles.get(pickIndex, "filePath");
        mode = "";
        // picking a wallpaper means "show it": turn on drawing too (it is off when another tool owned the desktop)
        const before = Config.colors.wallpaper ? Config.colors.wallpaper.split("/").pop() : "NONE";
        const old = JSON.parse(JSON.stringify(Config.fileConfig));
        const w = Config.save({ colors: { wallpaper: p }, background: true });
        past = past.concat([{ label: "Wallpaper", hid: "", at: 0, config: old }]).slice(-50);
        flash = w.length ? "REFUSED // " + w[0].toUpperCase() : "SAVED // WALLPAPER // " + before + " ▶ " + p.split("/").pop();
    }

    // ── controls ──
    // One choice: a tile with a picture or color swatches, or just a button. Filled = in use.
    component Tile: Rectangle {
        id: tl
        property string label: ""
        property string pic: ""                 // a file from Settings/pics
        property real ratio: 0.5625
        property var swatch: null               // a color set of Theme.channels
        property string look: ""                // a wallpaper color look, shown on your own wallpaper
        property bool on: false
        property bool alarm: false
        readonly property alias over: tileHover.containsMouse
        readonly property bool art: !!pic || !!swatch || !!look
        signal picked()
        implicitWidth: name.implicitWidth + 28
        implicitHeight: art ? picBox.height + 30 : 32
        color: on ? Theme.main : over ? Qt.alpha(Theme.main, 0.2) : Qt.alpha(Theme.bg, 0.6)
        border.color: alarm ? Theme.alarm : on || over ? Theme.main : Qt.alpha(Theme.main, 0.45)
        border.width: on ? 3 : 1
        Rectangle {
            id: picBox
            visible: tl.art
            x: 3; y: 3; width: parent.width - 6
            height: tl.pic || tl.look ? Math.round(width * tl.ratio) : 34
            color: tl.swatch ? tl.swatch.bg : Theme.bg
            clip: true
            Image { id: shot; visible: false; source: tl.pic ? Qt.resolvedUrl(tl.pic) : ""; asynchronous: true; mipmap: true }
            // the pictures are taken in plain red, green and blue; the shader puts in your colors
            ShaderEffect {
                visible: shot.status === Image.Ready
                anchors.fill: parent
                property var source: shot
                property color cBg: Theme.bg
                property color cMain: Theme.main
                property color cAccent: Theme.accent
                property color cInk: Theme.ink
                fragmentShader: Qt.resolvedUrl("../shaders/tint.frag.qsb")
            }
            Image { id: wall; visible: false; anchors.fill: parent; source: tl.look ? root.wallUrl : ""; sourceSize: Qt.size(640, 360); fillMode: Image.PreserveAspectCrop; asynchronous: true; layer.enabled: true }
            Grade { visible: !!tl.look && wall.status === Image.Ready; anchors.fill: parent; source: wall; color: tl.look }
            Row {
                visible: !!tl.swatch
                anchors.fill: parent; anchors.margins: 8
                spacing: 6
                Repeater { model: tl.swatch ? [tl.swatch.main, tl.swatch.accent, tl.swatch.ink] : []; Rectangle { required property var modelData; width: (parent.width - 12) / 3; height: parent.height; color: modelData } }
            }
        }
        MText {
            id: name
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: tl.art ? 8 : (parent.height - height) / 2 }
            width: Math.min(implicitWidth, parent.width - 12)
            raw: tl.label; maxLength: 60
            font.family: Theme.micro; font.pixelSize: 11; font.letterSpacing: 1
            color: tl.on ? Theme.bg : tl.alarm ? Theme.alarm : Theme.ink
        }
        MouseArea { id: tileHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tl.picked() }
    }
    // every choice of a setting side by side; the long lists show the one in use and open the rest on a page
    component Choices: Flow {
        id: ch
        required property var row
        readonly property var now: root.value(row)
        readonly property string pics: root.picSet(row)
        readonly property var pi: SetJs.PICS[pics] || (row.hid === "wallpaper.color" ? [140, 0.5625] : undefined)
        readonly property bool many: !row.inline && row.choices.length > (pics ? 9 : 14)
        readonly property int cols: pi ? Math.max(1, Math.floor((width + 8) / (pi[0] + 8))) : 0
        property string hint: ""                // what the pointed-at choice does
        spacing: 8
        Repeater {
            model: ch.many ? [ch.now] : ch.row.choices
            Tile {
                required property var modelData
                label: root.choiceLabel(ch.row, modelData)
                pic: root.choicePic(ch.row, modelData)
                ratio: ch.pi ? ch.pi[1] : 0.5625
                swatch: ch.row.hid === "look.channel" ? Theme.channels[modelData] : null
                look: ch.row.hid === "wallpaper.color" ? modelData : ""
                on: ch.now === modelData
                width: ch.pi ? Math.floor((ch.width - (ch.cols - 1) * 8) / ch.cols) : swatch ? 124 : implicitWidth
                height: ch.pi && !art ? Math.round((width - 6) * ratio) + 30 : implicitHeight
                onOverChanged: { const t = root.choiceNote(ch.row, modelData); if (over) ch.hint = t; else if (ch.hint === t) ch.hint = ""; }
                onPicked: ch.many ? root.openChoices(ch.row) : root.write(ch.row, modelData)
            }
        }
        Tile { visible: ch.many; label: "SEE ALL " + ch.row.choices.length + " ▸"; onPicked: root.openChoices(ch.row) }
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
    // a number: drag or click along the track, − and + for one step (the wheel scrolls the page)
    component Slider: Row {
        id: sl
        required property var row
        readonly property real v: Number(root.value(row)) || 0
        readonly property real f: Math.max(0, Math.min(1, (v - row.min) / Math.max(1e-9, row.max - row.min)))
        readonly property real zero: row.min < 0 ? -row.min / (row.max - row.min) : 0      // where 0 is: the filled part starts there
        spacing: 10
        MText { anchors.verticalCenter: parent.verticalCenter; width: 74; horizontalAlignment: Text.AlignRight; raw: root.shown(sl.row); maxLength: 30; font.family: Theme.micro; font.pixelSize: 12; color: Theme.main }
        Tile { label: "−"; width: 28; height: 28; onPicked: root.write(sl.row, SetJs.nextValue(sl.row, sl.v, -1)) }
        Item {
            width: 170; height: 28
            Rectangle { y: 13; width: parent.width; height: 2; color: Qt.alpha(Theme.main, 0.3) }
            Rectangle { x: parent.width * Math.min(sl.zero, sl.f); y: 13; width: parent.width * Math.abs(sl.f - sl.zero); height: 2; color: Theme.main }
            Rectangle { visible: sl.zero > 0; x: parent.width * sl.zero - 1; y: 8; width: 2; height: 12; color: Qt.alpha(Theme.main, 0.6) }
            Rectangle { x: parent.width * sl.f - 6; y: 6; width: 12; height: 16; color: Theme.ink }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
                function at(mx) {
                    const r = sl.row, raw = r.min + Math.max(0, Math.min(1, mx / width)) * (r.max - r.min);
                    return Math.min(r.max, Math.round(Math.round(raw / r.step) * r.step * 1000) / 1000);
                }
                onPressed: mouse => root.write(sl.row, at(mouse.x))
                onPositionChanged: mouse => { const n = at(mouse.x); if (n !== sl.v) root.write(sl.row, n); }
            }
        }
        Tile { label: "+"; width: 28; height: 28; onPicked: root.write(sl.row, SetJs.nextValue(sl.row, sl.v, 1)) }
    }
    // text and colors: saved on Enter or when you click elsewhere; AUTO puts it back to automatic
    component Field: Flow {
        id: fd
        required property var row
        readonly property string live: String(root.value(row) ?? "")
        onLiveChanged: if (!input.activeFocus) input.text = live
        spacing: 8
        Rectangle {
            visible: fd.row.kind === "color"
            width: 34; height: 34
            color: PaletteJs.isColor(input.text) ? input.text : Theme[fd.row.key] || "transparent"
            border.color: Qt.alpha(Theme.ink, 0.4)
        }
        Rectangle {
            width: fd.row.kind === "color" ? 120 : Math.min(420, fd.width - 80); height: 34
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
                Component.onCompleted: text = fd.live
                onEditingFinished: { const t = text.trim(); if (t !== fd.live && root.textOk(fd.row, t)) root.write(fd.row, t); if (activeFocus) keys.forceActiveFocus(); }
                Keys.onEscapePressed: { text = fd.live; keys.forceActiveFocus(); }
            }
            MText {
                visible: !input.text && !input.activeFocus
                anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
                raw: fd.row.kind === "color" ? "automatic" : SetJs.help(fd.row.hid).auto || "default"; maxLength: 80
                color: Qt.alpha(Theme.ink, 0.45); font.pixelSize: 12
            }
        }
        // colors by mouse: every color the channels use, and black to white
        Repeater {
            model: fd.row.kind === "color" ? ["#FF1A1A", "#FF6B1A", "#FFD400", "#B8FF12", "#22E06B", "#36E6D4", "#2F6BFF", "#8A5CFF", "#FF3D9A", "#FFFFFF", "#8A8F94", "#07090A"] : []
            Rectangle {
                required property string modelData
                width: 24; height: 34; color: modelData; border.color: dab.containsMouse ? Theme.accent : Qt.alpha(Theme.ink, 0.4); border.width: dab.containsMouse ? 3 : 1
                MouseArea { id: dab; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.write(fd.row, parent.modelData) }
            }
        }
        Tile { visible: root.clearable(fd.row) && !!fd.live; height: 34; label: "AUTO"; onPicked: root.write(fd.row, "") }
    }
    // a bar zone or a widget column: click a widget to change, move or remove it, ADD opens the gallery
    component Zone: Flow {
        id: zn
        required property var row
        spacing: 6
        Repeater {
            model: root.value(zn.row) || []
            Tile {
                required property var modelData
                required property int index
                label: zn.row.chipName ? zn.row.chipName(modelData) : root.chipName(modelData)
                alarm: zn.row.hid === "privacy.apps" && !!Privacy.accountNote(modelData)
                onPicked: zn.row.chipMenu ? zn.row.chipMenu(index) : root.openWidget(zn.row, index)
            }
        }
        Tile { label: "+ ADD"; on: over; onPicked: zn.row.addMenu ? zn.row.addMenu() : root.addWidget(zn.row) }
    }
    // the screen in small: filled edges have a bar, the framed one is being changed
    component EdgePicker: Rectangle {
        id: ep
        required property var row
        implicitWidth: 300; implicitHeight: 169
        color: Qt.alpha(Theme.ink, 0.05); border.color: Qt.alpha(Theme.ink, 0.4)
        MText { anchors.centerIn: parent; raw: ep.pointed.toUpperCase() + (root.prof.edges[ep.pointed].style === "none" ? " // NO BAR" : " BAR"); font.family: Theme.micro; font.pixelSize: 11 }
        property string pointed: root.edgeSel
        Repeater {
            model: LayoutJs.EDGES
            Rectangle {
                id: strip
                required property string modelData
                readonly property bool flat: modelData === "top" || modelData === "bottom"
                readonly property bool has: root.prof.edges[modelData].style !== "none"
                readonly property bool sel: root.edgeSel === modelData
                x: modelData === "right" ? parent.width - width - 4 : flat ? 32 : 4
                y: modelData === "bottom" ? parent.height - height - 4 : flat ? 4 : 32
                width: flat ? parent.width - 64 : 24; height: flat ? 24 : parent.height - 64
                color: has ? (sel ? Theme.main : Qt.alpha(Theme.main, 0.5)) : stripHover.containsMouse ? Qt.alpha(Theme.main, 0.15) : "transparent"
                border.color: sel ? Theme.accent : Qt.alpha(Theme.main, 0.5); border.width: sel ? 3 : 1
                MouseArea {
                    id: stripHover
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.write(ep.row, strip.modelData)
                    onContainsMouseChanged: ep.pointed = containsMouse ? strip.modelData : Qt.binding(() => root.edgeSel)
                }
            }
        }
    }
    // a scrollbar you can see and drag
    component Bar: Rectangle {
        id: sb
        required property Flickable view
        readonly property real part: view.height / Math.max(1, view.contentHeight)
        visible: part < 1
        anchors { right: view.right; top: view.top; bottom: view.bottom }
        width: 8; color: Qt.alpha(Theme.main, 0.12)
        Rectangle { width: 8; height: Math.max(30, sb.height * sb.part); y: (sb.height - height) * (sb.view.contentY - sb.view.originY) / Math.max(1, sb.view.contentHeight - sb.view.height); color: Theme.main }
        MouseArea {
            anchors { fill: parent; leftMargin: -6 }
            preventStealing: true; cursorShape: Qt.PointingHandCursor
            function to(my) { sb.view.contentY = sb.view.originY + Math.max(0, Math.min(1, my / height)) * (sb.view.contentHeight - sb.view.height); }
            onPressed: mouse => to(mouse.y)
            onPositionChanged: mouse => to(mouse.y)
        }
    }
    // one setting: name, what it does, what it is now, and the control
    component Line: Item {
        id: line
        required property var r
        property bool newGroup: false
        readonly property string grp: root.groupOf(r)
        readonly property var off: root.query ? root.offWhy(r) : null       // only a search shows blocked ones
        readonly property bool beside: !off && (r.kind === "bool" || r.kind === "button" || r.kind === "status" && root.shown(r).length < 24 || r.kind === "number" && width > 560)
        readonly property string hint: ctl.item && ctl.item.hint || ""
        readonly property string now: off ? "" : hint || (r.about ? r.about(root.value(r)) : r.kind === "choice" || r.kind === "bool" || r.kind === "status" ? SetJs.about(r.hid, root.value(r)) : "")
        readonly property bool canShow: !!r.demo && !off && [false, "off", "never"].indexOf(root.value(r)) < 0
        height: visible ? (newGroup ? 40 : 0) + body.height + 24 : 0
        MText { visible: line.newGroup; y: 14; raw: line.grp.toUpperCase(); maxLength: 60; font.family: Theme.micro; font.pixelSize: 11; font.letterSpacing: 2; color: Theme.main }
        Rectangle { visible: line.newGroup; y: 34; width: parent.width; height: 1; color: Qt.alpha(Theme.main, 0.35) }
        Item {
            id: body
            y: (line.newGroup ? 40 : 0) + 12
            width: parent.width
            height: line.beside ? Math.max(text.height, ctl.height) : text.height + 10 + ctl.height
            Column {
                id: text
                width: line.beside ? parent.width - ctl.width - 24 : parent.width
                spacing: 3
                Row {
                    spacing: 12
                    MText { id: label; raw: line.r.label; maxLength: 80; font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 15 }
                    Tile { visible: line.canShow; height: 20; anchors.verticalCenter: label.verticalCenter; label: "SHOW ME"; onPicked: line.r.demo() }
                }
                MText { visible: raw !== ""; width: parent.width; wrapMode: Text.Wrap; raw: SetJs.help(line.r.hid).help; maxLength: 300; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.65) }
                // always keeps its line where there is something to say, so pointing at choices moves nothing
                MText { visible: line.now !== "" || line.r.kind === "choice" && !line.off && line.r.choices.some(c => root.choiceNote(line.r, c)); width: parent.width; wrapMode: Text.Wrap; raw: line.now ? (line.hint ? "▸ " : "Now: ") + line.now : " "; maxLength: 300; font.pixelSize: 12; color: line.hint ? Theme.accent : Theme.main }
            }
            Loader {
                id: ctl
                x: line.beside ? parent.width - width : 0
                y: line.beside ? 0 : text.height + 10
                width: line.beside || line.r.kind === "edges" || line.r.kind === "wallpaper" ? implicitWidth : parent.width
                sourceComponent: line.off ? offC : ({ choice: choiceC, bool: switchC, number: sliderC, text: fieldC, color: fieldC, widgets: zoneC, apps: zoneC, wallpaper: wallC, status: statusC, button: buttonC, edges: edgesC })[line.r.kind] || null
                Component { id: choiceC; Choices { row: line.r } }
                Component { id: switchC; Switch { row: line.r } }
                Component { id: sliderC; Slider { row: line.r } }
                Component { id: fieldC; Field { row: line.r } }
                Component { id: zoneC; Zone { row: line.r } }
                Component { id: edgesC; EdgePicker { row: line.r } }
                Component { id: offC; OffNote { off: line.off } }
                Component {
                    id: statusC
                    // in an Item: the Loader would squeeze a bare text to the 0 px it starts with
                    Item {
                        implicitWidth: word.implicitWidth; implicitHeight: word.implicitHeight
                        MText { id: word; raw: root.shown(line.r); maxLength: 80; font.family: Theme.micro; font.pixelSize: 12; color: line.now ? Theme.alarm : Theme.main }
                    }
                }
                Component { id: buttonC; Tile { label: line.r.button ? line.r.button() : "OPEN"; onPicked: line.r.act() } }
                Component {
                    id: wallC
                    Rectangle {
                        implicitWidth: 320; implicitHeight: 206
                        color: "transparent"; border.color: Theme.main
                        Image {
                            anchors { fill: parent; margins: 3; bottomMargin: 26 }
                            source: root.wallUrl
                            layer.enabled: Config.wallpaperEdited
                            layer.effect: Grade {}
                            sourceSize: Qt.size(640, 360); fillMode: Image.PreserveAspectCrop; asynchronous: true
                        }
                        MText { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 } raw: "CHANGE · " + root.shown(line.r); maxLength: 80; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.mode = "wall"; root.pickIndex = Math.max(0, wallFiles.indexOf("file://" + Config.wallpaper)); keys.forceActiveFocus(); } }
                    }
                }
            }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(Theme.ink, 0.07) }
    }
    // why settings are left out, and the button that brings them back
    component OffNote: Column {
        id: on
        required property var off
        property string names: ""
        spacing: 6
        MText { visible: !!on.names; width: parent.width; wrapMode: Text.Wrap; raw: on.names; maxLength: 400; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.5) }
        MText { width: parent.width; wrapMode: Text.Wrap; raw: on.off ? on.off.why : ""; maxLength: 300; font.pixelSize: 12 }
        Tile { visible: !!(on.off && on.off.fix); label: on.off && on.off.fix || ""; onPicked: root.repair(on.off) }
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
    exclusionMode: side ? ExclusionMode.Normal : ExclusionMode.Ignore      // the panel sits beside the bars, not over them
    WlrLayershell.namespace: "mrthn-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    // beside the desktop it must not hold the keyboard: click a window and type there, click back and type here
    WlrLayershell.keyboardFocus: !open ? WlrKeyboardFocus.None : side ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive
    // only the panel takes clicks; wide mode has no mask (an empty Region would let every click through)
    mask: !open ? gone : side ? sideMask : null
    Region { id: sideMask; item: sheet }
    Region { id: gone }

    function toggle() { open = !open; }
    onOpenChanged: {
        mode = ""; flash = ""; query = "";
        if (!open) return;
        if (panels) panels.desktopEdit = false;
        opened();
        keys.forceActiveFocus();
    }

    FolderListModel {
        id: wallFiles
        folder: root.open ? "file://" + Config.wallpaperDir.split("/").map(encodeURIComponent).join("/") : ""
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    MouseArea { anchors.fill: parent; enabled: !root.side; onClicked: root.open = false }

    function back() { mode = mode === "pick" ? backTo : ""; }
    Item {
        id: keys
        anchors.fill: parent
        focus: root.open
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Escape) {
                if (root.mode) root.back();
                else if (root.query) root.query = "";
                else root.open = false;
            } else if (root.mode === "wall" && wallFiles.count) {
                const n = wallFiles.count, cols = grid.columns;
                if (k === Qt.Key_Return || k === Qt.Key_Enter) root.pickWallpaper();
                else if (k === Qt.Key_Right) root.pickIndex = Math.min(n - 1, root.pickIndex + 1);
                else if (k === Qt.Key_Left) root.pickIndex = Math.max(0, root.pickIndex - 1);
                else if (k === Qt.Key_Down) root.pickIndex = Math.min(n - 1, root.pickIndex + cols);
                else if (k === Qt.Key_Up) root.pickIndex = Math.max(0, root.pickIndex - cols);
                else return;
            } else if (k === Qt.Key_Z && event.modifiers & Qt.ControlModifier) root.undo();
            else if (k === Qt.Key_Tab) root.page = (root.page + 1) % root.pages.length;
            else if (k === Qt.Key_Backtab) root.page = (root.page + root.pages.length - 1) % root.pages.length;
            else if (event.text && event.text.charCodeAt(0) > 32 && !(event.modifiers & Qt.ControlModifier)) { root.mode = ""; search.forceActiveFocus(); search.text += event.text; }
            else return;
            event.accepted = true;
        }
    }

    // the window itself: a panel beside the desktop, or a wide sheet in the middle
    Rectangle {
        id: sheet
        width: root.side ? Math.min(860, Math.max(640, root.width * 0.5), root.width - 24) : Math.min(root.width - 80, 1500)
        height: root.side ? root.height - 24 : Math.min(root.height - 80, 1000)
        x: root.place === "right" ? root.width - width - 12 + (1 - root.life) * 60 : root.side ? 12 - (1 - root.life) * 60 : (root.width - width) / 2
        y: root.side ? 12 : (root.height - height) / 2 + (1 - root.life) * 20
        opacity: root.life * (root.peek ? 0.12 : 1)
        Behavior on opacity { enabled: root.life === 1; NumberAnimation { duration: Theme.dur(Theme.tFast) } }
        color: Theme.bg
        border.color: Qt.alpha(Theme.main, 0.5)
        MouseArea { anchors.fill: parent; onClicked: keys.forceActiveFocus() }

        // ── pages ──
        Item {
            id: rail
            x: 16; y: 16
            width: root.side ? 164 : 230
            height: parent.height - 32
            Headline { id: railHead; text: "Settings"; font.pixelSize: root.side ? 20 : 30 }
            Rectangle {
                id: searchBox
                anchors { top: railHead.bottom; topMargin: 10 }
                width: parent.width; height: 34
                color: "transparent"; border.color: search.activeFocus ? Theme.accent : Qt.alpha(Theme.main, 0.6)
                TextInput {
                    id: search
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true; maximumLength: 60
                    color: Theme.ink; font.family: Theme.mono; font.pixelSize: 13
                    onTextChanged: { root.query = text; if (text) root.mode = ""; }
                    Connections { target: root; function onQueryChanged() { if (search.text !== root.query) search.text = root.query; } }
                    Keys.onEscapePressed: { root.query = ""; keys.forceActiveFocus(); }
                }
                MText { visible: !search.text; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "Search"; color: Qt.alpha(Theme.ink, 0.45); font.pixelSize: 12 }
            }
            Flickable {
                anchors { top: searchBox.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: whereBox.top; bottomMargin: 10 }
                clip: true; contentHeight: pageCol.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: pageCol
                    width: parent.width
                    spacing: 1
                    Repeater {
                        model: root.pages.map(p => [p[0], p[1]])
                        Column {
                            id: cat
                            required property var modelData
                            required property int index
                            readonly property bool sel: !root.query && root.page === index
                            width: pageCol.width
                            MText { visible: !!cat.modelData[1]; height: 26; verticalAlignment: Text.AlignBottom; bottomPadding: 4; raw: cat.modelData[1].toUpperCase(); font.family: Theme.micro; font.pixelSize: 9; font.letterSpacing: 2; color: Theme.main }
                            Rectangle {
                                width: parent.width; height: 28
                                color: cat.sel ? Theme.main : catHover.containsMouse ? Qt.alpha(Theme.main, 0.15) : "transparent"
                                MText {
                                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                    raw: cat.modelData[0]
                                    font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 13
                                    color: cat.sel ? Theme.bg : Theme.ink
                                }
                                MouseArea { id: catHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.query = ""; root.mode = ""; root.page = cat.index; } }
                            }
                        }
                    }
                }
            }
            // where this window sits, and where the file lives
            Column {
                id: whereBox
                anchors.bottom: parent.bottom
                width: parent.width
                spacing: 6
                MText { text: "THIS WINDOW"; font.family: Theme.micro; font.pixelSize: 9; font.letterSpacing: 2; color: Theme.main }
                Row {
                    Repeater {
                        model: ["left", "right", "wide"]
                        Tile { required property string modelData; width: rail.width / 3; height: 26; label: modelData.toUpperCase(); on: root.place === modelData; onPicked: Config.save({ settingsPanel: { mode: modelData } }) }
                    }
                }
                MText { width: parent.width; raw: Config.path; maxLength: 200; elide: Text.ElideMiddle; font.family: Theme.micro; font.pixelSize: 9; color: Qt.alpha(Theme.ink, 0.45) }
            }
        }

        // ── the right side: head line shared by all four views ──
        Item {
            id: content
            x: rail.x + rail.width + (root.side ? 20 : 36)
            y: 16
            width: sheet.width - x - 16
            height: sheet.height - 32

            Row {
                id: head
                height: 32; spacing: 14
                Tile { visible: root.mode !== ""; anchors.verticalCenter: parent.verticalCenter; label: "◄ BACK"; onPicked: root.back() }
                Headline {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, content.width - tools.width - (root.mode ? 110 : 14)); elide: Text.ElideRight
                    text: root.mode === "wall" ? "Wallpaper" : root.mode === "pick" ? root.pick.title : root.mode === "widget" ? root.editSpec ? root.wname(root.editSpec) : "" : root.query ? "Search" : root.pageName
                    font.pixelSize: root.side ? 24 : 32
                }
            }
            Row {
                id: tools
                anchors.right: parent.right
                spacing: 8
                Tile { visible: root.past.length > 0; label: "↶ UNDO"; onPicked: root.undo() }
                Tile { label: "×"; onPicked: root.open = false }
            }
            MText {
                id: note
                anchors { top: head.bottom; topMargin: 6 }
                width: parent.width
                wrapMode: Text.Wrap
                raw: root.mode === "wall" ? wallFiles.count + " images in " + Config.wallpaperDir + ". Click one to use it."
                   : root.mode === "pick" ? (root.pick.hid ? "Click one to try it. This page stays open. " + SetJs.help(root.pick.hid).help : root.pick.items.length ? "" : "Nothing to pick from.")
                   : root.mode === "widget" ? SetJs.widgetAbout(root.editSpec ? LayoutJs.widgetId(root.editSpec) : "", !!(root.editing && root.editing.row.kit))
                   : root.query ? (root.rows.length ? root.rows.length + " settings match “" + root.query + "”." : "Nothing matches “" + root.query + "”.") : SetJs.PAGES[root.pageName]
                maxLength: 300
                color: Qt.alpha(Theme.ink, 0.65)
            }
            // what the last change did
            MText {
                id: flashLine
                anchors { top: note.bottom; topMargin: 6 }
                width: parent.width; height: 14
                raw: root.flash; maxLength: 200
                font.family: Theme.micro; font.pixelSize: 10
                color: root.flash.indexOf("REFUSED") === 0 ? Theme.alarm : Theme.main
            }

            // ── one page's settings ──
            Flickable {
                id: flick
                visible: root.mode === ""
                anchors { top: flashLine.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                contentHeight: rowsCol.implicitHeight + 40
                boundsBehavior: Flickable.StopAtBounds
                Connections { target: root; function onPageChanged() { flick.contentY = 0; } function onQueryChanged() { flick.contentY = 0; } }
                Column {
                    id: rowsCol
                    width: flick.width - 20
                    Repeater {
                        model: root.rows
                        Line {
                            required property var modelData
                            required property int index
                            r: modelData
                            width: rowsCol.width
                            visible: root.shows(r)
                            newGroup: { for (let i = index - 1; i >= 0; i--) if (root.rows[i] && root.shows(root.rows[i])) return root.groupOf(root.rows[i]) !== grp; return true; }
                        }
                    }
                    Item { width: 1; height: 16 }
                    Tile { visible: !root.query && root.rows.some(r => r.more && !root.offWhy(r)); label: root.more ? "HIDE FINE TUNING" : "FINE TUNING"; onPicked: root.more = !root.more }
                    Item { width: 1; height: 16 }
                    // the settings left out, by reason
                    Repeater {
                        model: root.leftOut
                        Rectangle {
                            id: left
                            required property var modelData
                            width: rowsCol.width; height: leftNote.implicitHeight + 24
                            color: Qt.alpha(Theme.ink, 0.04)
                            OffNote { id: leftNote; x: 12; y: 12; width: parent.width - 24; off: left.modelData.off; names: "Not shown: " + left.modelData.names.join(", ") }
                        }
                    }
                }
            }
            Bar { view: flick; visible: flick.visible && part < 1 }

            // ── one widget: move it, remove it, its options ──
            Flickable {
                id: widgetView
                visible: root.mode === "widget"
                anchors.fill: flick
                clip: true
                contentHeight: widgetCol.implicitHeight + 40
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: widgetCol
                    width: parent.width - 20
                    Row {
                        spacing: 8
                        Tile { visible: !!root.editing && root.editing.i > 0; label: "◄ EARLIER"; onPicked: root.moveWidget(-1) }
                        Tile { visible: !!root.editing && root.editing.i < root.editList.length - 1; label: "LATER ►"; onPicked: root.moveWidget(1) }
                        Tile { label: "REMOVE"; alarm: true; onPicked: root.removeWidget() }
                    }
                    Repeater {
                        model: root.mode === "" ? [] : root.editRows
                        Line { required property var modelData; r: modelData; width: widgetCol.width }
                    }
                }
            }
            Bar { view: widgetView; visible: widgetView.visible && part < 1 }

            // ── a long list: groups, a filter, and tiles (pictures or live widgets) or lines ──
            Item {
                id: pickView
                visible: root.mode === "pick"
                anchors.fill: flick
                readonly property var pi: SetJs.PICS[root.pick.pics || ""]
                readonly property bool live: root.pick.items.some(i => i.spec)
                readonly property bool lines: !pi && !live
                Flow {
                    id: pickTabs
                    width: parent.width
                    spacing: 6
                    Rectangle {
                        visible: root.pick.items.length > 14
                        width: 170; height: 32
                        color: "transparent"; border.color: filter.activeFocus ? Theme.accent : Qt.alpha(Theme.main, 0.6)
                        TextInput {
                            id: filter
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true; maximumLength: 60
                            color: Theme.ink; font.family: Theme.mono; font.pixelSize: 13
                            onTextChanged: root.pickQuery = text
                            Connections { target: root; function onPickChanged() { filter.text = ""; } }
                            Keys.onEscapePressed: { text = ""; keys.forceActiveFocus(); }
                        }
                        MText { visible: !filter.text; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "Find"; color: Qt.alpha(Theme.ink, 0.45); font.pixelSize: 12 }
                    }
                    Repeater {
                        model: root.pickGroups
                        Tile { required property string modelData; label: modelData.toUpperCase(); on: !root.pickQuery && root.pickGroup === modelData; onPicked: { filter.text = ""; root.pickGroup = modelData; } }
                    }
                }
                GridView {
                    id: pickGrid
                    readonly property int cols: pickView.lines ? 1 : Math.max(1, Math.floor(width / (pickView.pi ? pickView.pi[0] + 12 : 210)))
                    anchors { top: pickTabs.bottom; topMargin: pickTabs.height ? 10 : 0; left: parent.left; right: parent.right; rightMargin: 14; bottom: parent.bottom }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    cellWidth: Math.floor(width / cols)
                    cellHeight: pickView.lines ? 56 : pickView.pi ? (cellWidth - 16) * pickView.pi[1] + 76 : 196
                    model: root.pickItems
                    delegate: Item {
                        id: pt
                        required property var modelData
                        readonly property bool on: !!modelData.on && !!modelData.on()
                        width: pickGrid.cellWidth; height: pickGrid.cellHeight
                        Rectangle {
                            id: ptBox
                            anchors { fill: parent; rightMargin: pickView.lines ? 0 : 10; bottomMargin: pickView.lines ? 4 : 10 }
                            color: pt.on ? Qt.alpha(Theme.main, 0.22) : ptHover.containsMouse ? Qt.alpha(Theme.main, 0.14) : Qt.alpha(Theme.bg, 0.6)
                            border.color: pt.modelData.alarm ? Theme.alarm : pt.on || ptHover.containsMouse ? Theme.main : Qt.alpha(Theme.main, 0.35)
                            border.width: pt.on ? 3 : 1
                            clip: true
                            Tile { visible: art; x: 3; y: 3; width: parent.width - 6; height: picH + 6; border.width: 0; readonly property real picH: (width - 6) * ratio; pic: pt.modelData.pic || ""; ratio: pickView.pi ? pickView.pi[1] : 1 }
                            // the widget itself, small and running
                            Item {
                                visible: !!pt.modelData.spec
                                x: 8; y: 8; width: parent.width - 16; height: 110; clip: true
                                KitHost {
                                    id: kit
                                    active: !!pt.modelData.spec && !!root.frame
                                    spec: pt.modelData.spec || "clock"; frame: root.frame; desktop: true; cardWidth: 380
                                    readonly property real fit: item ? Math.min(1, parent.width / Math.max(1, item.implicitWidth), parent.height / Math.max(1, item.implicitHeight)) : 1
                                    transformOrigin: Item.TopLeft; scale: fit
                                    x: item ? (parent.width - item.implicitWidth * fit) / 2 : 0; y: item ? (parent.height - item.implicitHeight * fit) / 2 : 0
                                }
                            }
                            Column {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                                spacing: 2
                                MText { width: parent.width; raw: pt.modelData.label + (pt.on ? "  ✓" : ""); maxLength: 80; font.family: Theme.headline; font.weight: Font.Bold; font.pixelSize: 13; color: pt.modelData.alarm ? Theme.alarm : pt.on ? Theme.main : Theme.ink }
                                MText { width: parent.width; height: pickView.lines ? 15 : 32; wrapMode: Text.Wrap; maximumLineCount: pickView.lines ? 1 : 2; raw: pt.modelData.note || ""; maxLength: 200; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.65) }
                            }
                            MouseArea { id: ptHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pt.modelData.act() }
                        }
                    }
                }
                Bar { view: pickGrid }
            }

            // ── wallpaper picker: the folder's images as a grid; click one to use it ──
            Item {
                visible: root.mode === "wall"
                anchors.fill: flick
                // the colors the pointed-at image would give (colors from wallpaper)
                ColorQuantizer {
                    id: previewQ
                    source: root.mode === "wall" && wallFiles.count ? "file://" + String(wallFiles.get(root.pickIndex, "filePath")).split("/").map(encodeURIComponent).join("/") : ""
                    depth: 4
                    rescaleSize: 128
                }
                Row {
                    id: pal
                    readonly property var p: PaletteJs.fromSwatches(previewQ.colors)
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
                    anchors { top: pal.bottom; topMargin: 12; left: parent.left; right: parent.right; rightMargin: 14; bottom: parent.bottom }
                    clip: true
                    cellWidth: root.side ? 230 : 280; cellHeight: root.side ? 150 : 180
                    model: root.mode === "wall" ? wallFiles : null      // not every picture each time settings opens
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
                                MText { visible: parent.status === Image.Error; anchors.centerIn: parent; text: "CAN'T READ THIS ONE"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.alarm }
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
        }
    }
    Cut { id: cut }
}
