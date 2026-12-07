import QtQuick
import qs.Widgets
import Quickshell.Networking
import qs.Theme

// Network state: wired, Wi-Fi with signal, or offline. Click opens the dashboard (Wi-Fi list there).
ChipW {
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi && d.connected) || null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) || null
    readonly property var net: wifi ? wifi.networks.values.find(n => n.connected) : null
    tone: wifi || wired ? Theme.main : Theme.alarm
    label: wired ? "NET // WIRE" : wifi ? "NET // " + (net ? Math.round(net.signalStrength * 100) + "%" : "WIFI") : "NET // DOWN"
    brief: wired || wifi ? "NET" : "OFF"
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
}
