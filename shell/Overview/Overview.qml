import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Workspace overview as a rearranging board: every monitor side by side (left to right as niri
// places them), each workspace a row, each window a tile in niri's column order.
// Mouse: drag a tile onto any row (any monitor) and between other tiles to place it; click jumps.
// Keys: arrows select, Shift+arrows move the window (←→ reorders columns and crosses monitors at
// the ends, ↑↓ sends it to the workspace above/below), 1–9 send it to that workspace,
// Tab next monitor, F float, X/Del close, Enter jump, Esc close. Titles are untrusted plain text.
PanelWindow {
    id: root
    property alias shots: shots
    property bool open: false
    property real draw: 0
    property int selWin: -1                  // selected window id; -1 = none (selWs is the empty row)
    property int selWs: -1                   // selected workspace id

    // drag state
    property var dragWin: null
    property int dropWs: -1
    property int dropAt: 0                   // 1-based column slot the drop lands before

    readonly property var monitors: {
        const known = Compositor.outputs.map(o => o.name);
        const extra = [];
        Compositor.workspacesFor("").forEach(w => { if (w.output && known.indexOf(w.output) < 0 && extra.indexOf(w.output) < 0) extra.push(w.output); });
        return known.concat(extra).filter(n => Compositor.workspacesFor(n).length > 0);
    }
    readonly property int maxRows: Math.max(1, ...monitors.map(m => Compositor.workspacesFor(m).length))
    readonly property var allWs: Compositor.workspacesFor("")
    readonly property var selWsObj: allWs.find(w => w.id === selWs) || null
    readonly property var selWinObj: Compositor.allWindows.find(w => w.id === selWin) || null

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    visible: open || draw > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    function outputOf(wsId) { const w = allWs.find(x => x.id === wsId); return w ? w.output : ""; }
    function flat(wsId) { return [].concat(...Compositor.columnsFor(wsId).map(c => c.windows)); }

    // the selected window's workspace follows it around as niri moves it
    onSelWinObjChanged: if (selWinObj && selWinObj.workspaceId !== null) selWs = selWinObj.workspaceId

    function jump() {
        if (selWinObj) Compositor.focusWindow(selWin);
        else if (selWsObj) Compositor.focusWorkspace(selWsObj);
        cut.cut(2);
        open = false;
    }
    function selectWs(ws, pickIndex) {
        if (!ws) return;
        const wins = flat(ws.id);
        selWs = ws.id;
        selWin = wins.length ? wins[Math.max(0, Math.min(wins.length - 1, pickIndex))].id : -1;
    }
    function rowIndex() { return Compositor.workspacesFor(outputOf(selWs)).findIndex(w => w.id === selWs); }
    function winIndex() { return flat(selWs).findIndex(w => w.id === selWin); }

    function step(dx, dy) {
        const out = outputOf(selWs);
        const rows = Compositor.workspacesFor(out);
        const r = rowIndex(), i = Math.max(0, winIndex());
        if (dy) { selectWs(rows[Math.max(0, Math.min(rows.length - 1, r + dy))], i); return; }
        const wins = flat(selWs), j = winIndex() + dx;
        if (j >= 0 && j < wins.length) { selWin = wins[j].id; return; }
        const m = monitors.indexOf(out) + dx;
        if (m < 0 || m >= monitors.length) return;
        const other = Compositor.workspacesFor(monitors[m]);
        selectWs(other.find(w => w.isActive) || other[Math.min(r, other.length - 1)], dx > 0 ? 0 : 9999);
    }
    function nextMonitor() {
        const m = (monitors.indexOf(outputOf(selWs)) + 1) % monitors.length;
        const other = Compositor.workspacesFor(monitors[m]);
        selectWs(other.find(w => w.isActive) || other[0], 0);
    }

    // keyboard moves of the selected window
    function shove(dx, dy) {
        const w = selWinObj;
        if (!w) return;
        const out = outputOf(w.workspaceId);
        if (dy) {
            const rows = Compositor.workspacesFor(out);
            const t = rows[rowIndex() + dy];
            if (t) Compositor.moveWindowToWorkspace(w.id, t.id, 0);
            return;
        }
        const cols = Compositor.columnsFor(w.workspaceId).filter(c => !c.floating);
        const target = w.layout.col + dx;
        if (w.layout.col && target >= 1 && target <= cols.length) { Compositor.moveColumnToIndex(w.id, target); return; }
        const m = monitors.indexOf(out) + dx;
        if (m >= 0 && m < monitors.length) Compositor.moveWindowToMonitor(w.id, monitors[m]);
    }
    function sendTo(n) {
        const w = selWinObj;
        if (!w) return;
        const t = Compositor.workspacesFor(outputOf(w.workspaceId)).find(x => x.idx === n);
        if (t && t.id !== w.workspaceId) Compositor.moveWindowToWorkspace(w.id, t.id, 0);
    }
    function drop() {
        const w = dragWin;
        dragWin = null;
        if (!w || dropWs < 0) return;
        if (dropWs !== w.workspaceId) { Compositor.moveWindowToWorkspace(w.id, dropWs, dropAt); return; }
        if (!w.layout.col || !dropAt) return;
        const to = dropAt > w.layout.col ? dropAt - 1 : dropAt;     // slot before → index after removal
        if (to !== w.layout.col) Compositor.moveColumnToIndex(w.id, to);
    }

    onOpenChanged: {
        Compositor.boardOpen = open;
        if (open) {
            Compositor.refreshOutputs();
            const fw = Compositor.allWindows.find(w => w.isFocused);
            if (fw && fw.workspaceId !== null) { selWin = fw.id; selWs = fw.workspaceId; }
            else selectWs(allWs.find(w => w.isFocused) || allWs[0], 0);
            keys.forceActiveFocus();
            shots.take();                     // reveal() runs once the screens are captured
        } else { dragWin = null; anim.to = 0; anim.duration = Theme.dur(200); anim.restart(); }
    }
    function reveal() {
        if (!open || anim.to === 1) return;
        anim.to = 1; anim.duration = Theme.dur(420); anim.restart();
        title.play(); openFlash.flash();
    }
    // window previews, cut out of a capture of each screen taken just before the board shows
    Shots { id: shots; onReady: root.reveal() }
    NumberAnimation { id: anim; target: root; property: "draw"; easing.type: Easing.OutCubic }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg, 0.93 * root.draw)
        MouseArea { anchors.fill: parent; onClicked: root.open = false }
    }
    Scanlines { anchors.fill: parent; strength: 0.12; opacity: root.draw }
    MarkGrid { anchors.fill: parent; color: Theme.main; opacity: 0.14 * root.draw }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.open
        Keys.onPressed: e => {
            const shift = e.modifiers & Qt.ShiftModifier;
            const k = e.key;
            if (k === Qt.Key_Escape) root.open = false;
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) root.jump();
            else if (k === Qt.Key_Left || k === Qt.Key_H) shift ? root.shove(-1, 0) : root.step(-1, 0);
            else if (k === Qt.Key_Right || k === Qt.Key_L) shift ? root.shove(1, 0) : root.step(1, 0);
            else if (k === Qt.Key_Up || k === Qt.Key_K) shift ? root.shove(0, -1) : root.step(0, -1);
            else if (k === Qt.Key_Down || k === Qt.Key_J) shift ? root.shove(0, 1) : root.step(0, 1);
            else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) root.nextMonitor();
            else if (k === Qt.Key_F && root.selWin >= 0) Compositor.toggleFloating(root.selWin);
            else if ((k === Qt.Key_X || k === Qt.Key_Delete) && root.selWin >= 0) Compositor.closeWindow(root.selWin);
            else if (k >= Qt.Key_1 && k <= Qt.Key_9) root.sendTo(k - Qt.Key_0);
            else if (shift && k >= Qt.Key_Exclam && k <= Qt.Key_ParenLeft) {
                // Shift+digit arrives as the shifted symbol on most layouts; use the scan order
                const n = [Qt.Key_Exclam, Qt.Key_At, Qt.Key_NumberSign, Qt.Key_Dollar, Qt.Key_Percent, Qt.Key_AsciiCircum, Qt.Key_Ampersand, Qt.Key_Asterisk, Qt.Key_ParenLeft].indexOf(k);
                if (n >= 0) root.sendTo(n + 1);
            } else return;
            e.accepted = true;
        }
    }

    // huge sideways word
    Item {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: title.implicitHeight * 0.8
        clip: true
        opacity: root.draw
        ScrambleText {
            id: title
            anchors.centerIn: parent
            rotation: -90
            target: "OVERVIEW"
            font.family: Theme.headline; font.weight: Font.Black
            font.pixelSize: Math.min(200, root.height * 0.18)
            font.variableAxes: ({ "wdth": 125 })
            color: Theme.main
        }
    }

    // the board
    Row {
        id: board
        x: side.width + 24; y: 40
        width: root.width - x - 32
        height: root.height - y - 90
        spacing: 22
        opacity: Math.min(1, root.draw * 1.4)
        Repeater {
            model: root.monitors
            Column {
                id: mon
                required property string modelData
                required property int index
                readonly property var rows: Compositor.workspacesFor(modelData)
                readonly property bool here: modelData === root.outputOf(root.selWs)
                readonly property var geo: Compositor.outputs.find(o => o.name === modelData) || { width: 1920, height: 1080 }
                width: (board.width - board.spacing * (root.monitors.length - 1)) / Math.max(1, root.monitors.length)
                spacing: 8
                // monitor header: name, size, focus marker
                Item {
                    width: mon.width; height: 44
                    Rectangle { width: parent.width; height: 2; anchors.bottom: parent.bottom; color: mon.here ? Theme.palette.yellow : Qt.alpha(Theme.ink, 0.3) }
                    MText {
                        anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 6 }
                        raw: mon.modelData
                        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 26
                        font.variableAxes: ({ "wdth": 125 })
                        color: mon.here ? Theme.palette.yellow : Theme.main
                    }
                    MText {
                        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 8 }
                        raw: "M-" + String(mon.index + 1).padStart(2, "0") + " // " + mon.geo.width + "×" + mon.geo.height
                            + (mon.modelData === Compositor.focusedOutput ? " // FOCUS" : "")
                        font.family: Theme.micro; font.pixelSize: 11
                        color: Qt.alpha(Theme.ink, 0.7)
                    }
                }
                Repeater {
                    model: mon.rows
                    // one workspace: label on the left, then its columns
                    Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property var cols: Compositor.columnsFor(modelData.id)
                        readonly property int tiled: cols.filter(c => !c.floating).length
                        readonly property bool sel: modelData.id === root.selWs
                        readonly property bool target: root.dragWin !== null && root.dropWs === modelData.id
                        width: mon.width
                        height: Math.max(54, Math.min(220, (board.height - 52) / root.maxRows - 8))

                        // rows file in one after another as it opens
                        transform: Translate { id: shift; x: 0 }
                        SequentialAnimation {
                            id: rowIn
                            ScriptAction { script: { row.opacity = 0; shift.x = 40; } }
                            PauseAnimation { duration: Theme.dur(40 * row.index + 60 * mon.index) }
                            ParallelAnimation {
                                NumberAnimation { target: shift; property: "x"; to: 0; duration: Theme.dur(240); easing.type: Easing.OutCubic }
                                NumberAnimation { target: row; property: "opacity"; to: 1; duration: Theme.dur(180) }
                            }
                        }
                        Connections { target: root; function onOpenChanged() { if (root.open && Theme.motionOn) rowIn.restart(); } }

                        Rectangle {
                            anchors.fill: parent
                            color: row.target ? Qt.alpha(Theme.palette.yellow, 0.12) : (row.sel && root.selWin < 0 ? Qt.alpha(Theme.ink, 0.12) : "transparent")
                            border.color: row.target ? Theme.palette.yellow : (row.modelData.isActive ? Qt.alpha(Theme.main, 0.6) : Qt.alpha(Theme.ink, 0.18))
                            border.width: row.target ? 2 : 1
                        }
                        Rectangle { width: 4; height: parent.height; color: row.modelData.isUrgent ? Theme.alarm : (row.modelData.isActive ? Theme.main : "transparent") }
                        Column {
                            id: label
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 92
                            MText {
                                raw: String(row.modelData.idx).padStart(2, "0")
                                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 24
                                color: row.sel ? Theme.palette.yellow : Theme.ink
                            }
                            MText {
                                width: parent.width
                                raw: (row.modelData.name || row.cols.length ? Config.wsLabel(row.modelData.name, row.modelData.idx) : "EMPTY").toUpperCase()
                                maxLength: 24
                                font.family: Theme.micro; font.pixelSize: 10
                                color: Qt.alpha(Theme.ink, 0.7)
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { root.selectWs(row.modelData, 0); root.selWin = -1; root.jump(); }
                        }

                        // columns, scaled so the whole workspace fits the row
                        Item {
                            id: strip
                            x: label.x + label.width + 6; y: 6
                            width: row.width - x - 6; height: row.height - 12
                            // tiles keep their windows' shape (row height = screen height); shrink all when the row overflows
                            function share(c) { return Math.max(0.1, (c.windows[0].layout.w || mon.geo.width / 2) / mon.geo.height) * height; }
                            readonly property real natural: row.cols.reduce((a, c) => a + share(c), 0) + 6 * Math.max(0, row.cols.length - 1)
                            readonly property real scale: natural > width ? width / natural : 1
                            // slot the drop lands before, from the pointer's x
                            function slotAt(px) {
                                let n = 1;
                                for (let i = 0; i < colRep.count; i++) {
                                    const it = colRep.itemAt(i);
                                    if (it && !it.floating && px > it.x + it.width / 2) n = it.col + 1;
                                }
                                return n;
                            }
                            DropArea {
                                anchors.fill: parent
                                anchors.leftMargin: -(label.width + 18)
                                keys: ["mrthn-window"]
                                onEntered: drag => { root.dropWs = row.modelData.id; root.dropAt = strip.slotAt(drag.x - (label.width + 18)); }
                                onPositionChanged: drag => { root.dropWs = row.modelData.id; root.dropAt = strip.slotAt(drag.x - (label.width + 18)); }
                                onExited: if (root.dropWs === row.modelData.id) root.dropWs = -1
                            }
                            Row {
                                spacing: 6
                                height: parent.height
                                Repeater {
                                    id: colRep
                                    model: row.cols
                                    Item {
                                        id: colItem
                                        required property var modelData
                                        readonly property int col: modelData.col
                                        readonly property bool floating: modelData.floating
                                        width: Math.max(26, strip.share(modelData) * strip.scale)
                                        height: strip.height
                                        // insertion marker
                                        Rectangle {
                                            visible: row.target && !colItem.floating && root.dropAt === colItem.col
                                            x: -5; width: 3; height: parent.height; color: Theme.palette.yellow
                                        }
                                        Rectangle {
                                            visible: row.target && !colItem.floating && root.dropAt === colItem.col + 1 && colItem.col === row.tiled
                                            x: parent.width + 2; width: 3; height: parent.height; color: Theme.palette.yellow
                                        }
                                        Column {
                                        anchors.fill: parent
                                        spacing: 4
                                        Repeater {
                                            model: colItem.modelData.windows
                                            Rectangle {
                                                id: tile
                                                required property var modelData
                                                readonly property bool sel: modelData.id === root.selWin
                                                readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId || "")
                                                width: colItem.width
                                                height: (colItem.height - 4 * (colItem.modelData.windows.length - 1)) / colItem.modelData.windows.length
                                                opacity: root.dragWin && root.dragWin.id === modelData.id ? 0.25 : 1
                                                color: Qt.alpha(Theme.bg, 0.6)
                                                clip: true
                                                Image {
                                                    id: shot
                                                    readonly property bool hasContent: status === Image.Ready
                                                    anchors { fill: parent; margins: 1 }
                                                    source: shots.url(tile.modelData.id)
                                                    fillMode: Image.PreserveAspectCrop
                                                    verticalAlignment: Image.AlignTop
                                                }
                                                // name strip over the picture
                                                Rectangle {
                                                    visible: shot.hasContent
                                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                                    height: 18
                                                    color: tile.sel ? Theme.ink : Qt.alpha(Theme.bg, 0.8)
                                                }
                                                Rectangle {
                                                    anchors.fill: parent
                                                    color: tile.sel && !shot.hasContent ? Theme.ink : "transparent"
                                                    border.color: tile.sel ? Theme.palette.yellow : modelData.isUrgent ? Theme.alarm : (modelData.isFocused ? Theme.main : (colItem.floating ? Qt.alpha(Theme.palette.yellow, 0.6) : Qt.alpha(Theme.ink, 0.4)))
                                                    border.width: tile.sel ? 3 : modelData.isFocused ? 2 : 1
                                                }
                                                IconImage {
                                                    visible: !!tile.entry && tile.height > 30 && !shot.hasContent
                                                    x: 6; y: 6
                                                    implicitSize: Math.min(28, tile.height * 0.35)
                                                    source: tile.entry ? Quickshell.iconPath(tile.entry.icon, true) : ""
                                                }
                                                MText {
                                                    x: 6; anchors { bottom: parent.bottom; bottomMargin: 4 }
                                                    width: parent.width - 12
                                                    visible: tile.width > 50
                                                    raw: (colItem.floating ? "FLOAT // " : "") + (tile.modelData.appId || "app").toUpperCase()
                                                    maxLength: 40
                                                    font.family: Theme.micro; font.pixelSize: 10
                                                    color: tile.sel ? Theme.bg : Theme.main
                                                }
                                                MText {
                                                    x: 6; y: tile.entry && tile.height > 30 ? Math.min(28, tile.height * 0.35) + 10 : 4
                                                    width: parent.width - 12
                                                    visible: tile.width > 70 && tile.height > 44 && !shot.hasContent
                                                    raw: tile.modelData.title
                                                    maxLength: 160
                                                    font.pixelSize: 11
                                                    color: tile.sel ? Theme.bg : Theme.ink
                                                }
                                                MouseArea {
                                                    id: grab
                                                    anchors.fill: parent
                                                    cursorShape: root.dragWin ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                                    property point start
                                                    property bool dragged: false
                                                    onPressed: m => { start = Qt.point(m.x, m.y); dragged = false; root.selWin = tile.modelData.id; }
                                                    onPositionChanged: m => {
                                                        if (!root.dragWin && Math.hypot(m.x - start.x, m.y - start.y) > 8) {
                                                            root.dragWin = tile.modelData; dragged = true;
                                                            ghost.label = (tile.modelData.appId || "window").toUpperCase();
                                                        }
                                                        if (root.dragWin) {
                                                            const p = grab.mapToItem(root.contentItem, m.x, m.y);
                                                            ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2;
                                                        }
                                                    }
                                                    onReleased: { if (root.dragWin) { ghost.Drag.drop(); root.drop(); } }
                                                    onClicked: if (!dragged) root.jump()
                                                }
                                            }
                                        }
                                    }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // what is under the pointer while dragging
    Rectangle {
        id: ghost
        property string label
        visible: root.dragWin !== null
        width: ghostShot.hasContent ? 240 : 160
        height: ghostShot.hasContent ? Math.min(240, 240 * ghostShot.aspect) + 20 : 44
        color: Theme.palette.yellow
        Image {
            id: ghostShot
            readonly property bool hasContent: status === Image.Ready
            readonly property real aspect: sourceSize.width > 0 ? sourceSize.height / sourceSize.width : 0.6
            x: 2; y: 2; width: parent.width - 4; height: parent.height - 22
            source: root.dragWin ? shots.url(root.dragWin.id) : ""
            fillMode: Image.PreserveAspectFit
        }
        Drag.active: root.dragWin !== null
        Drag.keys: ["mrthn-window"]
        Drag.hotSpot.x: width / 2; Drag.hotSpot.y: height / 2
        MText {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: ghostShot.hasContent ? 3 : (parent.height - implicitHeight) / 2 }
            width: parent.width - 12
            raw: ghost.label
            maxLength: 40
            horizontalAlignment: Text.AlignHCenter
            font.family: Theme.micro
            color: Theme.bg
        }
    }

    MText {
        anchors { bottom: parent.bottom; bottomMargin: 18; left: board.left }
        opacity: root.draw
        text: root.selWin >= 0
            ? "DRAG // MOVE   SHIFT+←→ // REORDER, CROSS MONITORS   SHIFT+↑↓ // WORKSPACE UP/DOWN   1–9 // SEND   F // FLOAT   X // CLOSE   ENTER // JUMP"
            : "ARROWS // SELECT   TAB // NEXT MONITOR   ENTER // JUMP TO WORKSPACE   ESC // CLOSE"
        font.family: Theme.micro; font.pixelSize: 12
        color: Qt.alpha(Theme.ink, 0.75)
    }
    MText {
        anchors { bottom: parent.bottom; bottomMargin: 18; right: parent.right; rightMargin: 32 }
        opacity: root.draw
        raw: root.selWinObj ? "W-" + root.selWin + " // " + root.selWinObj.title : (root.selWsObj ? "SECTOR " + root.selWsObj.idx + " // " + root.selWsObj.output : "")
        maxLength: 80
        width: Math.min(implicitWidth, root.width * 0.3)
        font.family: Theme.micro; font.pixelSize: 12
        color: Theme.palette.yellow
    }

    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash }
}
