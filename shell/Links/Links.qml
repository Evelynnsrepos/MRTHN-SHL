import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// LINKS: Bluetooth (scan, pair, connect, trust, forget) and VPN tunnels. Opens with Mod+F5,
// `links`, or a right click on the Bluetooth chip. Scanning stops on its own after the scan time.
Console {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var cfg: Config.fileConfig.bluetooth
    readonly property var devices: adapter ? adapter.devices.values
        .filter(d => cfg.showUnnamed || d.paired || (d.deviceName && d.deviceName !== d.address.replace(/:/g, "-")))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || String(a.name).localeCompare(String(b.name))) : []
    word: "LINKS"
    heading: "LINKS // BLUETOOTH + TUNNELS"
    code: adapter ? (adapter.enabled ? "BT ON // " + devices.filter(d => d.connected).length + " LINKED" : "BT OFF") : "NO ADAPTER"
    panelWidth: 560
    onOpenChanged: {
        Vpn.watchers += open ? 1 : -1;
        if (!open && adapter && adapter.discovering) adapter.discovering = false;
    }
    function scan() {
        if (!adapter) return;
        if (!adapter.enabled) adapter.enabled = true;
        adapter.discovering = !adapter.discovering;
        if (adapter.discovering) scanStop.restart();
    }
    Timer { id: scanStop; interval: root.cfg.scanSeconds * 1000; onTriggered: if (root.adapter) root.adapter.discovering = false }
    onKeyPressed: e => { if (e.key === Qt.Key_S) { scan(); e.accepted = true; } }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Chip { visible: !!root.adapter; label: root.adapter && root.adapter.enabled ? "BT ON" : "BT OFF"; selected: !!root.adapter && root.adapter.enabled; onClicked: root.adapter.enabled = !root.adapter.enabled }
                Chip { visible: !!root.adapter; label: root.adapter && root.adapter.discovering ? "SCANNING…" : "SCAN [S]"; selected: !!root.adapter && root.adapter.discovering; tone: Theme.accent; onClicked: root.scan() }
                Item { Layout.fillWidth: true }
                // a sweep line while scanning
                Rectangle {
                    id: sweep
                    visible: !!root.adapter && root.adapter.discovering
                    implicitWidth: 90; implicitHeight: 3; color: Qt.alpha(Theme.accent, 0.25)
                    Rectangle {
                        width: 18; height: parent.height; color: Theme.accent
                        SequentialAnimation on x { running: sweep.visible; loops: Animation.Infinite; NumberAnimation { from: 0; to: 72; duration: 700 } NumberAnimation { from: 72; to: 0; duration: 700 } }
                    }
                }
            }
            MText { visible: !root.adapter; text: "NO BLUETOOTH ADAPTER // IS BLUEZ RUNNING?"; font.family: Theme.micro; color: Theme.alarm }

            Repeater {
                model: root.devices
                Rectangle {
                    id: dev
                    required property var modelData
                    required property int index
                    readonly property var d: modelData
                    readonly property string stateWord: d.pairing ? "PAIRING" : d.state === BluetoothDeviceState.Connecting ? "LINKING"
                        : d.state === BluetoothDeviceState.Disconnecting ? "UNLINKING" : d.connected ? "LINKED" : d.paired ? "KNOWN" : "IN RANGE"
                    Layout.fillWidth: true
                    implicitHeight: 54
                    color: d.connected ? Qt.alpha(Theme.main, 0.14) : "transparent"
                    border.color: d.connected ? Theme.main : Qt.alpha(Theme.main, 0.25)
                    Rectangle { visible: dev.d.connected; width: 4; height: parent.height; color: Theme.main }
                    MText { x: 10; y: 6; text: "B-" + String(dev.index + 1).padStart(2, "0") + " // " + dev.stateWord + (dev.d.batteryAvailable ? " // CELL " + Math.round(dev.d.battery * 100) + "%" : ""); font.family: Theme.micro; font.pixelSize: 10; color: dev.d.connected ? Theme.main : Theme.accent }
                    MText { x: 10; y: 24; width: parent.width - 20; raw: (dev.d.name || dev.d.address || "").toUpperCase(); maxLength: 60; font.family: Theme.micro; color: Theme.ink }
                    Row {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Chip { visible: !dev.d.paired && !dev.d.pairing; label: "PAIR"; tone: Theme.accent; onClicked: { dev.d.trusted = true; dev.d.pair(); } }
                        Chip { visible: dev.d.pairing; label: "CANCEL"; onClicked: dev.d.cancelPair() }
                        Chip { visible: dev.d.paired; label: dev.d.connected ? "UNLINK" : "LINK"; selected: dev.d.connected; onClicked: dev.d.connected ? dev.d.disconnect() : dev.d.connect() }
                        Chip { visible: dev.d.paired; label: dev.d.trusted ? "TRUSTED" : "TRUST"; selected: dev.d.trusted; onClicked: dev.d.trusted = !dev.d.trusted }
                        Chip { visible: dev.d.paired; label: "FORGET"; tone: Theme.alarm; onClicked: dev.d.forget() }
                    }
                }
            }
            MText {
                visible: !!root.adapter && root.devices.length === 0
                text: root.adapter && root.adapter.discovering ? "LISTENING // PUT THE DEVICE IN PAIRING MODE" : "NOTHING KNOWN // PRESS S TO SCAN"
                font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5)
            }

            Item { Layout.preferredHeight: 10 }
            MText { text: "TUNNELS // VPN + WIREGUARD"; font.family: Theme.micro; color: Theme.accent }
            Repeater {
                model: Vpn.list
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 32
                    color: modelData.active ? Theme.main : "transparent"
                    border.color: Qt.alpha(Theme.main, 0.5)
                    MText { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 120; raw: parent.modelData.name.toUpperCase() + " // " + parent.modelData.type.toUpperCase(); maxLength: 60; font.family: Theme.micro; color: parent.modelData.active ? Theme.bg : Theme.ink }
                    MText { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: Vpn.busy === parent.modelData.name ? "…" : parent.modelData.active ? "SEALED" : "OPEN"; font.family: Theme.micro; color: parent.modelData.active ? Theme.bg : Theme.main }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Vpn.toggle(parent.modelData.name) }
                }
            }
            MText {
                visible: Vpn.list.length === 0
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: Vpn.available ? "NO TUNNELS // ADD A VPN OR WIREGUARD CONNECTION IN NETWORKMANAGER" : "NMCLI NOT FOUND"
                font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5)
            }
        }
    }
}
