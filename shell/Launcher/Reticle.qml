import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Components

// RETICLE: a targeting ring in the middle of the screen. Results are crosshair targets on the
// ring, joined to the core by dotted leaders; the pick gets a solid leader, a lit label and the
// lock. The arc over the top fills with how far down the list the pick is. Tab or arrows rotate.
Item {
    id: root
    property var l
    readonly property real cx: width / 2
    readonly property real cy: Math.round(height * 0.47)
    readonly property real r: Math.min(380, height * 0.35)
    readonly property real rt: r * 0.79                       // where the targets sit
    readonly property int n: l ? l.results.length : 0
    // the targets swing round into place as it opens
    function ang(i) { return (-40 + i * 360 / Math.max(1, n) - (1 - intro) * 120) * Math.PI / 180; }
    // motion from the launcher: intro 0→1 as it opens, st(i, n) staggers part i of n on it, lock 0→1 after each pick change
    readonly property real intro: l ? l.intro : 1
    readonly property real lock: l ? l.lock : 1
    function st(i, n) { return l ? l.stage(i, n) : 1; }


    // the disc the ring sits on
    Rectangle { x: root.cx - root.r - 12; y: root.cy - root.r - 12; width: (root.r + 12) * 2; height: width; radius: width / 2; color: Qt.alpha(Theme.bg, 0.94); opacity: root.intro; scale: 0.7 + 0.3 * root.intro }
    Repeater {
        model: [[1, 1, 0.9], [0.79, 1, 0.3], [0.5, 1, 0.22]]
        Rectangle {
            required property var modelData
            required property int index
            readonly property real rr: root.r * modelData[0] * (0.5 + 0.5 * root.st(2 - index, 3))
            x: root.cx - rr; y: root.cy - rr; width: rr * 2; height: rr * 2; radius: rr
            color: "transparent"; border.color: Theme.main; border.width: modelData[0] === 1 ? 2 : 1; opacity: modelData[2]
        }
    }
    // ticks every 5°, long every 45° with the bearing
    Repeater {
        model: 72
        Item {
            required property int index
            x: root.cx; y: root.cy
            rotation: index * 5
            opacity: root.st(index, 72)            // the ticks sweep on round the ring
            Rectangle { x: -1; y: -root.r; width: 2; height: index % 9 === 0 ? 20 : 8; color: Theme.main }
            MText {
                visible: index % 9 === 0
                x: -width / 2; y: -root.r - 24
                rotation: -parent.rotation
                text: String((index * 5 + 270) % 360).padStart(3, "0")
                font.family: Theme.micro; font.pixelSize: 11; color: Theme.main
            }
        }
    }
    // progress arc: how far down the list the pick is
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: Theme.main; strokeWidth: 6; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [2.4, 0.7]
            PathAngleArc {
                centerX: root.cx; centerY: root.cy; radiusX: root.r + 40; radiusY: root.r + 40
                startAngle: -150; sweepAngle: 120 * (root.n ? (root.l.current + 1) / root.n : 0)
                Behavior on sweepAngle { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
            }
        }
    }

    // leaders and targets
    Repeater {
        model: root.l && !root.l.calcMode ? root.l.results : []
        Item {
            id: t
            required property var modelData
            required property int index
            readonly property bool on: index === root.l.current
            readonly property real tx: root.cx + Math.cos(root.ang(index)) * root.rt
            readonly property real ty: root.cy + Math.sin(root.ang(index)) * root.rt
            readonly property color c: on ? Theme.palette.yellow : Theme.main
            readonly property bool east: Math.cos(root.ang(index)) >= 0
            readonly property real s: root.st(index + 2, root.n + 2)
            Shape {
                ShapePath {
                    strokeColor: t.c; strokeWidth: 2; fillColor: "transparent"
                    strokeStyle: t.on ? ShapePath.SolidLine : ShapePath.DashLine; dashPattern: [1.5, 3]
                    startX: root.cx; startY: root.cy
                    PathLine { x: root.cx + (t.tx - root.cx) * t.s; y: root.cy + (t.ty - root.cy) * t.s }
                }
            }
            Rectangle {
                readonly property real s: t.on ? 36 + (1 - root.lock) * 44 : 20      // the lock closes in on a new pick
                opacity: t.s
                x: t.tx - s / 2; y: t.ty - s / 2; width: s; height: s; radius: s / 2
                color: t.on ? Theme.bg : "transparent"; border.color: t.c; border.width: 2
                Rectangle { x: parent.s / 2 - 1; y: -8; width: 2; height: parent.s + 16; color: t.c }
                Rectangle { y: parent.s / 2 - 1; x: -8; height: 2; width: parent.s + 16; color: t.c }
            }
            // label outside the ring, on the target's side
            Rectangle {
                id: tag
                opacity: t.s
                readonly property real gx: root.cx + Math.cos(root.ang(t.index)) * (root.r + 60)
                x: t.east ? gx : gx - width
                y: root.cy + Math.sin(root.ang(t.index)) * (root.r + 30) - height / 2
                width: col.implicitWidth + (t.on ? 24 : 0); height: col.implicitHeight + (t.on ? 12 : 0)
                color: t.on ? Theme.main : "transparent"
                Column {
                    id: col
                    anchors.centerIn: parent
                    MText {
                        anchors.right: t.east ? undefined : parent.right
                        raw: root.l.code(t.index) + (t.on && t.modelData.genericName ? " · " + t.modelData.genericName : "")
                        maxLength: 40; font.family: Theme.micro; font.capitalization: Font.AllUppercase
                        color: t.on ? Theme.bg : Qt.alpha(Theme.ink, 0.45)
                    }
                    Row {
                        anchors.right: t.east ? undefined : parent.right
                        spacing: 8
                        MText { visible: t.modelData.kind === "emoji"; text: t.modelData.char || ""; font.pixelSize: t.on ? 30 : 20 }
                        MText {
                            raw: t.modelData.name; maxLength: 28
                            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: t.on ? 34 : 22
                            font.variableAxes: ({ "wdth": 125 }); font.capitalization: Font.AllUppercase
                            color: t.on ? Theme.bg : Theme.ink
                        }
                    }
                }
                MText {
                    visible: t.on
                    anchors { left: t.east ? parent.right : undefined; right: t.east ? undefined : parent.left; margins: 12; verticalCenter: parent.verticalCenter }
                    text: "⏎ " + root.l.verb; font.family: Theme.micro; color: Theme.palette.yellow
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.l.current = t.index; onClicked: root.l.pick(t.index) }
            }
        }
    }
    Rectangle { x: root.cx - 8; y: root.cy - 8; width: 16; height: 16; radius: 8; color: Theme.main; scale: 1 + (1 - root.lock) * 0.8 }

    // the core: kanji twin, the query, the lock line
    MText {
        x: root.cx - width / 2; y: root.cy - 96
        raw: root.l ? root.l.modeTwin : ""; maxLength: 4
        font.family: Theme.kanji; font.weight: Font.Black; font.pixelSize: 18; color: Theme.main
    }
    Row {
        x: root.cx - width / 2; y: root.cy - 52
        spacing: 6
        MText {
            id: q
            raw: root.l ? (root.l.calcMode ? (root.l.calcResult ? "= " + root.l.calcResult : root.l.query) : root.l.query).toUpperCase() : ""
            maxLength: 20
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.min(92, root.r * 1.4 / Math.max(2, text.length) * 1.4)
            font.variableAxes: ({ "wdth": 125 }); color: Theme.ink
        }
        Rectangle { width: 36; height: q.font.pixelSize * 0.8; y: q.font.pixelSize * 0.12; color: Theme.main; visible: !(root.l && root.l.calcMode && root.l.calcResult) }
    }
    MText {
        x: root.cx - width / 2; y: root.cy + 58
        text: root.l ? (root.l.calcMode ? "ENTER // COPY" : root.n ? "LOCK " + (root.l.current + 1) + " / " + root.n + (root.l.pool ? "  //  " + root.l.pool + " INDEXED" : "") : "NO TARGET // = CALC  : GLYPH  > WINDOW") : ""
        font.family: Theme.micro; color: Theme.main
    }
    MText {
        x: root.cx - width / 2; y: root.cy + root.r + 60
        text: "= CALC   : GLYPH   > WINDOW   + TASK   ⇥ ROTATE   ⏎ " + (root.l ? root.l.verb : "") + "   ESC ABORT"
        font.family: Theme.micro; color: Theme.main
    }
}
