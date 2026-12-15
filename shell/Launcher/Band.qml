import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Components
import qs.Effects

// BAND: a flood band across the middle of the screen. The query stands huge in the band over a
// tilted wall of the pick's name; results run as tiles in a strip under it, a dotted trajectory
// running on past the last one; a ticker of keys under that. ←→ move along the tiles.
Item {
    id: root
    property var l
    readonly property real by: Math.round(height * 0.28)
    readonly property real bh: 250
    readonly property real pad: Math.max(40, width * 0.06)
    readonly property var sel: l ? l.selected : null
    // motion from the launcher: intro 0→1 as it opens, st(i, n) staggers part i of n on it, lock 0→1 after each pick change
    readonly property real intro: l ? l.intro : 1
    readonly property real lock: l ? l.lock : 1
    function st(i, n) { return l ? l.stage(i, n) : 1; }

    Rectangle {
        id: band
        x: 0; y: root.by; width: root.width; height: root.bh
        color: Theme.main
        transform: Translate { x: -(1 - root.intro) * root.width }      // the band sweeps in from the left
        clip: true
        WordWall {
            anchors.fill: parent
            word: (root.sel ? root.sel.name : root.l && root.l.query || "RUN").toUpperCase().slice(0, 20)
            rows: 4; lit: -1; size: 120; tilt: -8
            color: Qt.alpha(Theme.bg, 0.35); litColor: Theme.bg
        }
        MText { x: root.pad; y: 22; text: "INITIATE // QUERY // " + (root.l ? root.l.modeWord : ""); font.family: Theme.micro; color: Theme.bg }
        Row {
            x: root.pad - 8; y: 44
            spacing: 10
            MText {
                id: q
                raw: root.l ? (root.l.calcMode && root.l.calcResult ? "= " + root.l.calcResult : root.l.query).toUpperCase() : ""
                maxLength: 22
                font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 160
                font.variableAxes: ({ "wdth": 125 }); color: Theme.bg
            }
            Rectangle { width: 64; height: 130; y: 22; color: Theme.bg; visible: !(root.l && root.l.calcMode && root.l.calcResult) }
        }
        Column {
            anchors { right: parent.right; rightMargin: root.pad; top: parent.top; topMargin: 36 }
            MText { anchors.right: parent.right; text: root.l ? (root.l.calcMode ? "ENTER // COPY" : root.l.results.length + " MATCH") : ""; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 44; font.variableAxes: ({ "wdth": 125 }); color: Theme.bg }
            MText { anchors.right: parent.right; raw: root.l ? root.l.modeTwin : ""; maxLength: 4; font.family: Theme.kanji; font.weight: Font.Black; font.pixelSize: 30; color: Theme.bg }
            MText { anchors.right: parent.right; topPadding: 8; text: root.l && root.l.pool ? root.l.pool + " INDEXED" : ""; font.family: Theme.micro; color: Theme.bg }
        }
        MouseArea { anchors.fill: parent }
    }

    // tiles
    Rectangle {
        id: strip
        x: 0; y: root.by + root.bh; width: root.width; height: 180
        transform: Translate { x: (1 - root.st(2, 4)) * root.width }   // the strip follows from the right
        color: Qt.alpha(Theme.bg, 0.95)
        visible: !!root.l && !root.l.calcMode
        MouseArea { anchors.fill: parent }
        Row {
            id: tiles
            x: root.pad
            Repeater {
                model: root.l && !root.l.calcMode ? root.l.results : []
                Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.l.current
                    width: Math.min(300, (root.width - root.pad * 2) / Math.max(4, root.l.results.length + 1)); height: 180
                    color: on ? Theme.ink : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.dur(Theme.tFast) } }
                    readonly property real s: root.st(index + 4, root.l.results.length + 6)
                    opacity: s
                    transform: Translate { y: (1 - tile.s) * 40 }
                    // a bar runs under the new pick
                    Rectangle { visible: tile.on; anchors.bottom: parent.bottom; width: parent.width * root.lock; height: 5; color: Theme.main }
                    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(Theme.main, 0.25) }
                    MText { x: 20; y: 20; text: root.l.code(tile.index) + (tile.on ? " · ⏎ " + root.l.verb : ""); font.family: Theme.micro; color: tile.on ? Theme.bg : Qt.alpha(Theme.ink, 0.45) }
                    Rectangle {
                        x: 20; y: 46; width: 52; height: 52
                        color: "transparent"; border.color: tile.on ? Theme.bg : Theme.main; border.width: 2
                        IconImage { anchors { fill: parent; margins: 8 } visible: tile.modelData.kind !== "emoji" && source != ""; source: Quickshell.iconPath(tile.modelData.icon, true) }
                        MText { anchors.centerIn: parent; visible: tile.modelData.kind === "emoji"; text: tile.modelData.char || ""; font.pixelSize: 28 }
                    }
                    MText {
                        x: 20; y: 112; width: parent.width - 40
                        raw: tile.modelData.name; maxLength: 60; elide: Text.ElideRight
                        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 24
                        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14
                        font.variableAxes: ({ "wdth": 125 }); font.capitalization: Font.AllUppercase
                        color: tile.on ? Theme.bg : Theme.ink
                    }
                    MText {
                        x: 20; y: 144; width: parent.width - 40
                        raw: tile.modelData.genericName || ""; maxLength: 40; elide: Text.ElideRight
                        font.family: Theme.micro; font.capitalization: Font.AllUppercase
                        color: tile.on ? Qt.alpha(Theme.bg, 0.6) : Qt.alpha(Theme.ink, 0.35)
                    }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.l.current = tile.index; onClicked: root.l.pick(tile.index) }
                }
            }
        }
        // the trajectory runs on past the last tile to a ring
        Row {
            x: tiles.x + tiles.width + 20; anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater { model: Math.max(0, Math.floor((root.width - root.pad - tiles.x - tiles.width - 60) / 10)); Rectangle { width: 4; height: 2; color: Theme.main } }
        }
        Rectangle {
            visible: tiles.x + tiles.width + 60 < root.width - root.pad
            x: root.width - root.pad - 16; anchors.verticalCenter: parent.verticalCenter
            width: 16; height: 16; radius: 8; color: "transparent"; border.color: Theme.main; border.width: 2
        }
        MText {
            visible: !!root.l && root.l.results.length === 0
            x: root.pad; anchors.verticalCenter: parent.verticalCenter
            text: "NO MATCH // = CALC  : GLYPH  > WINDOW"; font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.6)
        }
    }
    // ticker
    Rectangle {
        x: 0; y: root.by + root.bh + (strip.visible ? strip.height : 0); width: root.width; height: 30
        color: Theme.bg
        opacity: root.st(5, 6)
        clip: true
        MText {
            id: tick
            anchors.verticalCenter: parent.verticalCenter
            text: Array(4).fill("── = CALC ── : GLYPH ── > WINDOW ── ←→ SELECT ── ⏎ " + (root.l ? root.l.verb : "") + " ── ESC ABORT ── " + (root.l && root.l.pool ? root.l.pool + " ON FILE " : "")).join("")
            font.family: Theme.micro; color: Theme.main
            NumberAnimation on x { running: Theme.motionOn && root.visible; from: 0; to: -tick.implicitWidth / 4; duration: 20000; loops: Animation.Infinite }
        }
    }
}
