import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Components

// DOCKET: a giant query over a bank of rules, results as slanted cards stacked down and to the
// right, the pick stood up tall and lit. Leaders fan from the pick to what it is: kind, whether it
// runs and where, and its description. Registration squares hold the corners.
Item {
    id: root
    property var l
    readonly property real k: 0.25                     // slant: x per unit of height
    readonly property real w: Math.min(820, width - 160)
    readonly property real x0: Math.round((width - w) / 2)
    readonly property real y0: Math.round(Math.max(l ? l.topClear + 50 : 60, height * 0.11))
    readonly property var sel: l ? l.selected : null
    readonly property var win: l ? l.windowOf(sel) : null
    // motion from the launcher: intro 0→1 as it opens, st(i, n) staggers part i of n on it, lock 0→1 after each pick change
    readonly property real intro: l ? l.intro : 1
    readonly property real lock: l ? l.lock : 1
    function st(i, n) { return l ? l.stage(i, n) : 1; }

    // rule bank: ragged full-width rules, the video's 22 px pitch
    Repeater {
        model: 30
        Rectangle {
            required property int index
            x: root.x0; y: root.y0 + index * 22
            width: root.w * [1, 0.78, 0.95, 0.51, 1, 0.88, 0.65][index % 7] * root.st(index, 30); height: 2
            color: Theme.main; opacity: 0.16
        }
    }
    // corners
    Repeater {
        model: 4
        Rectangle {
            required property int index
            x: root.x0 - 14 + (index % 2) * (root.w + 6); y: root.y0 - 14 + (index > 1 ? 30 * 22 + 6 : 0)
            width: 22; height: 22; color: "transparent"; border.color: Theme.main; border.width: 2
            opacity: root.st(index, 4); scale: 2.5 - 1.5 * opacity
            Rectangle { x: 9; y: 9; width: 2; height: 2; color: Theme.main }
        }
    }

    MText {
        x: root.x0 + 44; y: root.y0 + 6
        text: "EXEC // " + (root.l ? root.l.modeWord : "") + " — " + (root.l ? root.l.results.length : 0) + " MATCH" + (root.l && root.l.pool ? " / " + root.l.pool + " INDEXED" : "")
        font.family: Theme.micro; color: Theme.main
    }
    // the query, huge, with a block caret
    Row {
        x: root.x0 + 40 - (1 - root.intro) * 120; y: root.y0 + 26
        opacity: root.intro
        spacing: 10
        MText {
            id: q
            raw: root.l && root.l.query ? root.l.query.toUpperCase() : ""
            maxLength: 24
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 112
            font.variableAxes: ({ "wdth": 125 })
            color: Theme.ink
        }
        Rectangle { width: 44; height: 92; y: 12; color: Theme.main }
    }

    // calculator: the result stands where the cards would
    Item {
        visible: !!root.l && root.l.calcMode
        x: root.x0 + 40; y: root.y0 + 176; width: root.w - 80; height: 132
        Shape {
            anchors.fill: parent
            ShapePath {
                fillColor: Theme.main; strokeColor: "transparent"
                PathPolyline { path: [Qt.point(132 * root.k, 0), Qt.point(root.w - 80, 0), Qt.point(root.w - 80 - 132 * root.k, 132), Qt.point(0, 132), Qt.point(132 * root.k, 0)] }
            }
        }
        MText { x: 56; y: 14; text: "= RESULT"; font.family: Theme.micro; color: Theme.bg }
        MText { x: 56; y: 32; raw: root.l ? root.l.calcResult || "—" : ""; maxLength: 40; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 64; color: Theme.bg }
        MText { anchors { right: parent.right; rightMargin: 50; bottom: parent.bottom; bottomMargin: 16 } text: "ENTER // COPY"; font.family: Theme.micro; color: Theme.bg }
    }

    // the cards
    Repeater {
        model: root.l && !root.l.calcMode ? root.l.results : []
        Item {
            id: card
            required property var modelData
            required property int index
            readonly property bool on: index === root.l.current
            readonly property int rank: Math.abs(index - root.l.current)          // distance from the pick
            readonly property real h: on ? 132 : 64
            readonly property real off: on ? 0 : 20 + Math.min(rank, 4) * 30
            x: root.x0 + 40 + off
            y: root.y0 + 176 + index * 76 + (index > root.l.current ? 76 : 0)     // the pick takes two rows
            width: root.w - 80 - off * 0.6; height: h
            // cards deal in from the right, one after another
            readonly property real s: root.st(index + 3, 10)
            opacity: (on ? 1 : Math.max(0.45, 1 - rank * 0.12)) * s
            transform: Translate { x: (1 - card.s) * 220 }
            Behavior on y { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
            Shape {
                anchors.fill: parent
                ShapePath {
                    fillColor: card.on ? Theme.main : Qt.alpha(Theme.bg, 0.92)
                    strokeColor: Theme.main; strokeWidth: 2
                    PathPolyline { path: [Qt.point(card.h * root.k, 0), Qt.point(card.width, 0), Qt.point(card.width - card.h * root.k, card.h), Qt.point(0, card.h), Qt.point(card.h * root.k, 0)] }
                }
                // the pick flashes as it locks on
                ShapePath {
                    fillColor: card.on ? Qt.alpha(Theme.ink, (1 - root.lock) * 0.8) : "transparent"; strokeColor: "transparent"
                    PathPolyline { path: [Qt.point(card.h * root.k, 0), Qt.point(card.width, 0), Qt.point(card.width - card.h * root.k, card.h), Qt.point(0, card.h), Qt.point(card.h * root.k, 0)] }
                }
            }
            Behavior on height { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
            Rectangle {
                id: icoBox
                x: card.h * root.k * 0.5 + 22; anchors.verticalCenter: parent.verticalCenter
                width: card.on ? 72 : 40; height: width
                color: "transparent"; border.color: card.on ? Theme.bg : Theme.ink; border.width: 2
                IconImage {
                    anchors { fill: parent; margins: card.on ? 12 : 7 }
                    visible: card.modelData.kind !== "emoji" && source != ""
                    source: Quickshell.iconPath(card.modelData.icon, true)
                }
                MText { anchors.centerIn: parent; visible: card.modelData.kind === "emoji"; text: card.modelData.char || ""; font.pixelSize: card.on ? 40 : 22 }
            }
            Column {
                anchors { left: icoBox.right; leftMargin: 18; right: tail.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                MText {
                    visible: card.on
                    raw: root.l.code(card.index) + (card.modelData.genericName ? " // " + card.modelData.genericName : "")
                    maxLength: 60; elide: Text.ElideRight; width: parent.width
                    font.family: Theme.micro; font.capitalization: Font.AllUppercase; color: Theme.bg
                }
                MText {
                    raw: card.modelData.name; maxLength: 80
                    width: parent.width; elide: Text.ElideRight
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: card.on ? 60 : 26
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: card.on ? 30 : 18
                    font.variableAxes: ({ "wdth": 125 }); font.capitalization: Font.AllUppercase
                    color: card.on ? Theme.bg : Theme.ink
                }
            }
            Column {
                id: tail
                anchors { right: parent.right; rightMargin: card.h * root.k + 18; verticalCenter: parent.verticalCenter }
                MText { anchors.right: parent.right; visible: card.on; raw: root.l.modeTwin; maxLength: 4; font.family: Theme.kanji; font.weight: Font.Black; font.pixelSize: 22; color: Theme.bg }
                MText { anchors.right: parent.right; text: card.on ? "ENTER // " + root.l.verb : root.l.code(card.index); font.family: Theme.micro; color: card.on ? Theme.bg : Qt.alpha(Theme.ink, 0.45) }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: root.l.current = card.index
                onClicked: root.l.pick(card.index)
            }
        }
    }
    MText {
        visible: !!root.l && !root.l.calcMode && root.l.results.length === 0
        x: root.x0 + 44; y: root.y0 + 200
        text: "NO MATCH // = CALC  : GLYPH  > WINDOW"
        font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6)
    }

    // leaders from the pick to what it is
    readonly property real ox: root.x0 + root.w - 40 - 132 * root.k * 0.5
    readonly property real oy: root.y0 + 176 + (root.l ? root.l.current : 0) * 76 + 66
    readonly property var facts: !sel ? [] : [
        sel.kind === "window" ? "WINDOW // " + (sel.genericName || "?") : sel.kind === "emoji" ? "GLYPH" : sel.kind === "todo" ? "TO DO" : (sel.genericName || "APPLICATION"),
        sel.kind ? "" : win ? "RUNNING // WS " + root.l.wsIdx(win) : "NOT RUNNING",
        sel.comment || ""
    ].filter(t => t)
    Repeater {
        model: root.l && !root.l.calcMode ? root.facts : []
        Item {
            id: fact
            required property var modelData
            required property int index
            readonly property real tx: root.ox + 150 + index * 10
            readonly property real ty: root.oy - 70 + index * 62
            // leaders shoot out again on every new pick, one after another
            readonly property real d: Math.max(0, Math.min(1, root.lock * 1.6 - index * 0.3)) * root.st(4, 5)
            Shape {
                ShapePath {
                    strokeColor: Theme.palette.yellow; strokeWidth: 2; fillColor: "transparent"
                    strokeStyle: index === 2 ? ShapePath.DashLine : ShapePath.SolidLine
                    dashPattern: [2, 3]
                    startX: root.ox; startY: root.oy
                    PathLine { x: root.ox + (fact.tx - root.ox) * fact.d; y: root.oy + (fact.ty - root.oy) * fact.d }
                }
            }
            Rectangle {
                opacity: fact.d; scale: 2 - fact.d
                x: parent.tx - 15; y: parent.ty - 15; width: 30; height: 30; radius: 15
                color: "transparent"; border.color: Theme.palette.yellow; border.width: 2
                Rectangle { x: 14; y: -8; width: 2; height: 46; color: Theme.palette.yellow }
                Rectangle { y: 14; x: -8; height: 2; width: 46; color: Theme.palette.yellow }
            }
            MText {
                x: parent.tx + 36 + (1 - fact.d) * 30; y: parent.ty - height / 2
                opacity: fact.d
                raw: modelData; maxLength: 60; width: Math.min(implicitWidth, root.width - x - 30); elide: Text.ElideRight
                font.family: Theme.micro; font.capitalization: Font.AllUppercase; color: Theme.palette.yellow
            }
        }
    }

    MText {
        x: root.x0 + 40; y: root.y0 + 30 * 22 + 14
        opacity: root.st(9, 10)
        text: "= CALC   : GLYPH   > WINDOW   + TASK   ↑↓ SELECT   ⏎ " + (root.l ? root.l.verb : "") + "   ESC ABORT"
        font.family: Theme.micro; color: Theme.main
    }
}
