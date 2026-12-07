import QtQuick
import qs.Widgets
import qs.Services
import "../Services/sys.js" as SysJs

// The busiest network interface and its speed: "WLAN0 ↓4.2M ↑210K".
ChipW {
    readonly property var n: Sys.nets[0] || null
    label: n ? n.name.toUpperCase().slice(0, 10) + " ↓" + SysJs.human(n.rx) + " ↑" + SysJs.human(n.tx) : "NO LINK"
    brief: n ? SysJs.human(n.rx) : "--"
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
}
