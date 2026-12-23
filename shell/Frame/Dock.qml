import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/palette.js" as PaletteJs

// The dock: pinned apps (desktop-file ids from the config), then running apps that aren't pinned, then
// the launcher button. A bar under an icon = it has windows. Click: focus its window (again: the next
// one), or start it. mode "always" reserves space; "autohide" opens when the pointer touches the edge.
Scope {
    id: root
    required property var frame
    readonly property var spec: frame.profile.dock
    readonly property bool vertical: spec.edge === "left" || spec.edge === "right"
    readonly property int icon: spec.iconSize
    readonly property int pad: 10
    readonly property string edge: spec.edge
    readonly property string look: spec.look || "plain"
    readonly property string cellLook: spec.cell || "box"
    readonly property string marker: spec.marker || "bar"
    readonly property string hover: spec.hover || "none"
    readonly property int cellThick: icon + 4 + pad * 2
    readonly property int tierH: look === "console" ? 16 : 0
    readonly property int body: cellThick + tierH            // the drawn dock, also the space it reserves
    readonly property int room: hover === "none" ? 0 : Math.round(icon * 0.35)   // grown/lifted icons reach in here
    // the other shapes (DockShape.qml) are for the top and bottom edges; a side dock is always a row
    readonly property string shape: vertical ? "row" : spec.shape || "row"
    readonly property bool shaped: shape !== "row"
    readonly property int thick: shaped ? Math.ceil(Math.max(win.shapeH, sideThick)) + room : body + room
    readonly property int sideThick: (spec.start || []).length + (spec.end || []).length ? cellThick : 0
    property bool revealed: false
    readonly property bool shown: spec.mode === "always" || revealed

    // all windows on this monitor's workspaces
    readonly property var wins: {
        let out = [];
        frame.workspaces.forEach(w => out = out.concat(Compositor.windowsFor(w.id)));
        return out;
    }
    function entryFor(appId) { return appId ? DesktopEntries.heuristicLookup(appId) : null; }
    readonly property var items: {
        const seen = {}, out = [];
        spec.pinned.forEach(id => {
            const e = DesktopEntries.byId(id) || entryFor(id);
            if (e && !seen[e.id]) { seen[e.id] = true; out.push({ entry: e, wins: [] }); }
        });
        if (spec.running) wins.forEach(w => {
            const e = entryFor(w.appId);
            if (e && !seen[e.id]) { seen[e.id] = true; out.push({ entry: e, wins: [] }); }
        });
        wins.forEach(w => { const e = entryFor(w.appId); const it = e ? out.find(i => i.entry.id === e.id) : null; if (it) it.wins.push(w); });
        return out;
    }
    property var cycle: ({})            // entry id -> index of the window focused last

    function activate(it) {
        if (!it.wins.length) { Session.launch(it.entry.command, it.entry.workingDirectory); return; }
        const i = ((cycle[it.entry.id] ?? -1) + 1) % it.wins.length;
        cycle[it.entry.id] = i;
        Compositor.focusWindow(it.wins[i].id);
    }

    // skew for the slant look: along the dock's length
    function skew(w, h) {
        if (look !== "slant") return Qt.matrix4x4();
        return vertical ? Qt.matrix4x4(1, 0, 0, 0, -0.25, 1, 0, w * 0.125, 0, 0, 1, 0, 0, 0, 0, 1)
                        : Qt.matrix4x4(1, -0.25, 0, h * 0.125, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1);
    }

    PanelWindow {
        id: win
        // what bar widgets read from their edge (Widgets/WidgetBase.qml)
        readonly property bool vertical: root.vertical
        readonly property int size: root.cellThick
        readonly property string look: root.look === "slant" ? "plain" : root.look
        readonly property var frame: root.frame
        readonly property string which: root.edge
        readonly property bool band: false
        readonly property var spec: root.spec
        property int holds: 0               // open media cards: don't hide away under them

        screen: root.frame.screen
        visible: root.spec.mode !== "off"
        anchors {
            top: root.edge === "top" || (root.vertical && root.spec.align === "start")
            bottom: root.edge === "bottom" || (root.vertical && root.spec.align === "end")
            left: root.edge === "left" || (!root.vertical && root.spec.align === "start")
            right: root.edge === "right" || (!root.vertical && root.spec.align === "end")
        }
        margins { top: root.shape === "orbit" && root.edge === "top" ? 0 : 10; bottom: root.shape === "orbit" && root.edge === "bottom" ? 0 : 10; left: 10; right: 10 }
        implicitWidth: root.shaped ? shapeRow.implicitWidth + 24 : root.vertical ? (root.shown ? root.thick : 2) : list.implicitWidth + root.pad * 2 + 8
        implicitHeight: root.vertical ? list.implicitHeight + root.pad * 2 + 8 : (root.shown ? root.thick : 2)
        exclusionMode: root.spec.mode === "always" && !root.shaped ? ExclusionMode.Auto : ExclusionMode.Normal
        exclusiveZone: root.spec.mode !== "always" ? 0 : root.shaped ? Math.round(Math.max(win.shapeBase, root.sideThick)) : root.body
        readonly property real shapeH: shapeL.item ? shapeL.item.implicitHeight : 0
        readonly property real shapeBase: shapeL.item ? shapeL.item.base : 0
        color: "transparent"
        WlrLayershell.namespace: "mrthn-dock"
        WlrLayershell.layer: root.spec.mode === "always" ? WlrLayer.Top : WlrLayer.Overlay
        // the hover room stays click-through; only the drawn dock takes the pointer
        mask: !root.shown ? null : root.shaped ? shapeRegion : root.room > 0 ? bodyRegion : null
        Region { id: bodyRegion; item: bodyBox }
        Region { id: startHit; item: startBox }
        Region { id: endHit; item: endBox }
        // one list: child regions next to a `regions:` binding replace it, and then no icon takes the pointer
        Region { id: shapeRegion; regions: [startHit, endHit].concat(shapeL.item ? Array.from(shapeL.item.hits) : []) }

        HoverHandler {
            enabled: root.spec.mode === "autohide"
            onHoveredChanged: if (hovered) { hide.stop(); root.revealed = true; } else hide.restart()
        }
        Timer { id: hide; interval: Config.timings.autohide; onTriggered: if (win.holds) restart(); else root.revealed = false }

        // the drawn dock: flush with the screen edge, the hover room on the side facing the screen
        // the shapes: the bar's look behind them (plain = nothing), bar widgets on both sides
        Row {
            id: shapeRow
            z: 1
            visible: root.shown && root.shaped
            x: 12; spacing: 16
            y: root.edge === "top" ? 0 : parent.height - height
            Row {
                id: startBox
                spacing: 12
                anchors.bottom: root.edge === "top" ? undefined : parent.bottom
                Repeater { model: root.shaped ? root.spec.start || [] : []; Item { required property var modelData; width: sw.width; height: root.cellThick; WidgetHost { id: sw; spec: modelData; edge: win; anchors.verticalCenter: parent.verticalCenter } } }
            }
            Loader { id: shapeL; active: root.shaped; anchors.bottom: root.edge === "top" ? undefined : parent.bottom; sourceComponent: DockShape { dock: root } }
            Row {
                id: endBox
                spacing: 12
                anchors.bottom: root.edge === "top" ? undefined : parent.bottom
                Repeater { model: root.shaped ? root.spec.end || [] : []; Item { required property var modelData; width: ew.width; height: root.cellThick; WidgetHost { id: ew; spec: modelData; edge: win; anchors.verticalCenter: parent.verticalCenter } } }
            }
        }
        Item {
            id: bodyBox
            // a shape stands free unless the dock was given a look
            visible: root.shown && !(root.shaped && root.look === "plain")
            x: root.edge === "left" || !root.vertical ? 0 : root.room
            y: root.edge === "top" || root.vertical ? 0 : parent.height - height
            width: root.vertical ? root.body : parent.width
            height: root.vertical ? parent.height : root.shaped ? Math.max(win.shapeBase, root.cellThick) + root.tierH : root.body

            // inner side: the one facing the screen; rule(t) is a strip t thick along it
            function rule(t) {
                return root.edge === "bottom" ? Qt.rect(0, 0, width, t) : root.edge === "top" ? Qt.rect(0, height - t, width, t)
                     : root.edge === "left" ? Qt.rect(width - t, 0, t, height) : Qt.rect(0, 0, t, height);
            }
            Rectangle {
                anchors.fill: parent
                visible: root.look !== "wire"
                color: Qt.alpha(Theme.bg, root.look === "plate" || root.look === "console" ? 1 : root.look === "ruler" ? 0.8 : 0.93)
                border.color: root.look === "plain" || root.look === "slant" ? Qt.alpha(Theme.main, 0.5) : "transparent"
                transform: Matrix4x4 { matrix: root.skew(bodyBox.width, bodyBox.height) }
            }
            // plate: heavy rule; wire: a hairline with a square at each end
            Rectangle {
                visible: root.look === "plate" || root.look === "wire"
                readonly property rect r: bodyBox.rule(root.look === "plate" ? 3 : 1)
                x: r.x; y: r.y; width: r.width; height: r.height
                color: Theme.main
            }
            Repeater {
                model: root.look === "wire" ? 2 : 0
                Rectangle {
                    required property int index
                    width: 10; height: 10; color: "transparent"; border.color: Theme.main; border.width: 2
                    x: root.vertical ? (bodyBox.width - 10) / 2 : (index === 0 ? 0 : bodyBox.width - 10)
                    y: root.vertical ? (index === 0 ? 0 : bodyBox.height - 10) : (bodyBox.height - 10) / 2
                }
            }
            // ruler: ticks every 12 px along the inner side, longer every 120
            Canvas {
                visible: root.look === "ruler"
                anchors.fill: parent
                property color c: Theme.main
                onCChanged: requestPaint(); onWidthChanged: requestPaint(); onHeightChanged: requestPaint(); onVisibleChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"); g.reset();
                    if (!visible) return;
                    const e = root.edge, len = root.vertical ? height : width;
                    const at = e === "bottom" ? 0.5 : e === "top" ? height - 0.5 : e === "left" ? width - 0.5 : 0.5;
                    const dir = e === "bottom" || e === "right" ? 1 : -1;
                    const pt = (s, d) => root.vertical ? [at + dir * d, s] : [s, at + dir * d];
                    g.strokeStyle = c; g.lineWidth = 1; g.beginPath();
                    g.moveTo(...pt(0, 0)); g.lineTo(...pt(len, 0));
                    for (let s = 0; s < len; s += 12) { g.moveTo(...pt(s + 0.5, 0)); g.lineTo(...pt(s + 0.5, s % 120 === 0 ? 10 : 4)); }
                    g.stroke();
                }
            }
            // console: a micro line on the outer side
            Rectangle {
                visible: root.look === "console"
                x: root.edge === "right" ? parent.width - root.tierH : 0
                y: root.edge === "bottom" ? parent.height - root.tierH : 0
                width: root.vertical ? root.tierH : parent.width
                height: root.vertical ? parent.height : root.tierH
                color: Qt.alpha(Theme.main, 0.12)
                // shortcut: vertical docks get the strip without text; rotate the line if someone wants it
                MText {
                    visible: !root.vertical
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    text: "DOCK // " + String(root.items.length).padStart(2, "0") + " APPS // " + String(root.items.filter(i => i.wins.length).length).padStart(2, "0") + " OPEN // " + root.frame.output
                    font.family: Theme.micro; font.pixelSize: 10; color: Theme.main
                }
            }
        }

        Grid {
            id: list
            visible: root.shown && !root.shaped
            // centred in the drawn dock, clear of the console strip
            x: root.vertical ? bodyBox.x + (root.edge === "left" ? root.tierH : 0) + (root.cellThick - width) / 2 : (parent.width - width) / 2
            y: root.vertical ? (parent.height - height) / 2 : bodyBox.y + (root.edge === "top" ? root.tierH : 0) + (root.cellThick - height) / 2
            rows: root.vertical ? 0 : 1
            columns: root.vertical ? 1 : 0
            spacing: 12
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            Repeater {
                model: root.shaped ? [] : root.spec.start || []
                WidgetHost { required property var modelData; spec: modelData; edge: win }
            }
            Rectangle { visible: (root.spec.start || []).length > 0; width: root.vertical ? root.icon : 1; height: root.vertical ? 1 : root.icon; color: Qt.alpha(Theme.main, 0.4) }
            Repeater {
                model: root.shaped ? [] : root.items
                Item {
                    id: cell
                    required property var modelData
                    readonly property bool focused: modelData.wins.some(w => w.isFocused)
                    readonly property int open: modelData.wins.length
                    readonly property color tone: root.spec.tone === "app" ? PaletteJs.appTone(modelData.entry.id, Theme.main) : root.spec.tone === "accent" ? Theme.accent : root.spec.tone === "grey" ? Qt.alpha(Theme.ink, 0.7) : Theme.main
                    readonly property color edgeColor: focused || root.spec.tone === "app" ? tone : Qt.alpha(Theme.ink, 0.25)
                    width: root.icon + 4; height: root.icon + 4
                    z: ma.containsMouse ? 2 : 0
                    // hover: grow from the screen edge, or lift off it
                    scale: root.hover === "grow" && ma.containsMouse ? 1.3 : 1
                    transformOrigin: root.edge === "bottom" ? Item.Bottom : root.edge === "top" ? Item.Top : root.edge === "left" ? Item.Left : Item.Right
                    property real lift: root.hover === "lift" && ma.containsMouse ? root.room * 0.7 : 0
                    transform: [
                        Matrix4x4 { matrix: root.skew(cell.width, cell.height) },
                        Translate {
                            x: root.edge === "left" ? cell.lift : root.edge === "right" ? -cell.lift : 0
                            y: root.edge === "top" ? cell.lift : root.edge === "bottom" ? -cell.lift : 0
                        }
                    ]
                    Behavior on scale { NumberAnimation { duration: Theme.tFast; easing.type: Easing.OutCubic } }
                    Behavior on lift { NumberAnimation { duration: Theme.tFast; easing.type: Easing.OutCubic } }

                    // ── cell looks ──
                    Rectangle {
                        anchors.fill: parent
                        visible: root.cellLook === "box" || root.cellLook === "ring"
                        radius: root.cellLook === "ring" ? width / 2 : 0
                        color: Qt.alpha(Theme.ink, 0.06)
                        border.color: cell.edgeColor
                        border.width: root.cellLook === "ring" && cell.focused ? 2 : 1
                    }
                    Repeater {      // ticks: L corners
                        model: root.cellLook === "ticks" ? 4 : 0
                        Item {
                            required property int index
                            readonly property bool r: index % 2 === 1
                            readonly property bool b: index >= 2
                            x: r ? cell.width - 8 : 0; y: b ? cell.height - 8 : 0; width: 8; height: 8
                            Rectangle { x: parent.r ? 6 : 0; width: 2; height: 8; color: cell.edgeColor }
                            Rectangle { y: parent.b ? 6 : 0; width: 8; height: 2; color: cell.edgeColor }
                        }
                    }
                    Rectangle {     // plate: solid, one corner cut
                        anchors.fill: parent
                        visible: root.cellLook === "plate"
                        color: cell.focused ? cell.tone : Qt.alpha(Theme.ink, 0.12)
                        clip: true
                        Rectangle { width: 14; height: 14; rotation: 45; x: -7; y: -7; color: Theme.bg }
                    }
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: root.icon - 8
                        source: Quickshell.iconPath(cell.modelData.entry.icon, "application-x-executable")
                        asynchronous: true
                    }
                    // ── running marker, on the side facing the screen ──
                    Rectangle {
                        visible: cell.open > 0 && root.marker !== "count"
                        readonly property bool v: root.vertical
                        readonly property int len: root.marker === "bar" ? (cell.open > 1 ? 22 : 12) : root.marker === "dot" ? 5 : 2
                        readonly property int across: root.marker === "bar" ? 3 : root.marker === "dot" ? 5 : 8
                        width: v ? across : len; height: v ? len : across
                        radius: root.marker === "dot" ? 2.5 : 0
                        x: v ? (root.edge === "left" ? parent.width + 3 : -3 - width) : (parent.width - width) / 2
                        y: v ? (parent.height - height) / 2 : (root.edge === "top" ? parent.height + 3 : -3 - height)
                        color: Theme.main
                    }
                    MText {
                        visible: cell.open > 0 && root.marker === "count"
                        text: String(cell.open).padStart(2, "0")
                        font.family: Theme.micro; font.pixelSize: 9; color: Theme.main
                        x: root.vertical ? (root.edge === "left" ? parent.width + 3 : -3 - implicitWidth) : (parent.width - implicitWidth) / 2
                        y: root.vertical ? (parent.height - implicitHeight) / 2 : (root.edge === "top" ? parent.height + 1 : -1 - implicitHeight)
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(cell.modelData)
                    }
                    Rectangle {
                        visible: ma.containsMouse
                        color: Theme.main
                        width: tip.implicitWidth + 10; height: 18
                        x: root.vertical ? (root.edge === "left" ? parent.width + 10 : -width - 10) : (parent.width - width) / 2
                        y: root.vertical ? (parent.height - height) / 2 : (root.edge === "top" ? parent.height + 8 : -height - 8)
                        z: 5
                        MText { id: tip; anchors.centerIn: parent; raw: cell.modelData.entry.name.toUpperCase(); maxLength: 40; font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
                    }
                }
            }
            Rectangle { visible: root.spec.launcher && root.items.length > 0; width: root.vertical ? root.icon : 1; height: root.vertical ? 1 : root.icon; color: Qt.alpha(Theme.main, 0.4) }
            Rectangle {
                visible: root.spec.launcher
                width: root.icon + 4; height: root.icon + 4
                color: "transparent"; border.color: Theme.main
                MText { anchors.centerIn: parent; text: "//"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.icon * 0.4; color: Theme.main }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.frame.panels && root.frame.panels.launcher) root.frame.panels.launcher.toggle() }
            }
            Rectangle { visible: (root.spec.end || []).length > 0; width: root.vertical ? root.icon : 1; height: root.vertical ? 1 : root.icon; color: Qt.alpha(Theme.main, 0.4) }
            Repeater {
                model: root.shaped ? [] : root.spec.end || []
                WidgetHost { required property var modelData; spec: modelData; edge: win }
            }
        }
    }
}
