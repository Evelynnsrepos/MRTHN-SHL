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

// Settings screen. ↑↓ pick a line, ←→ or Enter change it, Del puts a color/text back to automatic,
// Esc steps back / closes. Every change is written to config.json at once (the same file you can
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
    signal rowHit()

    readonly property var rows: [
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
        const c = Config.fileConfig;
        if (r.kind === "color") return c.colors[r.key] || "";
        if (r.key === "source") return c.colors.source;
        if (r.key === "wallpaper") return c.colors.wallpaper || "";
        return c[r.key];
    }
    function shown(r) {
        const v = value(r);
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
        const w = Config.save(changes(r, v));
        flash = w.length ? "REFUSED // " + w[0].toUpperCase() : "SAVED // " + r.label.toUpperCase() + " → " + (v === "" ? "AUTO" : String(v).toUpperCase());
        cut.cut(2);
        rowHit();
    }
    function step(dir) {
        const r = rows[current];
        if (r.kind === "choice") {
            const i = r.choices.indexOf(value(r));
            write(r, r.choices[(i + dir + r.choices.length) % r.choices.length]);
        } else if (r.kind === "bool") write(r, !value(r));
    }
    function activate() {
        const r = rows[current];
        if (r.kind === "choice") step(1);
        else if (r.kind === "bool") write(r, !value(r));
        else if (r.kind === "wallpaper") { mode = "pick"; pickIndex = 0; title.play(); }
        else { mode = "edit"; buffer = value(r) || (r.kind === "color" ? "#" : ""); fresh = !!value(r); title.play(); }
    }
    function commitEdit() {
        const r = rows[current];
        if (r.kind === "color" && !PaletteJs.isColor(buffer)) { flash = "REFUSED // USE #RRGGBB OR #AARRGGBB"; cut.cut(2); return; }
        mode = ""; write(r, buffer.trim()); buffer = "";
    }
    function pickWallpaper() {
        if (wallFiles.count === 0) return;
        const p = wallFiles.get(pickIndex, "filePath");
        mode = "";
        write(rows[current], p);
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
                target: root.mode === "pick" ? "ARCHIVE" : root.mode === "edit" ? "INPUT" : "CONFIG"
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
                else if (k === Qt.Key_Down || k === Qt.Key_J) root.current = Math.min(root.rows.length - 1, root.current + 1);
                else if (k === Qt.Key_Up || k === Qt.Key_K) root.current = Math.max(0, root.current - 1);
                else if (k === Qt.Key_Right || k === Qt.Key_L) root.step(1);
                else if (k === Qt.Key_Left || k === Qt.Key_H) root.step(-1);
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.activate();
                else if (k === Qt.Key_Delete || k === Qt.Key_Backspace) {
                    const r = root.rows[root.current];
                    if (r.kind === "color" || r.kind === "text" || r.kind === "wallpaper") root.write(r, "");
                }
            }
        }

        ColumnLayout {
            visible: root.mode !== "pick"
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
                text: "←→ // CHANGE   ENTER // EDIT   DEL // AUTO   ESC // CLOSE"
                font.family: Theme.micro
                color: Qt.alpha(Theme.ink, 0.6)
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
                        text: "C-" + String(row.index + 1).padStart(2, "0")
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
                                    text: modelData.toUpperCase()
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
                        MText {
                            visible: row.modelData.kind !== "choice"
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
