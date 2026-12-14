import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/sys.js" as SysJs

// The slim line: live readings as small text with a CPU trace, for a thin bottom edge.
// "CPU 12% ⌇  GPU 34% 61°  NET 4.2M  VOL 64  MIC OFF". Option: items (comma list of
// cpu,gpu,mem,net,vol,mic; default all but mem). Click opens the dashboard.
WidgetBase {
    id: root
    show: !vertical
    readonly property var items: String(opt("items", "cpu,gpu,net,vol,mic")).split(",")
    readonly property var n: Sys.nets[0] || null
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--

    component Pair: Row {
        property string k
        property string v
        property color tone: Theme.ink
        spacing: 5
        MText { text: parent.k; font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.45) }
        MText { text: parent.v; font.family: Theme.micro; font.pixelSize: 11; color: parent.tone }
    }
    Row {
        id: row
        spacing: 22
        Row {
            visible: root.items.includes("cpu")
            spacing: 6
            Pair { k: "CPU"; v: Sys.cpu + "%"; tone: Sys.cpu >= 90 ? Theme.alarm : Theme.ink }
            Spark { width: 56; height: 11; anchors.verticalCenter: parent.verticalCenter; values: Sys.cpuHist.slice(-30); color: Theme.main; lineWidth: 1 }
        }
        Pair { visible: root.items.includes("gpu") && Sys.gpu >= 0; k: "GPU"; v: Sys.gpu + "%" + (Sys.temp >= 0 ? " · " + Sys.temp + "°" : "") }
        Pair { visible: root.items.includes("mem"); k: "MEM"; v: Sys.mem + "%" }
        Pair { visible: root.items.includes("net"); k: "NET"; v: root.n ? SysJs.human(root.n.rx) + "/s" : "—" }
        Pair { visible: root.items.includes("vol"); k: "VOL"; v: Audio.muted ? "MUTE" : String(Math.round(Audio.volume * 100)); tone: Audio.muted ? Theme.alarm : Theme.ink }
        Pair { visible: root.items.includes("mic"); k: "MIC"; v: Audio.micMuted ? "OFF" : "ON"; tone: Audio.micMuted ? Qt.alpha(Theme.ink, 0.6) : Theme.main }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels && root.panels.dashboard) root.panels.dashboard.toggle() }
}
