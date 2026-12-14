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

// Settings screen. Tab / Shift+Tab (or click) switch pages: look, layout, sidebar & dock, desktop,
// timings, screens. ↑↓ pick a line, ←→ or Enter change it, Del puts a value back to automatic,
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
    property int page: 0
    property string target: "*"             // which monitor the layout pages edit ("*" = all)
    property int listIndex: 0               // mode "list": cursor in a widget list; == length means "+"
    property int catIndex: 0                // mode "catalog"
    property var panels                     // shell.qml's panels (desktop edit mode)
    signal rowHit()

    readonly property var pages: ["LOOK", "LAYOUT", "SIDEBAR + DOCK", "DESKTOP", "TIMINGS", "SCREENS", "SYSTEM", "SERVICES", "CAPTURE", "ONI"]
    readonly property var rows: [lookRows, layoutRows, sideRows, deskRows, timingRows, screenRows, systemRows, serviceRows, captureRows, oniRows][page]
    // feature pages come straight from features.js's schema: one row per setting
    function fRow(sec, key, show) {
        const f = FeaturesJs.SCHEMA[sec][key];
        const r = { label: f.label, kind: f.kind === "int" ? "number" : f.kind === "time" ? "text" : f.kind, choices: f.choices, min: f.min, max: f.max, step: f.step,
                    get: () => Config.fileConfig[sec][key],
                    set: v => { const o = {}; o[sec] = {}; o[sec][key] = f.kind === "time" ? String(v) : v; return Config.save(o); } };
        if (show) r.show = show;
        else if (f.kind === "text") r.show = v => v || "—";
        return r;
    }
    function fRows(sec, keys) { return (keys || Object.keys(FeaturesJs.SCHEMA[sec])).map(k => fRow(sec, k)); }
    readonly property var systemRows: fRows("idle").concat(fRows("nightLight"), fRows("brightness"), fRows("gameMode"))
    readonly property var serviceRows: fRows("audio").concat(fRows("bluetooth"), fRows("launcher"), fRows("notifs"), fRows("weather"))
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
    readonly property var monitorRow: ({ key: "monitor", label: "Monitor", kind: "choice", choices: monitors, get: () => target, set: v => { target = v; return []; }, show: v => v === "*" ? "ALL" : v })
    readonly property var layoutRows: [
        monitorRow,
        { label: "Preset", kind: "choice", choices: Config.presets,
          get: () => (Config.fileConfig.layout.monitors[target] || {}).preset || (target === "*" ? Config.fileConfig.layout.preset : (Config.fileConfig.layout.monitors["*"] || {}).preset || Config.fileConfig.layout.preset),
          // a preset starts this target over (its desktop widgets stay)
          set: v => patchLayout((l, o) => { const d = o.desktop; Object.keys(o).forEach(k => delete o[k]); if (d) o.desktop = d; if (target === "*") l.preset = v; else o.preset = v; }) },
        { label: "Bottom line", kind: "choice", choices: LayoutJs.BOTTOM_MODES, get: () => LayoutJs.bottomMode(prof.edges.bottom),
          set: v => patchLayout((l, o) => { o.edges = o.edges || {}; o.edges.bottom = Object.assign(o.edges.bottom || {}, LayoutJs.bottomPatch(v)); }) },
        { label: "Corner squares", kind: "bool", get: () => prof.corners, set: v => patchLayout((l, o) => o.corners = v) },
        { label: "Edge", kind: "choice", choices: LayoutJs.EDGES, get: () => edgeSel, set: v => { edgeSel = v; return []; } },
        { label: "Style", kind: "choice", choices: LayoutJs.STYLES, get: () => prof.edges[edgeSel].style, set: v => edgeSet("style", v) },
        { label: "Thickness", kind: "number", min: 8, max: 160, step: 2, get: () => prof.edges[edgeSel].size || LayoutJs.PRESETS.bar.edges.top.size, set: v => edgeSet("size", v) },
        { label: "Margin", kind: "number", min: 0, max: 200, step: 2, get: () => prof.edges[edgeSel].margin, set: v => edgeSet("margin", v) },
        { label: "Opacity", kind: "number", min: 0, max: 1, step: 0.05, get: () => prof.edges[edgeSel].opacity, set: v => edgeSet("opacity", v) },
        { label: "Autohide", kind: "choice", choices: LayoutJs.AUTOHIDE, get: () => prof.edges[edgeSel].autohide, set: v => edgeSet("autohide", v) },
        { label: "Start", kind: "widgets", catalog: LayoutJs.WIDGETS, get: () => prof.edges[edgeSel].start, set: v => edgeSet("start", v) },
        { label: "Center", kind: "widgets", catalog: LayoutJs.WIDGETS, get: () => prof.edges[edgeSel].center, set: v => edgeSet("center", v) },
        { label: "End", kind: "widgets", catalog: LayoutJs.WIDGETS, get: () => prof.edges[edgeSel].end, set: v => edgeSet("end", v) }
    ]
    readonly property var sideRows: [
        monitorRow,
        { label: "Sidebar", kind: "choice", choices: LayoutJs.SIDEBAR_MODES, get: () => prof.sidebar.mode, set: v => secSet("sidebar", "mode", v) },
        { label: "Sidebar side", kind: "choice", choices: ["left", "right"], get: () => prof.sidebar.side, set: v => secSet("sidebar", "side", v) },
        { label: "Sidebar width", kind: "number", min: 200, max: 900, step: 10, get: () => prof.sidebar.width, set: v => secSet("sidebar", "width", v) },
        { label: "Sidebar widgets", kind: "widgets", catalog: LayoutJs.KIT, get: () => prof.sidebar.widgets, set: v => secSet("sidebar", "widgets", v) },
        { label: "Dock", kind: "choice", choices: LayoutJs.DOCK_MODES, get: () => prof.dock.mode, set: v => secSet("dock", "mode", v) },
        { label: "Dock edge", kind: "choice", choices: LayoutJs.EDGES, get: () => prof.dock.edge, set: v => secSet("dock", "edge", v) },
        { label: "Icon size", kind: "number", min: 16, max: 128, step: 2, get: () => prof.dock.iconSize, set: v => secSet("dock", "iconSize", v) },
        { label: "Running apps", kind: "bool", get: () => prof.dock.running, set: v => secSet("dock", "running", v) },
        { label: "Launcher button", kind: "bool", get: () => prof.dock.launcher, set: v => secSet("dock", "launcher", v) },
        { label: "Pinned apps", kind: "text", get: () => prof.dock.pinned.join(", "), set: v => secSet("dock", "pinned", v.split(",").map(x => x.trim()).filter(x => x)) }
    ]
    readonly property var deskRows: [
        monitorRow,
        { label: "Desktop widgets", kind: "widgets", catalog: LayoutJs.KIT, get: () => prof.desktop, set: v => patchLayout((l, o) => o.desktop = v) },
        { label: "Move widgets", kind: "bool", get: () => !!panels && panels.desktopEdit, set: v => { if (panels) panels.desktopEdit = v; if (v) open = false; return []; } }
    ]
    function tRow(label, key, min, max, step) { return { label: label, kind: "number", min: min, max: max, step: step, get: () => Config.timings[key], set: v => timingSet(key, v) }; }
    readonly property var timingRows: [
        { label: "Motion", kind: "choice", choices: Config.intensities, get: () => Config.fileConfig.intensity, set: v => Config.save({ intensity: v }) },
        tRow("Speed", "speed", 0.25, 4, 0.05),
        tRow("Fast // cuts (ms)", "fast", 0, 3000, 10), tRow("Base // blocks (ms)", "base", 0, 3000, 10),
        tRow("Slow // panels (ms)", "slow", 0, 3000, 10), tRow("Stagger (ms)", "stagger", 0, 1000, 5),
        { label: "Glitch + flash", kind: "bool", get: () => Config.timings.glitch, set: v => timingSet("glitch", v) },
        { label: "Boot sequence", kind: "choice", choices: ["always", "once", "never"], get: () => Config.timings.boot, set: v => timingSet("boot", v) },
        tRow("Notification (ms)", "notification", 1000, 120000, 500), tRow("Volume OSD (ms)", "osd", 300, 20000, 100),
        tRow("Workspace HUD (ms)", "hud", 100, 20000, 100), tRow("Breaking band (ms)", "breaking", 500, 20000, 100),
        tRow("Autohide delay (ms)", "autohide", 0, 10000, 50)
    ]
    readonly property var screenRows: [
        { label: "Notification corner", kind: "choice", choices: ["topLeft", "topRight", "bottomLeft", "bottomRight"], get: () => Config.screens.notifications.corner, set: v => screenSet(["notifications", "corner"], v) },
        { label: "Max popups", kind: "number", min: 1, max: 10, step: 1, get: () => Config.screens.notifications.max, set: v => screenSet(["notifications", "max"], v) },
        { label: "Volume OSD", kind: "choice", choices: ["top", "bottom", "off"], get: () => Config.screens.osd.position, set: v => screenSet(["osd", "position"], v) },
        { label: "Workspace HUD", kind: "bool", get: () => Config.screens.hud, set: v => screenSet(["hud"], v) },
        { label: "Breaking band", kind: "bool", get: () => Config.screens.breaking, set: v => screenSet(["breaking"], v) },
        { label: "Focus brackets", kind: "bool", get: () => Config.screens.targets, set: v => screenSet(["targets"], v) },
        { label: "Halftone on others", kind: "bool", get: () => Config.screens.veil, set: v => screenSet(["veil"], v) },
        { label: "Rail in overview", kind: "bool", get: () => Config.screens.rail, set: v => screenSet(["rail"], v) },
        { label: "Workspace labels", kind: "choice", choices: Config.screenChoices.wsLabels, get: () => Config.screens.wsLabels, set: v => screenSet(["wsLabels"], v) },
        { label: "Screen frame", kind: "choice", choices: Config.screenChoices.frame, get: () => Config.screens.frame, set: v => screenSet(["frame"], v) }
    ]

    readonly property var lookRows: [
        { key: "channel",    label: "Channel",          kind: "choice", choices: Config.channels },
        { key: "intensity",  label: "Motion",           kind: "choice", choices: Config.intensities },
        { key: "source",     label: "Colors from",      kind: "choice", choices: ["channel", "wallpaper"] },
        { key: "main",       label: "Main color",       kind: "color" },
        { key: "accent",     label: "Accent color",     kind: "color" },
        { key: "bg",         label: "Background color", kind: "color" },
        { key: "ink",        label: "Text color",       kind: "color" },
        { key: "alarm",      label: "Alarm color",      kind: "color" },
        { key: "wallpaperDir", label: "Wallpaper folder", kind: "text" },
        { key: "wallpaper",  label: "Wallpaper",        kind: "wallpaper" },
        { key: "background", label: "Draw wallpaper",   kind: "bool" },
        { key: "clipboard",  label: "Clipboard history", kind: "bool" },
        { key: "appTheme",   label: "Theme other apps", kind: "bool" },
        { key: "calendar",   label: "Calendar events",  kind: "bool" },
        { key: "terminal",   label: "Terminal",         kind: "text" }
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
    function shown(r) {
        const v = value(r);
        if (r.show) return r.show(v);
        if (r.kind === "widgets") return v.length ? v.map(wname).join(" · ") : "EMPTY";
        if (r.kind === "number") return String(Math.round(v * 100) / 100);
        if (r.key === "appTheme") return v ? "ON · " + AppTheme.summary : "OFF";
        if (r.kind === "bool") return v ? "ON" : "OFF";
        if (r.kind === "color") return v ? v.toUpperCase() : "AUTO";
        if (r.kind === "text") return v || "AUTO";
        if (r.kind === "wallpaper") return v ? v.split("/").pop() : "NONE";
        return String(v).toUpperCase();
    }
    function changes(r, v) {
        if (r.kind === "color" || r.key === "source" || r.key === "wallpaper") {
            const o = {}; o[r.key === "source" ? "source" : r.key] = v; return { colors: o };
        }
        const o = {}; o[r.key] = v; return o;
    }
    function write(r, v) {
        const w = r.set ? r.set(v) : Config.save(changes(r, v));
        flash = w.length ? "REFUSED // " + w[0].toUpperCase() : "SAVED // " + r.label.toUpperCase() + " → " + (v === "" ? "AUTO" : Array.isArray(v) ? (v.map(wname).join(" · ") || "EMPTY") : String(v).toUpperCase());
        cut.cut(2);
        rowHit();
    }
    function step(dir) {
        const r = rows[current];
        if (r.kind === "choice") {
            const i = r.choices.indexOf(value(r));
            write(r, r.choices[(i + dir + r.choices.length) % r.choices.length]);
        } else if (r.kind === "bool") write(r, !value(r));
        else if (r.kind === "number") write(r, Math.round(Math.max(r.min, Math.min(r.max, value(r) + dir * r.step)) * 1000) / 1000);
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
        const w = Config.save({ colors: { wallpaper: p }, background: true });
        flash = w.length ? "REFUSED // " + w[0].toUpperCase() : "SAVED // WALLPAPER → " + p.split("/").pop().toUpperCase();
        cut.cut(2);
        rowHit();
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
                    if ((r.kind === "color" || r.kind === "text" || r.kind === "wallpaper") && !r.set) root.write(r, "");
                }
            }
        }

        ColumnLayout {
            visible: root.mode !== "pick" && root.mode !== "catalog"
            x: Math.max(220, root.width * 0.14)
            y: root.height * 0.1
            width: Math.min(root.width - x - 60, 980)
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
                text: root.mode === "list" ? "←→ // PICK   SHIFT+←→ // MOVE   DEL // REMOVE   ENTER ON + // ADD   ESC // DONE"
                    : "TAB // PAGE   ←→ // CHANGE   ENTER // EDIT   DEL // AUTO   ESC // CLOSE"
                font.family: Theme.micro
                color: Qt.alpha(Theme.ink, 0.6)
            }
            // page tabs
            Row {
                spacing: 6
                Repeater {
                    model: root.pages
                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool on: index === root.page
                        width: tabText.implicitWidth + 18; height: 24
                        color: on ? Theme.main : "transparent"
                        border.color: Qt.alpha(Theme.main, on ? 1 : 0.5)
                        MText { id: tabText; anchors.centerIn: parent; text: "P-" + (parent.index + 1) + " " + parent.modelData; font.family: Theme.micro; font.pixelSize: 11; color: parent.on ? Theme.bg : Theme.main }
                        MouseArea { anchors.fill: parent; onClicked: if (root.mode === "") root.page = parent.index }
                    }
                }
            }
            Item { Layout.preferredHeight: 8 }

            Repeater {
                model: root.rows
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sel: index === root.current
                    readonly property bool editing: sel && root.mode === "edit"
                    readonly property var val: { Config.fileConfig; return root.value(modelData); }
                    Layout.fillWidth: true
                    implicitHeight: sel ? 46 : 32
                    Behavior on implicitHeight { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
                    color: sel ? (editing ? Theme.accent : Theme.ink) : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.dur(Theme.tFast) } }
                    opacity: 0
                    transform: Translate { id: shift; x: 60 }
                    Connections { target: root; function onOpenChanged() { if (root.open) rowIn.restart(); } }
                    Component.onCompleted: if (root.open) rowIn.restart()      // a page switch builds new rows
                    SequentialAnimation {
                        id: rowIn
                        ScriptAction { script: { row.opacity = 0; shift.x = 60; } }
                        PauseAnimation { duration: Theme.dur(260 + row.index * 28) }
                        ParallelAnimation {
                            NumberAnimation { target: shift; property: "x"; to: 0; duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic }
                            NumberAnimation { target: row; property: "opacity"; to: 1; duration: Theme.dur(180) }
                        }
                    }

                    Rectangle { visible: !row.sel; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.alpha(Theme.main, 0.2) }
                    MText {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        text: "C" + (root.page + 1) + "-" + String(row.index + 1).padStart(2, "0")
                        font.family: Theme.micro
                        color: row.sel ? Theme.bg : Theme.main
                    }
                    MText {
                        x: 70; anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.label.toUpperCase()
                        font.family: row.sel ? Theme.headline : Theme.mono
                        font.weight: row.sel ? Font.Black : Font.Normal
                        font.pixelSize: row.sel ? 20 : 13
                        color: row.sel ? Theme.bg : Theme.ink
                    }
                    // value: chips for choices, swatch + hex for colors, plain text otherwise
                    Row {
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 5
                        Repeater {
                            model: row.modelData.kind === "choice" ? row.modelData.choices : []
                            Rectangle {
                                required property string modelData
                                readonly property bool on: row.val === modelData
                                width: chipText.implicitWidth + 14; height: 22
                                color: on ? (row.sel ? Theme.bg : Theme.main) : "transparent"
                                border.color: row.sel ? Theme.bg : Qt.alpha(Theme.main, 0.5)
                                MText {
                                    id: chipText
                                    anchors.centerIn: parent
                                    text: row.modelData.show ? row.modelData.show(modelData) : modelData.toUpperCase()
                                    font.family: Theme.micro; font.pixelSize: 11
                                    color: parent.on ? (row.sel ? Theme.ink : Theme.bg) : (row.sel ? Theme.bg : Theme.main)
                                }
                            }
                        }
                        Rectangle {
                            visible: row.modelData.kind === "color"
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22; height: 22
                            border.color: row.sel ? Theme.bg : Theme.ink
                            // the color in use right now, pinned or automatic
                            color: row.editing && PaletteJs.isColor(root.buffer) ? root.buffer : (Theme[row.modelData.key] || "transparent")
                        }
                        Repeater {
                            model: row.modelData.kind === "widgets" ? row.val.length + (row.sel && root.mode === "list" ? 1 : 0) : 0
                            Rectangle {
                                required property int index
                                readonly property bool plus: index >= row.val.length
                                readonly property bool cur: row.sel && root.mode === "list" && index === root.listIndex
                                width: wText.implicitWidth + 12; height: 22
                                color: cur ? Theme.accent : "transparent"
                                border.color: row.sel ? Theme.bg : Qt.alpha(Theme.main, 0.5)
                                MText { id: wText; anchors.centerIn: parent; text: parent.plus ? "+" : root.wname(row.val[parent.index]); font.family: Theme.micro; font.pixelSize: 10; color: parent.cur ? Theme.bg : (row.sel ? Theme.bg : Theme.main) }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.mode === "list" && row.sel
                                    onClicked: { root.listIndex = parent.index; if (parent.plus) { root.mode = "catalog"; root.catIndex = 0; } }
                                }
                            }
                        }
                        MText {
                            visible: row.modelData.kind !== "choice" && (row.modelData.kind !== "widgets" || row.val.length === 0)
                            anchors.verticalCenter: parent.verticalCenter
                            raw: row.editing ? (root.fresh ? "[" + root.buffer + "]" : root.buffer + "▌") : root.shown(row.modelData)
                            maxLength: 120
                            width: Math.min(implicitWidth, 420)
                            elide: Text.ElideLeft
                            font.family: Theme.micro
                            color: row.sel ? Theme.bg : (row.val ? Theme.ink : Qt.alpha(Theme.ink, 0.45))
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { if (root.mode !== "") return; if (row.sel) root.activate(); else root.current = row.index; }
                    }
                    Cut { id: rowCut }
                    Connections { target: root; function onRowHit() { if (row.sel) rowCut.cut(3); } }
                }
            }

            Item { Layout.preferredHeight: 10 }
            ScrambleText {
                target: root.flash
                maxLength: 90
                font.family: Theme.micro
                color: root.flash.indexOf("REFUSED") === 0 ? Theme.alarm : Theme.accent
                onTargetChanged: if (target) play()
            }
            MText {
                visible: Config.warnings.length > 0
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                raw: "FILE WARNINGS // " + Config.warnings.join(" / ")
                maxLength: 400
                font.family: Theme.micro
                color: Theme.alarm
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
                        onPositionChanged: root.pickIndex = tile.index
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
