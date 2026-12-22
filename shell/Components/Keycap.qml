import QtQuick
import qs.Theme

// A key, as it looks on a button hint.
Rectangle {
    property alias text: t.text
    property color ink: Theme.ink
    signal clicked()
    implicitWidth: Math.max(20, t.implicitWidth + 9); implicitHeight: 20; radius: 3
    color: ma.containsMouse ? ink : "transparent"; border.color: ink; border.width: 1.5
    MText { id: t; anchors.centerIn: parent; font.weight: Font.Bold; font.pixelSize: 12; color: ma.containsMouse ? Theme.bg : parent.ink }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
}
