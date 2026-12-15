import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.Theme
import qs.Components

// TICKET: a paper manifest down the left side, printed in black: a sideways outline word, the
// query as the ticket's heading, results as stubs between rules, the pick inverted, a barcode
// drawn from the query, a red stamp, perforations on the tear edge.
Item {
    id: root
    property var l
    readonly property color paper: Theme.palette.paper
    readonly property color ink: "#0A0A0A"
    readonly property real tx: 40
    readonly property real ty: (l ? l.topClear : 0) + 20
    readonly property real tw: Math.min(520, width * 0.4)
    readonly property real th: Math.min(780, height - ty - 40)
    // motion from the launcher: intro 0→1 as it opens, st(i, n) staggers part i of n on it, lock 0→1 after each pick change
    readonly property real intro: l ? l.intro : 1
    readonly property real lock: l ? l.lock : 1
    function st(i, n) { return l ? l.stage(i, n) : 1; }

    Rectangle {
        id: sheet
        x: root.tx; y: root.ty; width: root.tw; height: root.th * root.intro      // the ticket prints out downwards
        color: root.paper
        clip: true
        // tear edge
        Column {
            x: parent.width - 9; y: 6
            spacing: 12
            Repeater { model: Math.max(0, Math.floor(sheet.height / 24)); Rectangle { width: 12; height: 12; radius: 6; color: Theme.bg } }
        }
        // sideways word in outline
        MText {
            x: 6; y: parent.height - 18
            rotation: -90; transformOrigin: Item.TopLeft
            text: root.l && root.l.calcMode ? "COMPUTE" : root.l && root.l.mode === "windows" ? "WINDOWS" : "RUNNER"
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 112
            font.variableAxes: ({ "wdth": 125 })
            color: "transparent"; style: Text.Outline; styleColor: root.ink
        }

        Column {
            x: 132; y: 30
            width: parent.width - 132 - 34
            spacing: 0
            MText { text: "MANIFEST // NO. " + String(1000 + (root.l ? root.l.pool : 0)).slice(-4) + "-" + (root.l && root.l.query ? root.l.query.slice(0, 2).toUpperCase() : "00") + "   " + Qt.formatTime(new Date(), "HH:mm"); font.family: Theme.micro; color: root.ink }
            Row {
                spacing: 6; height: 92
                MText {
                    id: q
                    raw: root.l && root.l.query ? root.l.query.toUpperCase() : ""
                    maxLength: 16; width: Math.min(implicitWidth, sheet.width - 220); elide: Text.ElideLeft
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 80
                    font.variableAxes: ({ "wdth": 125 }); color: root.ink
                }
                Rectangle { width: 32; height: 66; y: 12; color: root.ink }
            }
            Row {
                spacing: 6; height: 30
                MText { text: (root.l ? root.l.results.length : 0) + " MATCH ── " + (root.l && root.l.pool ? root.l.pool + " ON FILE ── " : ""); font.family: Theme.micro; color: root.ink }
                MText { raw: root.l ? root.l.modeTwin : ""; maxLength: 4; font.family: Theme.kanji; font.weight: Font.Black; font.pixelSize: 13; color: root.ink }
            }
            // calculator
            Rectangle {
                visible: !!root.l && root.l.calcMode
                width: parent.width; height: 96; color: root.ink
                MText { x: 14; y: 10; text: "= RESULT // ENTER COPIES"; font.family: Theme.micro; color: Theme.main }
                MText { x: 14; y: 28; raw: root.l ? root.l.calcResult || "—" : ""; maxLength: 30; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 52; color: root.paper }
            }
            // stubs
            Repeater {
                model: root.l && !root.l.calcMode ? root.l.results : []
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.l.current
                    x: on ? -14 : 0
                    width: parent.width + (on ? 28 : 0); height: on ? 84 : 62
                    color: on ? root.ink : "transparent"
                    Behavior on height { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
                    Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tFast); easing.type: Easing.OutCubic } }
                    // a punch mark slides across the new pick
                    Rectangle { visible: row.on; x: parent.width * root.lock - width; width: 18; height: parent.height; color: Theme.main; opacity: 1 - root.lock }
                    Rectangle { visible: !row.on; width: parent.width; height: 1; color: root.ink }
                    Rectangle {
                        id: ico
                        x: row.on ? 14 : 0; anchors.verticalCenter: parent.verticalCenter
                        width: row.on ? 54 : 38; height: width
                        color: "transparent"; border.color: row.on ? Theme.main : root.ink; border.width: 2
                        IconImage { anchors { fill: parent; margins: 6 } visible: row.modelData.kind !== "emoji" && source != ""; source: Quickshell.iconPath(row.modelData.icon, true) }
                        MText { anchors.centerIn: parent; visible: row.modelData.kind === "emoji"; text: row.modelData.char || ""; font.pixelSize: 22 }
                    }
                    Column {
                        anchors { left: ico.right; leftMargin: 14; right: stub.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        MText { visible: row.on; raw: root.l.code(row.index) + (row.modelData.genericName ? " · " + row.modelData.genericName : ""); maxLength: 50; width: parent.width; elide: Text.ElideRight; font.family: Theme.micro; font.capitalization: Font.AllUppercase; color: Theme.main }
                        MText {
                            raw: row.modelData.name; maxLength: 60; width: parent.width; elide: Text.ElideRight
                            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: row.on ? 34 : 22
                            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 15
                            font.variableAxes: ({ "wdth": 125 }); font.capitalization: Font.AllUppercase
                            color: row.on ? root.paper : root.ink
                        }
                    }
                    MText {
                        id: stub
                        anchors { right: parent.right; rightMargin: row.on ? 14 : 0; verticalCenter: parent.verticalCenter }
                        horizontalAlignment: Text.AlignRight
                        text: row.on ? "⏎\n" + (root.l.verb === "DEPLOY" ? "BOARD" : root.l.verb) : root.l.code(row.index)
                        font.family: Theme.micro; color: row.on ? Theme.main : root.ink
                    }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.l.current = row.index; onClicked: root.l.pick(row.index) }
                }
            }
            Rectangle { width: parent.width; height: 1; color: root.ink }
            MText { visible: !!root.l && !root.l.calcMode && root.l.results.length === 0; topPadding: 12; text: "NO MATCH // = CALC : GLYPH > WINDOW"; font.family: Theme.micro; color: root.ink }
            Item { width: 1; height: 30 }
            // barcode from the query: the same text prints the same bars
            Row {
                height: 40; width: parent.width; clip: true
                Repeater {
                    model: 150
                    Rectangle {
                        required property int index
                        readonly property int code: ((root.l ? root.l.query : "") + "MRTHN").charCodeAt(index % ((root.l ? root.l.query.length : 0) + 5)) * (index + 7)
                        width: 1 + code % 3; height: 40
                        color: (code >> 2) % 3 === 0 ? "transparent" : root.ink
                    }
                }
            }
            Item {
                width: parent.width; height: 24
                MText { y: 8; text: "= CALC  : GLYPH  > WINDOW"; font.family: Theme.micro; color: root.ink }
                MText { y: 8; anchors.right: parent.right; text: "VALID 1 RIDE"; font.family: Theme.micro; color: root.ink }
            }
        }
        // stamp
        Rectangle {
            readonly property real slam: Math.max(0, Math.min(1, (root.intro - 0.75) / 0.25))   // stamped on last
            x: parent.width - width - 40; y: 62
            opacity: slam; scale: 1 + (1 - slam) * 1.8
            rotation: 8
            width: stamp.implicitWidth + 20; height: stamp.implicitHeight + 8
            color: "transparent"; border.color: Theme.palette.red; border.width: 3
            MText { id: stamp; anchors.centerIn: parent; text: root.l && root.l.calcMode ? "COMPUTED" : "ISSUED"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 22; color: Theme.palette.red }
        }
        MouseArea { anchors.fill: parent; z: -1 }                      // clicks on the paper stay on it
    }
}
