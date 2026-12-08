import QtQuick
import qs.Widgets
import Quickshell.Bluetooth
import qs.Theme

// Bluetooth: off / on / number of connected devices. Click toggles the adapter, right click opens LINKS. Hidden without an adapter.
ChipW {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int linked: adapter ? adapter.devices.values.filter(d => d.connected).length : 0
    show: !!adapter
    selected: linked > 0
    label: !adapter || !adapter.enabled ? "BT OFF" : linked ? "BT " + String(linked).padStart(2, "0") : "BT ON"
    brief: "BT"
    tone: adapter && adapter.enabled ? Theme.main : Qt.alpha(Theme.ink, 0.5)
    onClicked: if (adapter) adapter.enabled = !adapter.enabled
    onSecondary: if (panels && panels.links) panels.links.toggle()
}
