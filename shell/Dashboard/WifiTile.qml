import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.Theme
import qs.Components

// Wi-Fi: the networks in range (linked first, then known, then strongest), click to link or unlink.
// A new secured network asks for its key in place; the key lives in `dash` and is never drawn.
Tile {
    id: root
    required property var dash
    property int rows: 5
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) || null
    readonly property var list: wifi ? wifi.networks.values.slice()
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, rows) : []
    title: "Wi-Fi"
    note: !wifi ? "No adapter" : !Networking.wifiEnabled ? "Off" : list.some(n => n.connected) ? "Connected" : "Not linked"

    Row {
        spacing: 6
        Chip { visible: !!root.wifi; label: Networking.wifiEnabled ? "WI-FI ON" : "WI-FI OFF"; selected: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
        Chip { visible: !!root.wired; label: root.wired && root.wired.connected ? "WIRED LINKED" : "WIRED OFF"; selected: !!root.wired && root.wired.connected; tone: Theme.main }
    }
    // key prompt replaces the list while it is open
    Rectangle {
        visible: !!root.dash.keyTarget
        Layout.fillWidth: true
        implicitHeight: keyCol.implicitHeight + 20
        color: Qt.alpha(Theme.main, 0.08); border.color: Theme.main
        Column {
            id: keyCol
            x: 10; y: 10; width: parent.width - 20; spacing: 6
            MText { width: parent.width; raw: root.dash.keyTarget ? "Key for " + root.dash.keyTarget.name : ""; maxLength: 60; color: Theme.main }
            MText { visible: !root.dash.key; text: "Type the network key."; color: Qt.alpha(Theme.ink, 0.5) }
            Row {      // typed key as solid squares, never as text
                visible: !!root.dash.key; height: 14; spacing: 3
                Repeater { model: Math.min(root.dash.key.length, 24); Rectangle { width: 9; height: 9; y: 2; color: Theme.ink } }
            }
            MText { visible: !!root.dash.keyError; width: parent.width; wrapMode: Text.Wrap; raw: root.dash.keyError; maxLength: 120; color: Theme.alarm }
            MText { width: parent.width; text: "ENTER LINK · ESC CANCEL"; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.5) }
        }
    }
    Repeater {
        model: root.dash.keyTarget ? [] : root.list
        Rectangle {
            id: net
            required property var modelData
            readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
            Layout.fillWidth: true; implicitHeight: 30
            color: modelData.connected ? Theme.main : "transparent"
            border.color: Qt.alpha(Theme.main, 0.35)
            Row {      // signal as four stepped bars
                id: bars
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2; height: 14
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        width: 4; height: 5 + index * 3; anchors.bottom: parent.bottom
                        color: net.modelData.signalStrength > index * 0.25 ? (net.modelData.connected ? Theme.bg : Theme.main) : Qt.alpha(Theme.ink, 0.2)
                    }
                }
            }
            MText {
                anchors { left: bars.right; leftMargin: 10; right: tag.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                raw: net.modelData.name; maxLength: 48
                font.weight: net.modelData.connected ? Font.Bold : Font.Normal
                color: net.modelData.connected ? Theme.bg : Theme.ink
            }
            MText {
                id: tag
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: net.modelData.connected ? "LINKED" : net.modelData.stateChanging ? "LINKING" : net.modelData.known ? "SAVED" : net.secured ? "LOCKED" : "OPEN"
                font.family: Theme.micro; font.pixelSize: 10
                color: net.modelData.connected ? Theme.bg : Qt.alpha(Theme.ink, 0.55)
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.dash.pickNetwork(net.modelData) }
            Connections {
                target: net.modelData
                function onConnectionFailed(reason) {
                    if (!net.modelData.known) root.dash.askKey(net.modelData);   // wrong key: ask again
                    root.dash.keyError = "Link failed: " + ConnectionFailReason.toString(reason);
                }
            }
        }
    }
}
