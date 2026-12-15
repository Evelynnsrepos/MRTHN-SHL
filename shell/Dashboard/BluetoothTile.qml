import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.Theme
import qs.Components

// Bluetooth: the switch and the paired devices with their battery, click to link or unlink.
Tile {
    id: root
    property int rows: 4
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values.filter(d => d.paired || d.connected)
        .sort((a, b) => b.connected - a.connected) : []
    title: "Bluetooth"
    note: !adapter ? "No adapter" : !adapter.enabled ? "Off" : devices.filter(d => d.connected).length + " linked"

    Chip { visible: !!root.adapter; label: root.adapter && root.adapter.enabled ? "BLUETOOTH ON" : "BLUETOOTH OFF"; selected: !!root.adapter && root.adapter.enabled; onClicked: root.adapter.enabled = !root.adapter.enabled }
    Repeater {
        model: root.devices.slice(0, root.rows)
        Rectangle {
            required property var modelData
            Layout.fillWidth: true; implicitHeight: 30
            color: modelData.connected ? Theme.main : "transparent"
            border.color: Qt.alpha(Theme.main, 0.35)
            MText {
                anchors { left: parent.left; leftMargin: 10; right: info.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                raw: parent.modelData.name || parent.modelData.address; maxLength: 48
                font.weight: parent.modelData.connected ? Font.Bold : Font.Normal
                color: parent.modelData.connected ? Theme.bg : Theme.ink
            }
            MText {
                id: info
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: (parent.modelData.connected ? "LINKED" : "KNOWN · CONNECT ►") + (parent.modelData.batteryAvailable ? " · " + Math.round(parent.modelData.battery * 100) + "%" : "")
                font.family: Theme.micro; font.pixelSize: 10
                color: parent.modelData.connected ? Theme.bg : Qt.alpha(Theme.ink, 0.55)
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.connected ? parent.modelData.disconnect() : parent.modelData.connect() }
        }
    }
    MText { visible: !!root.adapter && root.devices.length === 0; text: "No paired devices."; color: Qt.alpha(Theme.ink, 0.5) }
}
