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

// Settings screen. A schematic of the screen on the left: click a part (bars, dock, alerts, …) or Tab /
// Shift+Tab, and its settings open beside it. The selected setting gets a brief on the right in plain words
// (settings.js): what it does, what it is now, and what each key will change it to. ↑↓ pick a line, ←→ or Enter change it, Del puts a value back to automatic,
// Esc steps back / closes. Widget lists: Enter edits the list (←→ pick, Shift+←→ move, Del remove,
// Enter on + opens the catalog). Every change is written to config.json at once (the same file you can
// edit by hand) and applies live. The wallpaper line opens a picker over the wallpaper folder.
PanelWindow {
    id: root
    property bool open: false
    property int current: 0
    property string mode: ""                // "" | "edit" (typing a color/text) | "pick" (wallpaper grid)
    property string buffer: ""
    property bool fresh: false              // the old value is shown but the first key replaces it (like a selected field)
    property string flash: ""
    property int pickIndex: 0
    property point hoverAt: Qt.point(-1, -1)  // last pointer spot over the picker: arrow keys scroll tiles under a still pointer
    property int page: 0
    property string target: "*"             // which monitor the layout pages edit ("*" = all)
    property int listIndex: 0               // mode "list": cursor in a widget list; == length means "+"
    property int catIndex: 0                // mode "catalog"
    property var panels                     // shell.qml's panels (desktop edit mode)
    property real selY: 0                   // middle of the selected row, in the list's coordinates (the leader starts there)
    property real zoneX: 0                  // right middle of the clicked schematic part, in the board's coordinates
    property real zoneY: 0
    function openPart(p, edge) {
        if (mode !== "") return;
        page = p;
        if (edge) edgeSel = edge;
    }
    signal rowHit()

    // one part per area of the screen schematic (and the boxes under it), in Tab order; settings.js PAGES has one line each
    readonly property var pages: ["BARS", "SIDEBAR", "DOCK", "DESKTOP", "WALLPAPER", "WINDOWS", "ALERTS", "METER", "LAUNCHER", "COLORS", "MOTION", "AWAY", "SERVICES", "CAPTURE", "ONI"]
    readonly property var rows: [layoutRows, sideRows, dockRows, deskRows, wallRows, windowRows, alertRows, meterRows, launcherRows, colorRows, timingRows, awayRows, serviceRows, captureRows, oniRows][page]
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
    readonly property var serviceRows: fRows("bluetooth").concat(fRows("weather"), lookPick(["clipboard", "calendar"]))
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
    onPageChanged: { current = 0; mode = ""; flash = ""; }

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
        { hid: "layout.style", group: edgeGroup, label: "Style", kind: "choice", choices: LayoutJs.STYLES, get: () => prof.edges[edgeSel].style, set: v => edgeSet("style", v) },
        { hid: "layout.look", group: edgeGroup, label: "Look", kind: "choice", choices: LayoutJs.LOOKS, get: () => prof.edges[edgeSel].look || "plain", set: v => edgeSet("look", v) },
        { hid: "layout.size", group: edgeGroup, label: "Thickness", kind: "number", min: 8, max: 160, step: 2, get: () => prof.edges[edgeSel].size || LayoutJs.PRESETS.bar.edges.top.size, set: v => edgeSet("size", v) },
        { hid: "layout.margin", group: edgeGroup, label: "Margin", kind: "number", min: 0, max: 200, step: 2, get: () => prof.edges[edgeSel].margin, set: v => edgeSet("margin", v) },
        { hid: "layout.opacity", group: edgeGroup, label: "Opacity", kind: "number", min: 0, max: 1, step: 0.05, get: () => prof.edges[edgeSel].opacity, set: v => edgeSet("opacity", v) },
        { hid: "layout.autohide", group: edgeGroup, label: "Autohide", kind: "choice", choices: LayoutJs.AUTOHIDE, get: () => prof.edges[edgeSel].autohide, set: v => edgeSet("autohide", v) },
        { hid: "layout.start", group: edgeGroup, label: "Start", kind: "widgets", catalog: LayoutJs.WIDGETS, get: () => prof.edges[edgeSel].start, set: v => edgeSet("start", v) },
        { hid: "layout.center", group: edgeGroup, label: "Center", kind: "widgets", catalog: LayoutJs.WIDGETS, get: () => prof.edges[edgeSel].center, set: v => edgeSet("center", v) },
        { hid: "layout.end", group: edgeGroup, label: "End", kind: "widgets", catalog: LayoutJs.WIDGETS, get: () => prof.edges[edgeSel].end, set: v => edgeSet("end", v) }
    ]
    readonly property var sideRows: [
        monitorRow,
        { hid: "side.mode", group: "Sidebar", label: "Sidebar", kind: "choice", choices: LayoutJs.SIDEBAR_MODES, get: () => prof.sidebar.mode, set: v => secSet("sidebar", "mode", v) },
        { hid: "side.side", group: "Sidebar", label: "Side", kind: "choice", choices: ["left", "right"], get: () => prof.sidebar.side, set: v => secSet("sidebar", "side", v) },
        { hid: "side.width", group: "Sidebar", label: "Width", kind: "number", min: 200, max: 900, step: 10, get: () => prof.sidebar.width, set: v => secSet("sidebar", "width", v) },
        { hid: "side.widgets", group: "Sidebar", label: "Widgets", kind: "widgets", catalog: LayoutJs.KIT, get: () => prof.sidebar.widgets, set: v => secSet("sidebar", "widgets", v) }
    ]
    readonly property var dockRows: [
        monitorRow,
        { hid: "dock.mode", group: "Dock", label: "Dock", kind: "choice", choices: LayoutJs.DOCK_MODES, get: () => prof.dock.mode, set: v => secSet("dock", "mode", v) },
        { hid: "dock.edge", group: "Dock", label: "Edge", kind: "choice", choices: LayoutJs.EDGES, get: () => prof.dock.edge, set: v => secSet("dock", "edge", v) },
        { hid: "dock.iconSize", group: "Dock", label: "Icon size", kind: "number", min: 16, max: 128, step: 2, get: () => prof.dock.iconSize, set: v => secSet("dock", "iconSize", v) },
        { hid: "dock.running", group: "Dock", label: "Running apps", kind: "bool", get: () => prof.dock.running, set: v => secSet("dock", "running", v) },
        { hid: "dock.launcher", group: "Dock", label: "Launcher button", kind: "bool", get: () => prof.dock.launcher, set: v => secSet("dock", "launcher", v) },
        { hid: "dock.pinned", group: "Dock", label: "Pinned apps", kind: "text", get: () => prof.dock.pinned.join(", "), set: v => secSet("dock", "pinned", v.split(",").map(x => x.trim()).filter(x => x)) }
    ]
    readonly property var deskRows: [
        monitorRow,
        { hid: "desk.widgets", group: "Desktop", label: "Desktop widgets", kind: "widgets", catalog: LayoutJs.KIT, get: () => prof.desktop, set: v => patchLayout((l, o) => o.desktop = v) },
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
        { hid: "screens.corner", group: "Popups", label: "Popup corner", kind: "choice", choices: ["topLeft", "topRight", "bottomLeft", "bottomRight"], get: () => Config.screens.notifications.corner, set: v => screenSet(["notifications", "corner"], v) },
        { hid: "screens.max", group: "Popups", label: "Max popups", kind: "number", min: 1, max: 10, step: 1, get: () => Config.screens.notifications.max, set: v => screenSet(["notifications", "max"], v) },
        tRow("Popup stays", "notification", 1000, 120000, 500, "Popups"),
        { hid: "screens.breaking", group: "Critical", label: "Critical band", kind: "bool", get: () => Config.screens.breaking, set: v => screenSet(["breaking"], v) },
        tRow("Critical band runs", "breaking", 500, 20000, 100, "Critical")
    ].concat(fRows("gameMode"), fRows("notifs"))
    readonly property var meterRows: [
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
        if (r.kind === "widgets") return v.length ? v.map(wname).join(" · ") : "EMPTY";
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
    function step(dir) {
        const r = rows[current], v = SetJs.nextValue(r, value(r), dir);
        if (v !== undefined) write(r, v);
    }
    function activate() {
        const r = rows[current];
        if (r.kind === "choice") step(1);
        else if (r.kind === "bool") write(r, !value(r));
        else if (r.kind === "wallpaper") { mode = "pick"; pickIndex = Math.max(0, wallFiles.indexOf("file://" + Config.wallpaper)); title.play(); }
        else if (r.kind === "widgets") { mode = "list"; listIndex = 0; title.play(); }
        else { mode = "edit"; buffer = String(value(r) ?? "") || (r.kind === "color" ? "#" : ""); fresh = !!value(r); title.play(); }
    }
    function commitEdit() {
        const r = rows[current];
        if (r.kind === "color" && !PaletteJs.isColor(buffer)) { flash = "REFUSED // USE #RRGGBB OR #AARRGGBB"; cut.cut(2); return; }
        if (r.kind === "number") {
            const n = Number(buffer);
            if (buffer.trim() === "" || !isFinite(n) || n < r.min || n > r.max) { flash = "REFUSED // " + r.min + " TO " + r.max; cut.cut(2); return; }
            mode = ""; write(r, n); buffer = ""; return;
        }
        mode = ""; write(r, buffer.trim()); buffer = "";
    }
    // widget lists
    readonly property var listVal: mode === "list" || mode === "catalog" ? value(rows[current]) : []
    readonly property var catalogIds: mode === "catalog" ? Object.keys(rows[current].catalog) : []
    function listMove(dir) {
        const l = listVal.slice(), i = listIndex, j = i + dir;
        if (i >= l.length || j < 0 || j >= l.length) return;
        const t = l[i]; l[i] = l[j]; l[j] = t;
        listIndex = j;
        write(rows[current], l);
    }
    function listRemove() {
        if (listIndex >= listVal.length) return;
        const l = listVal.slice(); l.splice(listIndex, 1);
        write(rows[current], l);
        listIndex = Math.min(listIndex, l.length);
    }
    // bar widgets take a look of their own over the bar's (mix and match); kit widgets only where they have styles
    readonly property bool listLooks: (mode === "list" || mode === "catalog") && !!rows[current] && (rows[current].catalog === LayoutJs.WIDGETS
        || rows[current].catalog === LayoutJs.KIT && listIndex < listVal.length && !!LayoutJs.KIT_STYLES[LayoutJs.widgetId(listVal[listIndex])])
    function listLook(dir) {
        if (!listLooks || listIndex >= listVal.length) return;
        const l = listVal.slice(); l[listIndex] = LayoutJs.stepLook(l[listIndex], dir);
        write(rows[current], l);
    }
    function chipName(w) { const lk = LayoutJs.widgetLook(w); return wname(w) + (lk ? " · " + lk.toUpperCase() : ""); }
    function catalogAdd(i) {
        const id = catalogIds[i];
        if (!id) return;
        const l = listVal.slice(); l.splice(listIndex, 0, id);
        mode = "list";
        write(rows[current], l);
        listIndex++;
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

    // one clickable part of the schematic. Solid when it is on, hollow when off, filled when its settings are open.
    component Zone: Rectangle {
        id: zone
        property int part: 0
        property string edge: ""                // the edge bands also pick which edge the BARS lines edit
        property string label: ""
        property bool ghost: false
        property bool vertical: false
        property int labelAt: Qt.AlignCenter
        readonly property bool active: root.page === part && (edge === "" || edge === root.edgeSel)
        readonly property bool hot: zHover.containsMouse
        function report() {
            if (!active) return;
            const p = mapToItem(board, width, height / 2);
            root.zoneX = p.x; root.zoneY = p.y;
        }
        onActiveChanged: if (active) { Qt.callLater(report); zRet.play(0, 320); }
        onXChanged: Qt.callLater(report)
        onYChanged: Qt.callLater(report)
        onWidthChanged: Qt.callLater(report)
        Component.onCompleted: report()
        Connections { target: root; function onOpenChanged() { Qt.callLater(zone.report); } }
        // moves follow the setting, so a change shows where it lands
        Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
        property real fill: 0.14
        color: active ? Theme.main : root.page === part ? Qt.alpha(Theme.main, 0.35) : ghost ? "transparent" : Qt.alpha(Theme.main, hot ? 0.3 : fill)
        border.color: hot ? Theme.accent : Qt.alpha(Theme.main, ghost ? 0.35 : 0.8)
        border.width: hot ? 2 : 1
        MText {
            visible: zone.label !== ""
            anchors.centerIn: zone.labelAt === Qt.AlignCenter ? parent : undefined
            anchors.left: zone.labelAt !== Qt.AlignCenter ? parent.left : undefined
            anchors.top: zone.labelAt !== Qt.AlignCenter ? parent.top : undefined
            anchors.leftMargin: scr.u * 22
            anchors.topMargin: scr.t + scr.u * 1.5
            rotation: zone.vertical ? -90 : 0
            text: zone.label + (zone.ghost ? " · OFF" : "")
            font.family: Theme.micro; font.pixelSize: 9
            color: zone.active ? Theme.bg : zone.ghost ? Qt.alpha(Theme.main, 0.6) : Theme.main
        }
        Reticle { id: zRet; anchors.fill: parent; visible: zone.active; rings: 2; gap: 5; lineWidth: 1; color: Theme.accent }
        MouseArea { id: zHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.openPart(zone.part, zone.edge) }
    }
    // a part with no place on the screen (colors, motion, …): a plug under the schematic with its state now
    component Plug: Rectangle {
        id: plug
        property int part: 0
        property string label: ""
        property string sub: ""
        property bool swatch: false
        readonly property bool active: root.page === part
        width: (schem.width - 12) / 3; height: 44
        color: active ? Theme.main : plugHover.containsMouse ? Qt.alpha(Theme.main, 0.2) : "transparent"
        border.color: plugHover.containsMouse ? Theme.accent : Qt.alpha(Theme.main, 0.6)
        function report() {
            if (!active) return;
            const p = mapToItem(board, width, height / 2);
            root.zoneX = p.x; root.zoneY = p.y;
        }
        // after the layout settles: the panel sizes itself only once it is shown
        onActiveChanged: Qt.callLater(report)
        onXChanged: Qt.callLater(report)
        onYChanged: Qt.callLater(report)
        onWidthChanged: Qt.callLater(report)
        Connections { target: root; function onOpenChanged() { Qt.callLater(plug.report); } }
        Column {
            x: 7; anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            MText { text: plug.label; font.family: Theme.micro; font.pixelSize: 11; color: plug.active ? Theme.bg : Theme.main }
            Row {
                spacing: 4
                Row {
                    visible: plug.swatch
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: ["bg", "main", "accent", "ink"]; Rectangle { required property string modelData; width: 8; height: 8; color: Theme[modelData]; border.color: Qt.alpha(Theme.ink, 0.4) } }
                }
                MText { width: plug.width - 14 - (plug.swatch ? 36 : 0); elide: Text.ElideRight; text: plug.sub; font.family: Theme.micro; font.pixelSize: 9; color: plug.active ? Theme.bg : Qt.alpha(Theme.ink, 0.7) }
            }
        }
        MouseArea { id: plugHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.openPart(plug.part, "") }
    }

    // one line of the brief: a key block, the value that key gives, and what that value means
    component Plate: RowLayout {
        id: plate
        property bool now: false
        property string key: ""
        property string value: ""
        property string note: ""
        property var swatch: null              // a channel's colors, so a channel change shows what it will look like
        Layout.fillWidth: true
        spacing: 14
        Rectangle {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: plate.now ? 8 : 3
            implicitWidth: 96; implicitHeight: 22
            color: plate.now ? Theme.main : "transparent"
            border.color: plate.now ? Theme.main : Theme.accent
            MText { anchors.centerIn: parent; text: plate.key; font.family: Theme.micro; font.pixelSize: 11; color: plate.now ? Theme.bg : Theme.accent }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            MText {
                Layout.fillWidth: true
                raw: plate.value
                maxLength: 160
                font.family: Theme.headline; font.weight: Font.Black
                font.pixelSize: plate.now ? 32 : 20
                font.variableAxes: ({ "wdth": 125 })
                color: plate.now ? Theme.ink : Theme.accent
            }
            Row {
                visible: !!plate.swatch
                spacing: 0
                Repeater {
                    model: ["bg", "main", "accent", "ink"]
                    Rectangle {
                        required property string modelData
                        width: plate.now ? 44 : 30; height: plate.now ? 14 : 10
                        color: plate.swatch ? plate.swatch[modelData] : "transparent"
                        border.color: Qt.alpha(Theme.ink, 0.3)
                    }
                }
            }
            MText {
                visible: plate.note !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                raw: plate.note
                maxLength: 240
                color: Qt.alpha(Theme.ink, 0.65)
            }
        }
    }

    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: open || stage.progress > 0 || flood.level > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    onOpenChanged: {
        mode = ""; buffer = ""; flash = "";
        if (open && panels) panels.desktopEdit = false;
        if (open) { collapse.reset(); flood.flood(220); intro.restart(); keys.forceActiveFocus(); }
        else { intro.stop(); collapse.run(); flood.drain(160); }
    }
    SequentialAnimation {
        id: intro
        PauseAnimation { duration: Theme.dur(200) }
        ScriptAction { script: { stage.show(Theme.tSlow); title.play(); flood.drain(380); } }
    }

    FolderListModel {
        id: wallFiles
        folder: root.open ? "file://" + Config.wallpaperDir.split("/").map(encodeURIComponent).join("/") : ""
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    Flood { id: flood; anchors.fill: parent; color: Theme.main; dir: "up" }

    Wipe {
        id: stage
        anchors.fill: parent
        dir: "down"
        progress: 0
        barColor: Theme.accent

        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.bg, 0.96) }
        Scanlines { anchors.fill: parent; strength: 0.1 }
        MouseArea { anchors.fill: parent; onClicked: if (root.mode === "") root.open = false }

        // huge sideways word
        Item {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: title.implicitHeight * 0.8
            clip: true
            ScrambleText {
                id: title
                anchors.centerIn: parent
                rotation: -90
                target: root.mode === "pick" ? "ARCHIVE" : root.mode === "edit" ? "INPUT" : root.mode === "catalog" ? "CATALOG" : root.mode === "list" ? "ARRANGE" : "CONFIG"
                font.family: Theme.headline; font.weight: Font.Black
                font.pixelSize: Math.min(200, root.height * 0.18)
                font.variableAxes: ({ "wdth": 125 })
                color: root.mode === "" ? Theme.main : Theme.accent
            }
        }

        Item {
            id: keys
            anchors.fill: parent
            focus: root.open
            Keys.onPressed: event => {
                event.accepted = true;
                const k = event.key;
                if (root.mode === "edit") {
                    const r = root.rows[root.current];
                    const max = r.kind === "color" ? 9 : 200;
                    if (k === Qt.Key_Escape) { root.mode = ""; root.buffer = ""; }
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) root.commitEdit();
                    else if (k === Qt.Key_Backspace) root.buffer = root.fresh ? "" : root.buffer.slice(0, -1);
                    else if (event.text && event.text.charCodeAt(0) >= 32
                             && (r.kind !== "color" || /^[#0-9A-Fa-f]$/.test(event.text))) {
                        if (root.fresh) root.buffer = "";
                        if (root.buffer.length < max) root.buffer += event.text;
                    } else return;
                    root.fresh = false;
                    return;
                }
                if (root.mode === "list") {
                    const n = root.listVal.length;
                    const shift = event.modifiers & Qt.ShiftModifier;
                    if (k === Qt.Key_Escape) root.mode = "";
                    else if ((k === Qt.Key_Right || k === Qt.Key_L) && shift) root.listMove(1);
                    else if ((k === Qt.Key_Left || k === Qt.Key_H) && shift) root.listMove(-1);
                    else if (k === Qt.Key_Right || k === Qt.Key_L) root.listIndex = Math.min(n, root.listIndex + 1);
                    else if (k === Qt.Key_Left || k === Qt.Key_H) root.listIndex = Math.max(0, root.listIndex - 1);
                    else if (k === Qt.Key_Delete || k === Qt.Key_Backspace) root.listRemove();
                    else if (k === Qt.Key_Up || k === Qt.Key_K) root.listLook(-1);
                    else if (k === Qt.Key_Down || k === Qt.Key_J) root.listLook(1);
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) { if (root.listIndex >= n) { root.mode = "catalog"; root.catIndex = 0; } }
                    return;
                }
                if (root.mode === "catalog") {
                    const n = root.catalogIds.length, cols = 6;
                    if (k === Qt.Key_Escape) root.mode = "list";
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.catalogAdd(root.catIndex);
                    else if (k === Qt.Key_Right || k === Qt.Key_L) root.catIndex = Math.min(n - 1, root.catIndex + 1);
                    else if (k === Qt.Key_Left || k === Qt.Key_H) root.catIndex = Math.max(0, root.catIndex - 1);
                    else if (k === Qt.Key_Down || k === Qt.Key_J) root.catIndex = Math.min(n - 1, root.catIndex + cols);
                    else if (k === Qt.Key_Up || k === Qt.Key_K) root.catIndex = Math.max(0, root.catIndex - cols);
                    return;
                }
                if (root.mode === "pick") {
                    const n = wallFiles.count, cols = grid.columns;
                    if (k === Qt.Key_Escape) root.mode = "";
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) root.pickWallpaper();
                    else if (n === 0) return;
                    else if (k === Qt.Key_Right || k === Qt.Key_L) root.pickIndex = Math.min(n - 1, root.pickIndex + 1);
                    else if (k === Qt.Key_Left || k === Qt.Key_H) root.pickIndex = Math.max(0, root.pickIndex - 1);
                    else if (k === Qt.Key_Down || k === Qt.Key_J) root.pickIndex = Math.min(n - 1, root.pickIndex + cols);
                    else if (k === Qt.Key_Up || k === Qt.Key_K) root.pickIndex = Math.max(0, root.pickIndex - cols);
                    return;
                }
                if (k === Qt.Key_Escape) root.open = false;
                else if (k === Qt.Key_Tab) root.page = (root.page + 1) % root.pages.length;
                else if (k === Qt.Key_Backtab) root.page = (root.page + root.pages.length - 1) % root.pages.length;
                else if (k === Qt.Key_Down || k === Qt.Key_J) root.current = Math.min(root.rows.length - 1, root.current + 1);
                else if (k === Qt.Key_Up || k === Qt.Key_K) root.current = Math.max(0, root.current - 1);
                else if (k === Qt.Key_Right || k === Qt.Key_L) root.step(1);
                else if (k === Qt.Key_Left || k === Qt.Key_H) root.step(-1);
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.activate();
                else if (k === Qt.Key_Delete || k === Qt.Key_Backspace) {
                    const r = root.rows[root.current];
                    if (root.clearable(r)) root.write(r, "");
                }
            }
        }

        // ── the board: header and page tabs on top, grouped rows on the left, and on the right the
        // brief for the selected row: what it does, what it is now, what each key changes it to ──
        Item {
            id: board
            visible: root.mode !== "pick" && root.mode !== "catalog"
            x: Math.max(220, root.width * 0.14)
            y: root.height * 0.07
            width: Math.min(root.width - x - 60, 1560)
            height: root.height - y - 30

            ColumnLayout {
                id: head
                width: parent.width
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Headline { text: "System config"; font.pixelSize: 30 }
                    Item { Layout.fillWidth: true }
                    MText {
                        raw: "FILE // " + Config.path
                        maxLength: 200
                        Layout.maximumWidth: 420
                        elide: Text.ElideMiddle
                        font.family: Theme.micro
                        color: Theme.main
                    }
                }
                MText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: root.mode === "list" ? "←→ PICK A WIDGET   " + (root.listLooks ? "↑↓ OR SCROLL ITS LOOK   " : "") + "SHIFT+←→ MOVE IT   DEL REMOVE IT   ENTER ON + ADD ONE   ESC DONE"
                        : root.mode === "edit" ? "TYPE THE NEW VALUE   ENTER SAVE   ESC KEEP THE OLD ONE"
                        : "CLICK A PART OF THE SCREEN (OR TAB)   ↑↓ PICK A SETTING   ←→ CHANGE IT   ENTER EDIT   DEL BACK TO AUTO   ESC CLOSE"
                    font.family: Theme.micro
                    color: Qt.alpha(Theme.ink, 0.6)
                }
            }

            // ── the schematic: a drawing of your screen as the config has it now. Click a part and its
            // settings open beside it; changes move the drawing too (popup corner, dock edge, bars) ──
            Column {
                id: schem
                anchors { top: head.bottom; topMargin: 18 }
                width: board.width * 0.27
                spacing: 10

                RowLayout {
                    width: parent.width
                    Rectangle {
                        implicitWidth: scrTag.implicitWidth + 16; implicitHeight: 18
                        color: Theme.main
                        MText { id: scrTag; anchors.centerIn: parent; text: "SCHEMATIC // " + (root.target === "*" ? "ALL SCREENS" : root.target); font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
                    }
                    Item { Layout.fillWidth: true }
                    MText { visible: root.page !== 9 && root.page !== 10; text: "LIVE"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.accent }
                }

                Item {
                    id: scr
                    readonly property real u: width / 100          // one schematic unit
                    readonly property real t: u * 4                // edge band thickness
                    readonly property var p: root.prof
                    width: parent.width; height: width * 9 / 16

                    // the wallpaper is everything no other part covers
                    Zone {
                        part: 4; label: "WALLPAPER"; ghost: !Config.fileConfig.background
                        anchors.fill: parent
                        fill: 0.04
                        labelAt: Qt.AlignTop | Qt.AlignLeft       // above the windows, where nothing else sits
                        MarkGrid { anchors.fill: parent; pitch: 26; color: Theme.main; opacity: 0.25; z: -1 }
                    }
                    Zone {
                        part: 3; label: "DESK"; ghost: !scr.p.desktop.length
                        x: scr.t + scr.u * 3; y: scr.t + scr.u * 5; width: scr.u * 13; height: scr.u * 24
                    }
                    // two windows; the focused one wears the brackets when they are on
                    Zone {
                        id: wins
                        part: 5; label: ""
                        x: scr.u * 22; y: scr.u * 11; width: scr.u * 52; height: scr.u * 33
                        Rectangle { x: 0; y: scr.u * 3; width: parent.width * 0.52; height: parent.height - scr.u * 3; color: "transparent"; border.color: Qt.alpha(Theme.ink, 0.5); opacity: Config.screens.veil ? 0.45 : 1 }
                        Rectangle {
                            id: focusWin
                            x: parent.width * 0.56; y: 0; width: parent.width * 0.44; height: parent.height - scr.u * 5
                            color: "transparent"; border.color: Theme.ink
                            Repeater {
                                model: Config.screens.targets ? 4 : 0
                                Rectangle {
                                    required property int index
                                    width: 7; height: 7; color: "transparent"; border.color: Theme.accent; border.width: 2
                                    x: index % 2 ? focusWin.width - 3 : -4; y: index > 1 ? focusWin.height - 3 : -4
                                }
                            }
                        }
                        MText { anchors { left: parent.left; top: parent.top; margins: 3 } text: "WINDOWS"; font.family: Theme.micro; font.pixelSize: 9; color: wins.active ? Theme.bg : Theme.main }
                    }
                    Zone {
                        part: 1; label: "SIDEBAR"; ghost: scr.p.sidebar.mode === "off"
                        x: scr.p.sidebar.side === "left" ? scr.t : parent.width - scr.t - width
                        y: scr.t; width: scr.u * 17; height: parent.height - scr.t * 2
                        vertical: true
                    }
                    Zone {
                        readonly property string e: scr.p.dock.edge
                        readonly property bool side: e === "left" || e === "right"
                        part: 2; label: "DOCK"; ghost: scr.p.dock.mode === "off"
                        width: side ? scr.u * 5 : scr.u * 26; height: side ? scr.u * 26 : scr.u * 5
                        x: e === "left" ? scr.t + scr.u : e === "right" ? parent.width - scr.t - scr.u - width : (parent.width - width) / 2
                        y: e === "top" ? scr.t + scr.u : e === "bottom" ? parent.height - scr.t - scr.u - height : (parent.height - height) / 2
                        vertical: side
                    }
                    Zone {
                        readonly property string pos: Config.screens.osd.position
                        part: 7; label: "METER"; ghost: pos === "off"
                        width: scr.u * 18; height: scr.u * 4
                        x: parent.width * 0.62 - width / 2
                        y: pos === "top" ? scr.t + scr.u * 2 : parent.height - scr.t - scr.u * 12
                    }
                    Zone {
                        part: 8; label: "LAUNCHER"
                        x: scr.u * 34; y: scr.u * 20; width: scr.u * 26; height: scr.u * 8
                    }
                    Zone {
                        readonly property string c: Config.screens.notifications.corner
                        part: 6; label: "ALERTS"
                        width: scr.u * 15; height: scr.u * 10
                        x: c.indexOf("Left") > 0 ? scr.t + scr.u * 2 : parent.width - scr.t - scr.u * 2 - width
                        y: c.indexOf("top") === 0 ? scr.t + scr.u * 2 : parent.height - scr.t - scr.u * 2 - height
                    }
                    // colors and motion change every part: the whole drawing is marked
                    Rectangle {
                        visible: root.page === 9 || root.page === 10
                        anchors { fill: parent; margins: -5 }
                        z: 3
                        color: "transparent"
                        border.color: Theme.accent; border.width: 2
                        Rectangle {
                            anchors { right: parent.right; bottom: parent.top; bottomMargin: -2 }
                            width: allTag.implicitWidth + 12; height: 16
                            color: Theme.accent
                            MText { id: allTag; anchors.centerIn: parent; text: "CHANGES THE WHOLE SCREEN"; font.family: Theme.micro; font.pixelSize: 9; color: Theme.bg }
                        }
                    }
                    // the four edge bands; "none" ones are drawn hollow so you can still click to add a bar
                    Repeater {
                        model: LayoutJs.EDGES
                        Zone {
                            required property string modelData
                            readonly property bool h: modelData === "top" || modelData === "bottom"
                            part: 0; edge: modelData; label: modelData.toUpperCase()
                            ghost: !scr.p.edges[modelData] || scr.p.edges[modelData].style === "none"
                            vertical: !h
                            x: modelData === "right" ? parent.width - scr.t : 0
                            y: modelData === "bottom" ? parent.height - scr.t : h ? 0 : scr.t
                            width: h ? parent.width : scr.t
                            height: h ? scr.t : parent.height - scr.t * 2
                        }
                    }
                }

                // the parts with no place on the screen: plugs under the schematic
                Grid {
                    width: parent.width
                    columns: 3
                    spacing: 6
                    Plug { part: 9; label: "COLORS"; sub: Config.colorSource === "wallpaper" ? "FROM WALLPAPER" : SetJs.words(Config.fileConfig.channel); swatch: true }
                    Plug { part: 10; label: "MOTION"; sub: SetJs.words(Config.fileConfig.intensity) + " · " + SetJs.human("timings.speed", "number", Config.timings.speed) }
                    Plug { part: 11; label: "AWAY"; sub: Config.fileConfig.idle.enabled ? "LOCK " + SetJs.human("idle.lockAfter", "number", Config.fileConfig.idle.lockAfter) : "TIMERS OFF" }
                    Plug { part: 12; label: "SERVICES"; sub: "WEATHER " + (Config.fileConfig.weather.enabled ? "ON" : "OFF") }
                    Plug { part: 13; label: "CAPTURE"; sub: "REPLAY " + (Config.fileConfig.record.replay ? "ON" : "OFF") }
                    Plug { part: 14; label: "ONI"; sub: Config.fileConfig.oni.enabled ? SetJs.words(Config.fileConfig.oni.provider) : "OFF" }
                }
            }

            // a leader from the clicked part to its settings
            Leader {
                id: zoneLead
                z: 2
                x1: root.zoneX; y1: root.zoneY
                x2: list.x - 4; y2: list.y + 22
                color: Theme.main
                Connections { target: root; function onPageChanged() { zoneLead.play(0, 260); } function onOpenChanged() { if (root.open) zoneLead.play(Theme.dur(420), 320); } }
            }

            ColumnLayout {
                id: list
                anchors { top: head.bottom; topMargin: 18 }
                x: schem.width + 36
                width: board.width * 0.4
                spacing: 0

                // the part's name and what it covers
                ScrambleText {
                    id: partHead
                    Layout.fillWidth: true
                    target: "// " + root.pages[root.page]
                    font.family: Theme.headline; font.weight: Font.Black
                    font.pixelSize: 34
                    font.variableAxes: ({ "wdth": 125 })
                    color: Theme.main
                    onTargetChanged: play()
                }
                MText {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 4
                    wrapMode: Text.Wrap
                    text: SetJs.PAGES[root.page] || ""
                    font.pixelSize: 15
                    color: Qt.alpha(Theme.ink, 0.8)
                }

                Repeater {
                    model: root.rows
                    ColumnLayout {
                        id: slot
                        required property var modelData
                        required property int index
                        readonly property string grp: root.groupOf(modelData)
                        readonly property bool newGroup: grp !== "" && (index === 0 || root.groupOf(root.rows[index - 1]) !== grp)
                        Layout.fillWidth: true
                        spacing: 0
                        onYChanged: row.report()

                        // group header: a filled tag and a rule
                        Item {
                            visible: slot.newGroup
                            Layout.fillWidth: true
                            Layout.preferredHeight: visible ? 30 : 0
                            Rectangle {
                                id: gTag
                                anchors { bottom: parent.bottom; bottomMargin: 5 }
                                width: gText.implicitWidth + 16; height: 18
                                color: Theme.main
                                MText { id: gText; anchors.centerIn: parent; text: slot.grp.toUpperCase(); font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
                            }
                            Rectangle { anchors { left: gTag.right; right: parent.right; verticalCenter: gTag.verticalCenter } height: 1; color: Qt.alpha(Theme.main, 0.45) }
                        }

                        Rectangle {
                            id: row
                            readonly property bool sel: slot.index === root.current
                            readonly property bool editing: sel && root.mode === "edit"
                            readonly property var val: { Config.fileConfig; root.target; root.edgeSel; return root.value(slot.modelData); }
                            readonly property string kind: slot.modelData.kind
                            // switches and short choice lists show every option; long lists show the one in use
                            readonly property var chips: kind === "bool" ? [false, true] : kind === "choice" && slot.modelData.choices.length <= 5 ? slot.modelData.choices : []
                            function report() { if (sel) root.selY = slot.y + y + height / 2; }
                            onSelChanged: report()
                            onYChanged: report()
                            onHeightChanged: report()
                            Layout.fillWidth: true
                            Layout.preferredHeight: sel ? 46 : 30
                            Behavior on Layout.preferredHeight { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
                            color: sel ? (editing ? Theme.accent : Theme.ink) : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.dur(Theme.tFast) } }
                            opacity: 0
                            transform: Translate { id: shift; x: 60 }
                            Connections { target: root; function onOpenChanged() { if (root.open) rowIn.restart(); } }
                            Component.onCompleted: { report(); if (root.open) rowIn.restart(); }      // a page switch builds new rows
                            SequentialAnimation {
                                id: rowIn
                                ScriptAction { script: { row.opacity = 0; shift.x = 60; } }
                                PauseAnimation { duration: Theme.dur(260 + slot.index * 28) }
                                ParallelAnimation {
                                    NumberAnimation { target: shift; property: "x"; to: 0; duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic }
                                    NumberAnimation { target: row; property: "opacity"; to: 1; duration: Theme.dur(180) }
                                }
                            }

                            Rectangle { visible: !row.sel; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.18) }
                            MText {
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                text: "C" + (root.page + 1) + "-" + String(slot.index + 1).padStart(2, "0")
                                font.family: Theme.micro
                                color: row.sel ? Theme.bg : Theme.main
                            }
                            MText {
                                x: 70; anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(0, values.x - x - 12)
                                text: slot.modelData.label.toUpperCase()
                                font.family: row.sel ? Theme.headline : Theme.mono
                                font.weight: row.sel ? Font.Black : Font.Normal
                                font.pixelSize: row.sel ? 20 : 13
                                color: row.sel ? Theme.bg : Theme.ink
                            }
                            // value: every option as a chip, a swatch + hex for colors, plain text otherwise
                            Row {
                                id: values
                                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                spacing: 5
                                Repeater {
                                    model: row.chips
                                    Rectangle {
                                        required property var modelData
                                        readonly property bool on: row.kind === "bool" ? !!row.val === modelData : row.val === modelData
                                        width: chipText.implicitWidth + 14; height: 22
                                        color: on ? (row.sel ? Theme.bg : Theme.main) : "transparent"
                                        border.color: row.sel ? Theme.bg : Qt.alpha(Theme.main, 0.5)
                                        MText {
                                            id: chipText
                                            anchors.centerIn: parent
                                            text: row.kind === "bool" ? (parent.modelData ? "ON" : "OFF") : root.shown(slot.modelData, parent.modelData)
                                            font.family: Theme.micro; font.pixelSize: 11
                                            color: parent.on ? (row.sel ? Theme.ink : Theme.bg) : (row.sel ? Theme.bg : Theme.main)
                                        }
                                    }
                                }
                                Rectangle {
                                    visible: row.kind === "color"
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22; height: 22
                                    border.color: row.sel ? Theme.bg : Theme.ink
                                    // the color in use right now, pinned or automatic
                                    color: row.editing && PaletteJs.isColor(root.buffer) ? root.buffer : (Theme[slot.modelData.key] || "transparent")
                                }
                                Repeater {
                                    model: row.kind === "widgets" ? row.val.length + (row.sel && root.mode === "list" ? 1 : 0) : 0
                                    Rectangle {
                                        required property int index
                                        readonly property bool plus: index >= row.val.length
                                        readonly property bool cur: row.sel && root.mode === "list" && index === root.listIndex
                                        width: wText.implicitWidth + 12; height: 22
                                        color: cur ? Theme.accent : "transparent"
                                        border.color: row.sel ? Theme.bg : Qt.alpha(Theme.main, 0.5)
                                        MText { id: wText; anchors.centerIn: parent; text: parent.plus ? "+" : root.chipName(row.val[parent.index]); font.family: Theme.micro; font.pixelSize: 10; color: parent.cur ? Theme.bg : (row.sel ? Theme.bg : Theme.main) }
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: root.mode === "list" && row.sel
                                            onClicked: { root.listIndex = parent.index; if (parent.plus) { root.mode = "catalog"; root.catIndex = 0; } }
                                            onWheel: wheel => { if (parent.plus) return; root.listIndex = parent.index; root.listLook(wheel.angleDelta.y > 0 ? -1 : 1); }
                                        }
                                    }
                                }
                                MText {
                                    visible: row.chips.length === 0 && (row.kind !== "widgets" || row.val.length === 0)
                                    anchors.verticalCenter: parent.verticalCenter
                                    raw: row.editing ? (root.fresh ? "[" + root.buffer + "]" : root.buffer + "▌")
                                        : (row.sel && row.kind !== "text" && row.kind !== "color" && row.kind !== "wallpaper" && row.kind !== "widgets" ? "◄ " + root.shown(slot.modelData) + " ►" : root.shown(slot.modelData))
                                    maxLength: 120
                                    width: Math.min(implicitWidth, 380)
                                    elide: Text.ElideLeft
                                    font.family: Theme.micro
                                    color: row.sel ? Theme.bg : (row.val !== "" && row.val !== undefined ? Theme.ink : Qt.alpha(Theme.ink, 0.45))
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { if (root.mode !== "") return; if (row.sel) root.activate(); else root.current = slot.index; }
                            }
                            Cut { id: rowCut }
                            Connections { target: root; function onRowHit() { if (row.sel) rowCut.cut(3); } }
                        }
                    }
                }

                // the last change, before ▶ after, in a block you can't miss
                Item { Layout.preferredHeight: 12 }
                Rectangle {
                    visible: root.flash !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: flashText.implicitHeight + 14
                    color: root.flash.indexOf("REFUSED") === 0 ? Theme.alarm : Theme.accent
                    ScrambleText {
                        id: flashText
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 20
                        target: root.flash
                        maxLength: 160
                        font.family: Theme.micro
                        color: Theme.bg
                        onTargetChanged: if (target) play()
                    }
                }
                MText {
                    visible: Config.warnings.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    wrapMode: Text.Wrap
                    raw: "FILE WARNINGS // " + Config.warnings.join(" / ")
                    maxLength: 400
                    font.family: Theme.micro
                    color: Theme.alarm
                }
            }

            // a leader from the selected row to its brief
            Leader {
                id: lead
                z: 2
                x1: list.x + list.width + 8; y1: list.y + root.selY
                x2: brief.x; y2: brief.y + 27
                color: Theme.accent
                Connections {
                    target: root
                    function onCurrentChanged() { lead.play(0, 220); }
                    function onPageChanged() { lead.play(200, 300); }
                    function onOpenChanged() { if (root.open) lead.play(Theme.dur(500), 360); }
                }
            }

            Frame {
                id: brief
                readonly property var r: root.rows[root.current]
                readonly property var h: r ? SetJs.help(r.hid) : ({})
                readonly property var v: { Config.fileConfig; root.target; root.edgeSel; return r ? root.value(r) : undefined; }
                readonly property bool steps: !!r && (r.kind === "choice" || r.kind === "bool" || r.kind === "number")
                readonly property var nextV: steps ? SetJs.nextValue(r, v, 1) : undefined
                readonly property var prevV: steps && r.kind !== "bool" ? SetJs.nextValue(r, v, -1) : undefined
                readonly property bool chan: !!r && r.hid === "look.channel"
                // the one line under a plate: what that value means, or that the arrows hit the end of the range
                function note(x) {
                    if (r.kind === "number" && x === v) return "Already at the " + (x >= r.max ? "top" : "bottom") + " of its range.";
                    return SetJs.about(r.hid, x);
                }
                visible: !!r
                anchors { top: list.top; topMargin: 14 }
                x: list.x + list.width + 50
                width: board.width - x
                height: briefCol.implicitHeight + 40
                color: Qt.alpha(Theme.bg, 0.92)
                border.width: 1
                border.color: Qt.alpha(Theme.main, 0.35)
                markColor: Theme.main
                mark: 10
                MarkGrid { anchors.fill: parent; pitch: 64; color: Theme.main; opacity: 0.14 }
                RuleBank {
                    id: briefRules
                    anchors { top: parent.bottom; topMargin: 18; right: parent.right }
                    width: parent.width * 0.6
                    rows: 6; pitch: 9; lineWidth: 2; seed: root.current + root.page * 31
                    from: "right"
                    color: Qt.alpha(Theme.main, 0.5)
                    Connections { target: root; function onCurrentChanged() { briefRules.play(0, 400); } function onOpenChanged() { if (root.open) briefRules.play(Theme.dur(500), 600); } }
                }
                Cut { id: briefCut }
                Connections { target: root; function onRowHit() { briefCut.cut(2); } }

                ColumnLayout {
                    id: briefCol
                    x: 20; y: 18
                    width: parent.width - 40
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            implicitWidth: codeText.implicitWidth + 16; implicitHeight: 18
                            color: Theme.accent
                            MText { id: codeText; anchors.centerIn: parent; text: brief.r ? "C" + (root.page + 1) + "-" + String(root.current + 1).padStart(2, "0") + " // " + root.groupOf(brief.r).toUpperCase() : ""; font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
                        }
                        Item { Layout.fillWidth: true }
                        MText { text: "BRIEF"; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5) }
                    }
                    ScrambleText {
                        id: briefHead
                        Layout.fillWidth: true
                        target: brief.r ? brief.r.label.toUpperCase() : ""
                        maxLength: 80
                        wrapMode: Text.Wrap
                        font.family: Theme.headline; font.weight: Font.Black
                        font.pixelSize: 40
                        font.variableAxes: ({ "wdth": 125 })
                        color: Theme.main
                        onTargetChanged: play()
                    }
                    MText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        raw: brief.h.help || ""
                        maxLength: 300
                        font.pixelSize: 16
                    }
                    Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; implicitHeight: 1; color: Qt.alpha(Theme.main, 0.4) }

                    Plate {
                        now: true
                        key: "NOW"
                        swatch: brief.chan ? Theme.channels[brief.v] : null
                        value: brief.r ? root.shown(brief.r) : ""
                        note: brief.r ? (brief.r.kind === "color" && !brief.v ? "Automatic: " + (brief.h.auto || "") + "." : brief.r.kind === "text" && !brief.v && brief.h.auto ? "Automatic: " + brief.h.auto + "." : SetJs.about(brief.r.hid, brief.v)) : ""
                    }
                    // what each key does from here
                    Plate {
                        visible: root.mode === "edit"
                        key: "ENTER"
                        value: "SAVE " + (root.buffer || "EMPTY")
                        note: brief.r && brief.r.kind === "color" ? "As #RRGGBB, for example #7FD400." : brief.r && brief.r.kind === "number" ? "Any number from " + brief.r.min + " to " + brief.r.max + "." : ""
                    }
                    Plate { visible: root.mode === "edit"; key: "ESC"; value: "KEEP " + (brief.r ? root.shown(brief.r) : "") }
                    Plate {
                        visible: root.mode === "" && brief.steps
                        key: brief.r && brief.r.kind === "bool" ? "ENTER ◄►" : brief.prevV === brief.nextV ? "ENTER ◄►" : "ENTER ►"
                        value: brief.steps ? root.shown(brief.r, brief.nextV) : ""
                        note: brief.steps ? brief.note(brief.nextV) : ""
                        swatch: brief.chan ? Theme.channels[brief.nextV] : null
                    }
                    Plate {
                        visible: root.mode === "" && brief.prevV !== undefined && brief.prevV !== brief.nextV
                        key: "◄"
                        value: brief.prevV !== undefined ? root.shown(brief.r, brief.prevV) : ""
                        note: brief.prevV !== undefined ? brief.note(brief.prevV) : ""
                        swatch: brief.chan ? Theme.channels[brief.prevV] : null
                    }
                    Plate {
                        visible: root.mode === "" && !!brief.r && !brief.steps
                        key: "ENTER"
                        value: !brief.r ? "" : brief.r.kind === "color" ? "TYPE A COLOR" : brief.r.kind === "wallpaper" ? "OPEN THE PICKER" : brief.r.kind === "widgets" ? "ARRANGE THE LIST" : "TYPE A NEW VALUE"
                        note: !brief.r ? "" : brief.r.kind === "wallpaper" ? "Shows the images in " + Config.wallpaperDir + "." : brief.r.kind === "widgets" ? "Move, remove and add widgets one by one." + (brief.r.catalog === LayoutJs.WIDGETS ? " Each one can take its own look over the bar's: ↑↓ or scroll on it." : "") : brief.r.kind === "color" ? "As #RRGGBB, for example #7FD400." : ""
                    }
                    Plate {
                        visible: root.mode === "" && root.clearable(brief.r)
                        key: "DEL"
                        value: "BACK TO AUTO"
                        note: brief.h.auto ? "Uses " + brief.h.auto + "." : ""
                    }

                    Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; implicitHeight: 1; color: Qt.alpha(Theme.main, 0.4) }
                    MText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        raw: !brief.r ? "" : brief.r.view ? "Only picks what the lines below edit. Nothing is saved."
                            : "Applies at once" + (root.rows[0] === root.monitorRow ? " to " + (root.target === "*" ? "every screen without its own settings" : "screen " + root.target) : "") + ". Saved in config.json."
                        maxLength: 200
                        font.family: Theme.micro
                        color: Qt.alpha(Theme.ink, 0.6)
                    }
                    MText {
                        visible: !!brief.r && brief.r.kind === "number"
                        Layout.fillWidth: true
                        raw: brief.r && brief.r.kind === "number" ? "RANGE // " + root.shown(brief.r, brief.r.min) + " TO " + root.shown(brief.r, brief.r.max) + " // STEP " + brief.r.step : ""
                        maxLength: 120
                        font.family: Theme.micro
                        color: Qt.alpha(Theme.ink, 0.6)
                    }
                }
            }
        }

        // widget catalog: every widget the list can take; Enter adds the picked one at the cursor
        Item {
            visible: root.mode === "catalog"
            x: Math.max(220, root.width * 0.14)
            y: root.height * 0.1
            width: Math.min(root.width - x - 60, 1100)
            Headline { id: catHead; text: "Widget catalog"; font.pixelSize: 30 }
            MText {
                anchors { top: catHead.bottom; topMargin: 4 }
                text: "ADD TO // " + (root.rows[root.current] ? root.rows[root.current].label.toUpperCase() : "") + "   ARROWS // MOVE   ENTER // ADD   ESC // BACK"
                font.family: Theme.micro
                color: Qt.alpha(Theme.ink, 0.6)
            }
            Grid {
                y: 70
                columns: 6
                spacing: 8
                Repeater {
                    model: root.catalogIds
                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool sel: index === root.catIndex
                        width: 170; height: 40
                        color: sel ? Theme.main : "transparent"
                        border.color: Qt.alpha(Theme.main, sel ? 1 : 0.4)
                        MText { anchors.centerIn: parent; text: root.wname(parent.modelData); font.family: Theme.micro; font.pixelSize: 11; color: parent.sel ? Theme.bg : Theme.ink }
                        MouseArea { anchors.fill: parent; onClicked: root.catalogAdd(parent.index) }
                    }
                }
            }
        }

        // wallpaper picker: the folder's images as a grid, the selected one stands out
        Item {
            visible: root.mode === "pick"
            x: Math.max(220, root.width * 0.14)
            y: root.height * 0.08
            width: root.width - x - 60
            height: root.height - y - 60

            Headline { id: pickHead; text: "Wallpaper archive"; font.pixelSize: 30 }
            MText {
                anchors { top: pickHead.bottom; topMargin: 4 }
                raw: wallFiles.count + " FILES // " + Config.wallpaperDir + "   ARROWS // MOVE   ENTER // USE   ESC // BACK"
                maxLength: 300
                width: parent.width
                font.family: Theme.micro
                color: Qt.alpha(Theme.ink, 0.6)
            }
            // the colors this image would give (colors from wallpaper), for the selected or hovered tile
            ColorQuantizer {
                id: previewQ
                source: root.mode === "pick" && wallFiles.count ? "file://" + String(wallFiles.get(root.pickIndex, "filePath")).split("/").map(encodeURIComponent).join("/") : ""
                depth: 4
                rescaleSize: 128
            }
            Row {
                readonly property var pal: PaletteJs.fromSwatches(previewQ.colors)
                anchors { right: parent.right; top: parent.top }
                spacing: 6
                MText { anchors.verticalCenter: parent.verticalCenter; text: Config.colorSource === "wallpaper" ? "COLORS //" : "COLORS IF FROM WALLPAPER //"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6) }
                Repeater {
                    model: ["bg", "main", "accent", "ink"]
                    Column {
                        required property string modelData
                        spacing: 2
                        Rectangle {
                            width: 46; height: 28
                            color: parent.parent.pal ? parent.parent.pal[parent.modelData] : "transparent"
                            border.color: Qt.alpha(Theme.ink, 0.4)
                        }
                        MText { text: parent.modelData.toUpperCase(); font.family: Theme.micro; font.pixelSize: 9; color: Qt.alpha(Theme.ink, 0.6) }
                    }
                }
            }
            MText {
                visible: wallFiles.count === 0
                anchors.centerIn: parent
                raw: "NO IMAGES IN " + Config.wallpaperDir + "  //  SET wallpaperDir IN config.json"
                maxLength: 300
                font.family: Theme.micro
                color: Theme.alarm
            }
            GridView {
                id: grid
                readonly property int columns: Math.max(1, Math.floor(width / cellWidth))
                anchors { fill: parent; topMargin: 64 }
                clip: true
                cellWidth: 300; cellHeight: 190
                model: wallFiles
                currentIndex: root.pickIndex
                highlightFollowsCurrentItem: false
                // keep the keyboard selection on screen
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
                delegate: Item {
                    id: tile
                    required property int index
                    required property string filePath
                    required property string fileName
                    readonly property bool sel: index === root.pickIndex
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors { fill: parent; margins: tile.sel ? 2 : 8 }
                        Behavior on anchors.margins { NumberAnimation { duration: Theme.dur(Theme.tFast) } }
                        color: Theme.bg
                        border.color: tile.sel ? Theme.accent : Qt.alpha(Theme.main, 0.35)
                        border.width: tile.sel ? 3 : 1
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
                            raw: (Config.colors.wallpaper && tile.filePath === Config.wallpaper ? "IN USE // " : "") + tile.fileName
                            maxLength: 120
                            font.family: Theme.micro; font.pixelSize: 11
                            color: tile.sel ? Theme.accent : Theme.ink
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        // hovering selects, so the color preview follows the pointer too
                        onPositionChanged: mouse => { const p = mapToItem(null, mouse.x, mouse.y); if (p.x !== root.hoverAt.x || p.y !== root.hoverAt.y) { root.hoverAt = p; root.pickIndex = tile.index; } }
                        onClicked: { if (tile.sel) root.pickWallpaper(); else root.pickIndex = tile.index; }
                    }
                }
            }
        }
    }
    Collapse { id: collapse; target: stage; onFinished: if (!root.open) { stage.progress = 0; reset(); } }
    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open) openFlash.flash(); } } }
}
