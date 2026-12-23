import QtQuick
import qs.Widgets
import "../Services/layout.js" as LayoutJs
import qs.Theme
import qs.Components
import qs.Services
import QtQuick.Shapes

// Workspace squares: filled = active (and longer), dot = has windows, red outline = urgent. Click to go there,
// or scroll over it to step through them.
// With a numbered label style (screens.wsLabels) each square carries its number instead of the dot.
// screens.wsLook swaps the squares on a horizontal edge for: trajectory (dots on a line, solid behind
// you, dotted ahead, a ring on yours), ring (one sector per workspace, yours lit, its number beside),
// wall (the names as words, yours on a block) or stack (slanted tabs, yours lit, its name after them).
WidgetBase {
    id: root
    readonly property string look: vertical ? "band" : LayoutJs.widgetLook(opts && opts.id ? opts : "") || Config.screens.wsLook
    property bool bare: false             // inside WorkspaceName: the name is already shown
    readonly property var list: frame ? frame.workspaces : []
    readonly property int active: Math.max(0, list.findIndex(w => w.isActive))
    function short(w) { const l = Config.wsShort(w.idx); return l || String(w.idx).padStart(2, "0"); }
    function word(w) { return (w.name || "Sector").toUpperCase(); }
    // the same in the label style, for the looks that write the name out: "WORK", "01", "一号区", "WORK // 一区"
    function named(w) { return Config.screens.wsLabels === "name" ? word(w) : Config.wsLabel(w.name, w.idx).toUpperCase(); }
    readonly property string face: ["chinese", "japanese"].indexOf(Config.screens.wsLabels) >= 0 ? Theme.kanji : Theme.headline
    readonly property Item shown: look === "trajectory" ? traj : look === "ring" ? ring : look === "wall" ? wall : look === "stack" ? stack : look === "tabs" ? tabs : look === "shingle" ? shingle : g
    implicitWidth: shown.implicitWidth; implicitHeight: shown.implicitHeight

    // Nothing here changes size when the active workspace changes, so the indicator and whatever
    // sits beside it on the bar stay put: labels are as wide as the widest one, squares keep their slot.
    function widest(fm, strs) {
        let w = 0;
        for (const s of strs) w = Math.max(w, fm.advanceWidth(s));
        return Math.ceil(w) + 2;
    }

    // scroll to switch
    WsWheel { anchors.fill: parent; z: -1; list: root.list }

    // trajectory
    Item {
        id: traj
        visible: root.look === "trajectory"
        readonly property int pitch: 30
        implicitWidth: Math.max(0, root.list.length - 1) * pitch + 24 + (root.bare ? 0 : lab.width + 10)
        implicitHeight: 22
        Shape {
            ShapePath {
                strokeColor: root.main; strokeWidth: 2; fillColor: "transparent"
                PathPolyline { path: [Qt.point(12, 11), Qt.point(12 + root.active * traj.pitch, 11)] }
            }
            ShapePath {
                strokeColor: root.main; strokeWidth: 1; fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [1, 3]
                PathPolyline { path: [Qt.point(12 + root.active * traj.pitch, 11), Qt.point(12 + Math.max(0, root.list.length - 1) * traj.pitch, 11)] }
            }
        }
        Repeater {
            model: traj.visible ? root.list : []
            Item {
                required property var modelData
                required property int index
                x: 12 + index * traj.pitch; y: 11
                Rectangle {
                    readonly property bool on: parent.modelData.isActive
                    x: -width / 2; y: -height / 2
                    width: on ? 18 : 7; height: width; radius: width / 2
                    color: on || parent.index < root.active ? (on ? "transparent" : root.main) : Theme.bg
                    border.color: parent.modelData.isUrgent ? Theme.alarm : on ? Theme.accent : root.main
                    border.width: on ? 2 : 1.5
                    Rectangle { visible: parent.on; anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Theme.accent }
                }
                MouseArea { x: -12; y: -11; width: 24; height: 22; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
            }
        }
        MText {
            id: lab
            visible: !root.bare
            x: 24 + Math.max(0, root.list.length - 1) * traj.pitch; anchors.verticalCenter: parent.verticalCenter
            raw: root.list[root.active] ? Config.wsLabel(root.list[root.active].name, root.list[root.active].idx).toUpperCase() : ""
            maxLength: 30
            FontMetrics { id: labFm; font: lab.font }
            width: root.widest(labFm, root.list.map(w => Config.wsLabel(w.name, w.idx).toUpperCase()))
            font.family: Config.wsKanji ? Theme.kanji : Theme.micro; font.pixelSize: 11; color: Theme.accent
        }
    }

    // ring
    Row {
        id: ring
        visible: root.look === "ring"
        spacing: 6
        Canvas {
            id: donut
            width: 24; height: 24
            anchors.verticalCenter: parent.verticalCenter
            property var l: root.list
            property color c: root.main
            property color hot: Theme.accent
            onLChanged: requestPaint(); onCChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"); g.reset();
                const n = Math.max(1, l.length), seg = 2 * Math.PI / n;
                g.lineWidth = 5;
                for (let i = 0; i < l.length; i++) {
                    g.strokeStyle = l[i].isActive ? hot : l[i].isUrgent ? Theme.alarm : Qt.rgba(c.r, c.g, c.b, l[i].isOccupied ? 0.9 : 0.25);
                    g.beginPath(); g.arc(12, 12, 9, -Math.PI / 2 + i * seg + 0.12, -Math.PI / 2 + (i + 1) * seg - 0.12); g.stroke();
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                // a click goes to the next workspace round the ring
                onClicked: if (root.list.length) Compositor.focusWorkspace(root.list[(root.active + 1) % root.list.length])
            }
        }
        Column {
            visible: !root.bare
            anchors.verticalCenter: parent.verticalCenter
            FontMetrics { id: rsFm; font: rs.font }
            FontMetrics { id: rwFm; font: rw.font }
            width: Math.max(root.widest(rsFm, root.list.map(w => root.short(w))), root.widest(rwFm, root.list.map(w => root.word(w).slice(0, 20))))
            MText { id: rs; text: root.list[root.active] ? root.short(root.list[root.active]) : ""; font.family: Config.wsKanji ? Theme.kanji : Theme.micro; font.pixelSize: 11; color: Theme.accent }
            MText { id: rw; raw: root.list[root.active] ? root.word(root.list[root.active]) : ""; maxLength: 20; font.family: Theme.micro; font.pixelSize: 9; color: root.main }
        }
    }

    // wall
    Row {
        id: wall
        visible: root.look === "wall"
        spacing: 2
        Repeater {
            model: wall.visible ? root.list : []
            Rectangle {
                required property var modelData
                readonly property bool on: modelData.isActive
                width: wt.implicitWidth + 12; height: 22
                color: on ? root.main : "transparent"
                border.color: modelData.isUrgent ? Theme.alarm : "transparent"
                MText {
                    id: wt
                    anchors.centerIn: parent
                    raw: root.named(parent.modelData)
                    maxLength: 24
                    font.family: root.face; font.weight: Font.Black; font.pixelSize: 16
                    font.variableAxes: ({ "wdth": 125 })
                    color: parent.on ? Theme.bg : parent.modelData.isOccupied ? Qt.alpha(Theme.ink, 0.45) : Qt.alpha(Theme.ink, 0.2)
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
            }
        }
    }

    // stack
    Row {
        id: stack
        visible: root.look === "stack"
        spacing: 3
        Repeater {
            model: stack.visible ? root.list : []
            Rectangle {
                required property var modelData
                readonly property bool on: modelData.isActive
                width: 26; height: on ? 24 : 20
                anchors.verticalCenter: parent.verticalCenter
                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.25, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                color: on ? root.main : "transparent"
                border.color: modelData.isUrgent ? Theme.alarm : Qt.alpha(root.main, modelData.isOccupied || on ? 1 : 0.4)
                MText {
                    anchors.centerIn: parent
                    text: root.short(parent.modelData)
                    font.family: parent.on ? Theme.headline : (Config.wsKanji ? Theme.kanji : Theme.micro)
                    font.weight: parent.on ? Font.Black : Font.Normal
                    font.pixelSize: parent.on ? 13 : 10
                    color: parent.on ? Theme.bg : root.main
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(parent.modelData) }
            }
        }
        // the active one's name after the tabs, in a box as wide as the longest name
        MText {
            id: st
            visible: !root.bare
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 6
            raw: root.list[root.active] ? root.word(root.list[root.active]) : ""
            maxLength: 24
            FontMetrics { id: stFm; font: st.font }
            width: root.widest(stFm, root.list.map(w => root.word(w).slice(0, 24))) + 6
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 13
            color: root.main
        }
    }

    // tabs: a menu tab per workspace, yours filled, the number of windows stuck to its side
    Row {
        id: tabs
        visible: root.look === "tabs"
        spacing: 6
        Repeater {
            model: tabs.visible ? root.list : []
            Row {
                id: tab
                required property var modelData
                readonly property bool on: modelData.isActive
                readonly property int count: Compositor.windowsFor(modelData.id).length
                Rectangle {
                    width: tt.implicitWidth + 26; height: 26
                    color: tab.on ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.16))
                    border.color: Theme.alarm; border.width: tab.modelData.isUrgent ? 2 : 0
                    MText {
                        id: tt; anchors.centerIn: parent
                        raw: tab.modelData.name ? root.named(tab.modelData) : root.short(tab.modelData); maxLength: 24
                        font.family: root.face; font.weight: Font.Black; font.pixelSize: 13; font.variableAxes: ({ "wdth": 125 })
                        color: tab.on ? Theme.bg : Qt.alpha(Theme.ink, 0.7)
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(tab.modelData) }
                }
                Rectangle {
                    width: 18; height: 26                                       // always there, so tabs never shift
                    color: tab.count > 0 ? root.main : tab.on ? Theme.ink : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.16))
                    MText { anchors.centerIn: parent; text: tab.count > 0 ? String(Math.min(99, tab.count)) : ""; font.weight: Font.Bold; font.pixelSize: 12; color: Theme.bg }
                }
            }
        }
    }

    // shingle: slanted plates laid over each other, yours on top and taller
    Item {
        id: shingle
        visible: root.look === "shingle"
        readonly property int h: Math.min(root.thick, 60)
        readonly property int plateW: { let w = 0; for (const x of root.list) w = Math.max(w, shFm.advanceWidth(root.named(x).slice(0, 18))); return Math.ceil(w) + 56; }
        readonly property int pitch: plateW - 22
        implicitWidth: Math.max(1, root.list.length) * pitch + 22; implicitHeight: h
        FontMetrics { id: shFm; font.family: root.face; font.weight: Font.Black; font.pixelSize: 19; font.variableAxes: ({ "wdth": 125 }) }
        Repeater {
            model: shingle.visible ? root.list : []
            Item {
                id: sh
                required property var modelData
                required property int index
                readonly property bool on: modelData.isActive
                x: index * shingle.pitch; z: on ? 100 : 50 - index
                width: shingle.plateW; height: shingle.h
                Rectangle {
                    y: sh.on ? 0 : shingle.h * 0.12
                    width: parent.width; height: sh.on ? shingle.h : shingle.h * 0.76
                    Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                    color: sh.on ? root.main : Qt.tint(Theme.bg, Qt.alpha(Theme.ink, Math.max(0.08, 0.24 - sh.index * 0.05)))
                    border.color: Theme.alarm; border.width: sh.modelData.isUrgent ? 2 : 0
                    antialiasing: true
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.4, 0, shingle.h * 0.2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                }
                MText {
                    anchors.centerIn: parent
                    raw: root.named(sh.modelData).slice(0, 18)
                    font.family: root.face; font.weight: Font.Black; font.pixelSize: sh.on ? 19 : 13; font.variableAxes: ({ "wdth": 125 })
                    color: sh.on ? Theme.bg : sh.modelData.isOccupied ? Theme.ink : Qt.alpha(Theme.ink, 0.5)
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(sh.modelData) }
            }
        }
    }

    Grid {
        id: g
        visible: root.look === "band"
        rows: root.vertical ? 0 : 1
        columns: root.vertical ? 1 : 0
        spacing: 4
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            model: g.visible ? root.list : []
            // every square owns a slot as long as an active one, so switching never shifts the others;
            // the active square grows inside its own slot
            Item {
                id: slot
                required property var modelData
                readonly property string glyph: Config.wsShort(modelData.idx)
                readonly property int base: glyph ? 20 : 16
                readonly property int full: base + 10
                width: root.vertical ? base : full
                height: root.vertical ? full : base
                Rectangle {
                    readonly property int len: slot.modelData.isActive ? slot.full : slot.base
                    anchors.centerIn: parent
                    width: root.vertical ? slot.base : len
                    height: root.vertical ? len : slot.base
                    color: slot.modelData.isActive ? root.main : "transparent"
                    border.color: slot.modelData.isUrgent ? Theme.alarm : root.main
                    border.width: 1
                    Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                    Rectangle { visible: !slot.glyph && !slot.modelData.isActive && slot.modelData.isOccupied; anchors { fill: parent; margins: 4 } color: root.main }
                    MText {
                        visible: !!slot.glyph
                        anchors.centerIn: parent
                        text: slot.glyph
                        font.family: Config.wsKanji ? Theme.kanji : Theme.micro; font.pixelSize: 12
                        color: slot.modelData.isActive ? Theme.bg : slot.modelData.isOccupied ? root.main : Qt.alpha(root.main, 0.45)
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Compositor.focusWorkspace(slot.modelData) }
            }
        }
    }
}
