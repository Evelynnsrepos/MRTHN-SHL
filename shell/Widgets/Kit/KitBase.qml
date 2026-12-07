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
    property int bodyHeight: 200
    default property alias body: bodyItem.data
    readonly property alias bodyItem: bodyItem
    function opt(key, fallback) { return opts && opts[key] !== undefined ? opts[key] : fallback; }

    implicitWidth: host && host.cardWidth > 0 ? host.cardWidth : 380
    implicitHeight: bodyHeight + (title ? 30 : 8)

    Rectangle {
        anchors.fill: parent
        visible: root.framed
        color: Qt.alpha(Theme.bg, 0.85)
        border.color: Qt.alpha(Theme.ink, 0.12)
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
