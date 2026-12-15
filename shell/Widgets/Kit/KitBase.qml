import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Components

// A field-kit card: micro title top left, note top right, the drawing below. The same card is used
// in the sidebar (fills its width) and on the desktop layer (option size scales it).
Item {
    id: root
    property var host
    readonly property var opts: host ? host.opts : ({})
    readonly property var frame: host ? host.frame : null
    readonly property var panels: frame ? frame.panels : null
    property string title: ""
    property string note: ""
    property bool framed: !host || !host.desktop     // desktop widgets float bare on the wallpaper
    readonly property string card: framed ? (host && host.card ? host.card : "box") : "bare"
    property int bodyHeight: 200
    default property alias body: bodyItem.data
    readonly property alias bodyItem: bodyItem
    function opt(key, fallback) { return opts && opts[key] !== undefined ? opts[key] : fallback; }

    implicitWidth: host && host.cardWidth > 0 ? host.cardWidth : 380
    implicitHeight: bodyHeight + (title ? 30 : 8)

    // card looks: box (framed), ticks (L corners, a rule under the title), plate (solid, a heavy
    // rule, two corners cut), bare (nothing)
    Rectangle {
        anchors.fill: parent
        visible: root.card !== "bare"
        color: Qt.alpha(Theme.bg, root.card === "plate" ? 1 : root.card === "ticks" ? 0.45 : 0.85)
        border.color: root.card === "box" ? Qt.alpha(Theme.ink, 0.12) : "transparent"
        clip: root.card === "plate"
        Repeater {
            model: root.card === "plate" ? [[root.width, 0], [0, root.height]] : []
            Rectangle { required property var modelData; x: modelData[0] - 9; y: modelData[1] - 9; width: 18; height: 18; rotation: 45; color: Theme.main; antialiasing: true }
        }
    }
    Repeater {
        model: root.card === "ticks" ? [[0, 0, 14, 2], [0, 0, 2, 14], [root.width - 14, root.height - 2, 14, 2], [root.width - 2, root.height - 14, 2, 14]] : []
        Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: Theme.main }
    }
    Rectangle {
        visible: (root.card === "ticks" || root.card === "plate") && root.title !== ""
        x: 12; y: 24; width: root.width - 24; height: root.card === "plate" ? 2 : 1
        color: root.card === "plate" ? Theme.main : Qt.alpha(Theme.main, 0.4)
    }
    MText {
        visible: root.title !== ""
        x: 12; y: 9
        text: root.title
        font.family: Theme.micro; font.pixelSize: 10
        color: Theme.main
    }
    MText {
        visible: root.note !== ""
        anchors { right: parent.right; rightMargin: 12 }
        y: 9
        raw: root.note
        maxLength: 40
        font.family: Theme.micro; font.pixelSize: 10
        color: Qt.alpha(Theme.ink, 0.45)
    }
    Item {
        id: bodyItem
        x: 12; y: root.title ? 26 : 4
        width: root.width - 24
        height: root.bodyHeight
    }
}
