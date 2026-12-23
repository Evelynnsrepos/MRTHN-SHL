import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/dock.js" as DockJs
import "../Services/palette.js" as PaletteJs

// The dock's icons in one of the shapes that aren't a plain row (LayoutJs.DOCK_SHAPES), for the top
// and bottom edges. dock.js places the cells; the names wall flows its words itself.
Item {
    id: root
    required property var dock
    readonly property string shape: dock.shape
    readonly property int u: dock.icon
    readonly property var apps: dock.items.concat(dock.spec.launcher ? [{ launcher: true, wins: [] }] : [])
    readonly property bool upper: dock.edge === "top"
    readonly property int focusAt: apps.findIndex(a => a.wins.some(w => w.isFocused))
    property int hoverAt: -1
    property int turn: Math.max(0, focusAt)          // orbit: the icon on top; follows the focus, scroll turns it
    onFocusAtChanged: if (focusAt >= 0) turn = focusAt
    readonly property var news: apps.map(a => unread(a))
    readonly property var spot: DockJs.place(shape, apps.length, u, focusAt, hoverAt, Math.min(turn, apps.length - 1), news)
    readonly property bool names: shape === "names"
    readonly property real base: names ? words.implicitHeight : spot.base
    property list<Region> hits
    implicitWidth: names ? Math.min(implicitNames, dock.frame.screen.width * 0.6) : spot.w
    implicitHeight: names ? words.implicitHeight : spot.h
    property real implicitNames: 0

    function unread(a) {
        if (a.launcher || !Notifs.unread) return 0;
        const n = (a.entry.name || "").toLowerCase();
        return Notifs.history.slice(0, Notifs.unread).filter(e => e.app.toLowerCase() === n).length;
    }
    function run(a) { if (!a.launcher) dock.activate(a); else if (dock.frame.panels && dock.frame.panels.launcher) dock.frame.panels.launcher.toggle(); }
    function appName(a) { return a ? (a.launcher ? "LAUNCHER" : a.entry.name.toUpperCase()) : ""; }
    // dock.tone: auto = the color the shape was drawn in
    function tone(a, auto) {
        const t = dock.spec.tone && dock.spec.tone !== "auto" ? dock.spec.tone : auto;
        return t === "app" ? (a.launcher ? Theme.main : PaletteJs.appTone(a.entry.id, Theme.main)) : t === "accent" ? Theme.accent : t === "grey" ? Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.78)) : Theme.main;
    }
    readonly property color dark: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.14))
    // dark or light text for what it lies on
    function over(c) { return 0.3 * c.r + 0.59 * c.g + 0.11 * c.b > 0.45 ? (Theme.bg.hslLightness < 0.5 ? Theme.bg : Theme.ink) : (Theme.bg.hslLightness < 0.5 ? Theme.ink : Theme.bg); }
    function findHits() {
        const out = [], rep = names ? wordRep : cells;
        for (let i = 0; i < rep.count; i++) { const c = rep.itemAt(i); if (c) out.push(c.hit); }
        hits = out;
    }
    Connections { target: cells; function onCountChanged() { Qt.callLater(root.findHits); } }
    Connections { target: wordRep; function onCountChanged() { Qt.callLater(root.findHits); } }
    WheelHandler { enabled: root.shape === "orbit"; onWheel: e => root.turn = Math.max(0, Math.min(root.apps.length - 1, root.turn + (e.angleDelta.y > 0 ? -1 : 1))) }

    component Glyph: Item {
        property var app
        property real size: root.u
        property color ink: Theme.ink
        implicitWidth: size; implicitHeight: size
        IconImage { visible: !parent.app.launcher; anchors.fill: parent; source: parent.app.launcher ? "" : Quickshell.iconPath(parent.app.entry.icon, "application-x-executable"); asynchronous: true }
        MText { visible: !!parent.app.launcher; anchors.centerIn: parent; text: "//"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: parent.size * 0.7; color: parent.ink }
    }

    // ── what lies under the cells ──
    Item {
        anchors.fill: parent
        transform: Scale { yScale: root.upper ? -1 : 1; origin.y: root.height / 2 }
        // nodes: the fat band, lit up to the last running app
        Rectangle { visible: root.shape === "nodes"; x: root.u * 0.5; width: parent.width - root.u; height: root.u * 0.55; y: 6 + root.u * 0.375; color: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.22)) }
        Rectangle {
            visible: root.shape === "nodes"
            readonly property int last: root.apps.reduce((m, a, i) => a.wins.length ? i : m, -1)
            x: root.u * 0.5; width: Math.max(0, last) * 2.35 * root.u + (last >= 0 ? root.u : 0); height: root.u * 0.55; y: 6 + root.u * 0.375
            Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } }
            color: Qt.tint(Theme.bg, Qt.alpha(Theme.main, 0.55))
        }
        Rectangle { visible: root.shape === "loot"; anchors { fill: parent; margins: -6 } color: Theme.bg }
        Shape {     // orbit: the ring and a thin inner one
            visible: root.shape === "orbit"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Theme.main; strokeWidth: 3; fillColor: Qt.alpha(Theme.bg, 0.86); PathAngleArc { centerX: root.width / 2; centerY: root.spot.cy || 0; radiusX: root.spot.R || 0; radiusY: radiusX; startAngle: 180; sweepAngle: 180 } }
            ShapePath { strokeColor: Qt.alpha(Theme.ink, 0.3); strokeWidth: 1; fillColor: "transparent"; PathAngleArc { centerX: root.width / 2; centerY: root.spot.cy || 0; radiusX: (root.spot.R || 0) - root.u * 1.4; radiusY: radiusX; startAngle: 180; sweepAngle: 180 } }
        }
        Canvas {    // checker: a floor running away from you
            visible: root.shape === "checker"
            y: 1.65 * root.u; width: parent.width; height: 0.95 * root.u
            property color c: Theme.main
            onCChanged: requestPaint(); onWidthChanged: requestPaint(); onVisibleChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"); g.reset();
                if (!visible) return;
                const rows = 3, n = Math.max(4, Math.round(width / (root.u * 0.9))), inset = root.u * 1.1;
                const at = (i, t) => { const l = inset * (1 - t); return l + (width - 2 * l) * i / n; };       // t: 0 far, 1 near
                g.fillStyle = Theme.bg; g.beginPath(); g.moveTo(inset, 0); g.lineTo(width - inset, 0); g.lineTo(width, height); g.lineTo(0, height); g.fill();
                g.fillStyle = c;
                for (let r = 0; r < rows; r++) {
                    const t0 = Math.pow(r / rows, 1.35), t1 = Math.pow((r + 1) / rows, 1.35);
                    for (let i = r % 2; i < n; i += 2) { g.beginPath(); g.moveTo(at(i, t0), t0 * height); g.lineTo(at(i + 1, t0), t0 * height); g.lineTo(at(i + 1, t1), t1 * height); g.lineTo(at(i, t1), t1 * height); g.fill(); }
                }
            }
        }
    }
    MText {
        visible: root.shape === "orbit"
        x: (parent.width - width) / 2; y: root.upper ? root.u * 0.4 : parent.height - height - root.u * 0.4
        width: Math.min(implicitWidth, root.u * 8)
        raw: root.appName(root.apps[root.hoverAt >= 0 ? root.hoverAt : root.turn]); maxLength: 30
        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.u * 0.55; font.variableAxes: ({ "wdth": 125 })
    }

    Repeater {
        id: cells
        model: root.names ? [] : root.apps
        Item {
            id: cell
            required property var modelData
            required property int index
            readonly property var s: root.spot.cells[index] || { x: 0, y: 0, w: 1, h: 1, z: 0, rot: 0 }
            readonly property Region hit: Region { item: cell.visible ? cell : null }
            readonly property bool focused: index === root.focusAt
            readonly property bool open: modelData.wins.length > 0
            readonly property bool hot: ma.containsMouse
            readonly property int fresh: root.news[index] || 0
            visible: !s.off
            x: s.x; y: root.upper ? root.height - s.y - s.h : s.y; width: s.w; height: s.h; z: s.z + (hot && root.shape === "loot" ? 5 : 0); rotation: root.upper ? -s.rot : s.rot
            scale: root.dock.hover === "grow" && hot ? 1.2 : 1
            transformOrigin: root.upper ? Item.Top : Item.Bottom
            transform: Translate { y: root.dock.hover === "lift" && cell.hot ? (root.upper ? 1 : -1) * root.dock.room * 0.7 : 0; Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } } }
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
            Behavior on rotation { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutBack } }
            Loader { anchors.fill: parent; sourceComponent: ({ ability: ability, loot: loot, strip: strip, nodes: node, orbit: planet, shuffle: card, stubs: stub, checker: box, pile: plate })[root.shape] }

            Component {
                id: ability
                Item {
                    readonly property color fill: root.tone(cell.modelData, "grey")
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.darker(fill, 1.35) } GradientStop { position: 0.35; color: fill } GradientStop { position: 0.6; color: Qt.darker(fill, 1.25) } GradientStop { position: 1; color: fill } }
                        opacity: cell.open || cell.hot ? 1 : 0.55
                    }
                    Glyph { app: cell.modelData; anchors.centerIn: parent; anchors.verticalCenterOffset: -2; size: root.u * 0.8; ink: Theme.bg }
                    Rectangle { visible: cell.open; width: parent.width; height: 5; y: root.upper ? 0 : parent.height - 5; color: cell.focused ? Theme.main : Theme.ink }
                    Rectangle {     // how many windows, as a keycap
                        visible: cell.open
                        width: 22; height: 18; radius: 3; color: Theme.bg; border.color: Theme.ink
                        x: (parent.width - width) / 2; y: root.upper ? -24 : parent.height + 6
                        MText { anchors.centerIn: parent; text: String(cell.modelData.wins.length); font.pixelSize: 11; font.weight: Font.Bold }
                    }
                }
            }
            Component {
                id: loot
                Rectangle {
                    readonly property color c: root.tone(cell.modelData, "app")
                    gradient: Gradient { GradientStop { position: 0.2; color: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.12)) } GradientStop { position: 1; color: cell.open ? c : Qt.tint(Theme.bg, Qt.alpha(c, 0.4)) } }
                    border.color: Theme.ink; border.width: cell.focused ? 2 : 0
                    Glyph {
                        app: cell.modelData; anchors.centerIn: parent; size: Math.min(parent.height, parent.width) * 0.66
                        scale: cell.hot ? 1.35 : 1; rotation: cell.hot ? -10 : 0
                        anchors.verticalCenterOffset: cell.hot ? -parent.height * 0.15 : 0
                        Behavior on scale { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutBack } }
                        Behavior on rotation { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutBack } }
                    }
                }
            }
            Component {
                id: strip
                Rectangle {
                    gradient: Gradient { GradientStop { position: 0; color: root.tone(cell.modelData, "app") } GradientStop { position: 1; color: Theme.bg } }
                    opacity: 1
                    Glyph { app: cell.modelData; anchors.centerIn: parent; anchors.verticalCenterOffset: cell.focused ? -root.u * 0.25 : 0; size: root.u * (cell.focused ? 1.5 : 0.9) }
                    Rectangle { visible: cell.open; width: parent.width; height: cell.focused ? root.u * 0.5 : 4; y: root.upper ? 0 : parent.height - height; color: cell.focused ? Theme.main : Theme.ink }
                }
            }
            Component {
                id: node
                Rectangle {
                    color: cell.focused ? root.tone(cell.modelData, "main") : root.dark
                    Rectangle { visible: cell.focused || cell.hot; anchors { fill: parent; margins: -5 } color: "transparent"; border.color: Theme.ink; border.width: 2 }
                    Rectangle { visible: cell.open && !cell.focused; width: parent.width; height: 4; y: root.upper ? 0 : parent.height - 4; color: root.tone(cell.modelData, "main") }
                    Glyph { app: cell.modelData; anchors.centerIn: parent; size: root.u * 0.8; opacity: cell.open || cell.hot || cell.modelData.launcher ? 1 : 0.55 }
                }
            }
            Component {
                id: planet
                Rectangle {
                    radius: width / 2
                    color: cell.index === root.turn ? root.tone(cell.modelData, "main") : Theme.bg
                    border.color: root.tone(cell.modelData, "main"); border.width: cell.open ? 4 : 2
                    Glyph { app: cell.modelData; anchors.centerIn: parent; size: parent.width * 0.58; ink: cell.index === root.turn ? Theme.bg : Theme.ink }
                }
            }
            Component {
                id: card
                Rectangle {
                    antialiasing: true
                    color: cell.focused ? root.tone(cell.modelData, "main") : Theme.bg
                    border.color: cell.focused ? color : cell.open || cell.hot ? Theme.ink : Qt.alpha(Theme.ink, 0.4); border.width: 2
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.17, 0, cell.height * 0.085, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Glyph { app: cell.modelData; anchors.centerIn: parent; anchors.horizontalCenterOffset: cell.focused || cell.hot ? 0 : -parent.width * 0.1; size: root.u * 1.05 }
                }
            }
            Component {
                id: stub
                Rectangle {
                    antialiasing: true
                    color: cell.fresh || cell.focused ? root.tone(cell.modelData, "main") : cell.open ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.7))
                    Column {
                        anchors.centerIn: parent; spacing: 6
                        Glyph { app: cell.modelData; anchors.horizontalCenter: parent.horizontalCenter; size: root.u * 1.05; ink: Theme.bg }
                        MText { anchors.horizontalCenter: parent.horizontalCenter; text: cell.fresh ? cell.fresh + " NEW" : cell.open ? cell.modelData.wins.length + " OPEN" : "NO. " + String(cell.index + 1).padStart(2, "0"); font.family: Theme.micro; font.pixelSize: Math.max(10, root.u * 0.25); color: Theme.bg }
                    }
                    Column {    // the perforation
                        x: parent.width - 2; spacing: 4
                        Repeater { model: Math.floor(cell.height / 10); Rectangle { width: 2; height: 6; color: Qt.alpha(Theme.bg, 0.6) } }
                    }
                }
            }
            Component {
                id: box
                Rectangle {
                    color: Theme.bg
                    border.width: 2; border.color: cell.focused ? root.tone(cell.modelData, "accent") : cell.open || cell.hot ? Theme.ink : Qt.alpha(Theme.ink, 0.35)
                    Glyph { app: cell.modelData; anchors.centerIn: parent; size: root.u * 0.95 }
                    Rectangle { visible: cell.focused; anchors { fill: parent; margins: -5 } color: "transparent"; border.color: parent.border.color }
                }
            }
            Component {
                id: plate
                Rectangle {
                    color: root.dock.spec.tone && root.dock.spec.tone !== "auto" ? root.tone(cell.modelData, "main") : cell.focused ? Theme.main : cell.open ? Theme.ink : cell.index % 2 ? root.dark : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.24))
                    border.color: Theme.bg; border.width: 2
                    Glyph { app: cell.modelData; x: 12; anchors.verticalCenter: parent.verticalCenter; size: root.u * 0.62; ink: root.over(parent.color) }
                    MText { x: 12 + root.u * 0.85; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 8; raw: root.appName(cell.modelData); maxLength: 30; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.u * 0.42; font.variableAxes: ({ "wdth": 125 }); color: root.over(parent.color) }
                }
            }

            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.run(cell.modelData)
                onContainsMouseChanged: { if (containsMouse) { leave.stop(); root.hoverAt = cell.index; } else if (root.hoverAt === cell.index) leave.restart(); }
            }
            Rectangle {     // the name of what you point at, where the shape doesn't show it
                visible: cell.hot && ["orbit", "pile"].indexOf(root.shape) < 0
                color: Theme.main
                width: tip.implicitWidth + 10; height: 18; rotation: -cell.rotation
                x: (parent.width - width) / 2; y: root.upper ? parent.height - 22 : 4
                MText { id: tip; anchors.centerIn: parent; raw: root.appName(cell.modelData); maxLength: 40; font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
            }
        }
    }
    Timer { id: leave; interval: 250; onTriggered: root.hoverAt = -1 }     // the pile moves under the pointer; don't flicker

    // names: no icons at all, open apps solid, the rest outlined
    Flow {
        id: words
        visible: root.names
        width: root.width; spacing: root.u * 0.25
        Repeater {
            id: wordRep
            model: root.names ? root.apps : []
            Rectangle {
                id: word
                required property var modelData
                required property int index
                readonly property Region hit: Region { item: word }
                readonly property bool focused: index === root.focusAt
                readonly property bool open: modelData.wins.length > 0
                width: wt.implicitWidth + 16; height: root.u * 0.98
                scale: root.dock.hover === "grow" && wma.containsMouse ? 1.15 : 1; z: wma.containsMouse ? 1 : 0
                transformOrigin: root.upper ? Item.Top : Item.Bottom
                transform: Translate { y: root.dock.hover === "lift" && wma.containsMouse ? (root.upper ? 1 : -1) * root.dock.room * 0.5 : 0; Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tFast) } } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(Theme.tFast) } }
                color: focused ? root.tone(modelData, "main") : "transparent"
                MText {
                    id: wt
                    anchors.centerIn: parent
                    raw: word.modelData.launcher ? "//" : root.appName(word.modelData); maxLength: 24
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: root.u * 0.88; font.letterSpacing: -root.u * 0.02; font.variableAxes: ({ "wdth": 125 })
                    color: word.focused ? Theme.bg : wma.containsMouse ? root.tone(word.modelData, "main") : word.open ? Theme.ink : Theme.bg
                    style: word.focused ? Text.Normal : Text.Outline; styleColor: word.open ? Theme.bg : Theme.ink     // no card behind them: both must read on light and dark wallpapers
                }
                Component.onCompleted: root.measure()
                MouseArea { id: wma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.run(word.modelData) }
            }
        }
    }
    function measure() { let w = 0; for (let i = 0; i < wordRep.count; i++) { const it = wordRep.itemAt(i); if (it) w += it.width + words.spacing; } implicitNames = Math.ceil(w) + 2; }
    Connections { target: wordRep; function onItemAdded() { Qt.callLater(root.measure); } function onItemRemoved() { Qt.callLater(root.measure); } }
}
