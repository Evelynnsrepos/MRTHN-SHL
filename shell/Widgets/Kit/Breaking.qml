import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/sys.js" as SysJs
import qs.Effects

// Floods orange when something needs you: a critical message, a full disk, too much heat. A quiet
// line while all is well. Click opens the history.
KitBase {
    id: root
    readonly property var urgent: Notifs.unread ? Notifs.history.find(e => e.urgency === 2) : null
    readonly property var alert: urgent ? [urgent.summary, urgent.app + " /// " + (urgent.body || urgent.summary)]
        : Sys.disk >= 90 ? ["Disk full", SysJs.gb(Sys.diskSize - Sys.diskUsed) + " left on /"]
        : Sys.temp >= 90 ? ["Too hot", "Processor at " + Sys.temp + "°"]
        : Sys.mem >= 95 ? ["Out of memory", SysJs.gb(Sys.memory.total - Sys.memory.used) + " left"] : null
    readonly property color hot: opts.tone ? tone : "#FF5A1F"
    art: Qt.size(460, alert ? 112 : 34); clickable: true
    Watch { target: Sys }
    Rectangle {
        visible: !!root.alert; width: 460; height: 112; color: root.hot; clip: true
        Marquee { width: 460; height: 84; text: root.alert ? root.alert[0].toUpperCase().slice(0, 60) : ""; twin: "緊急"; size: 58; speed: 90; color: "black" }
        Rectangle { y: 84; width: 460; height: 28; color: "black"; clip: true; Marquee { anchors.fill: parent; text: root.alert ? root.alert[1].toUpperCase().slice(0, 200) : ""; size: 13; speed: 50; color: root.hot } }
    }
    Rectangle { visible: !root.alert; width: 460; height: 34; color: "transparent"; border.color: Qt.alpha(root.paper, 0.35); Micro { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "ALL CLEAR /// DISK " + Math.max(0, Sys.disk) + "% · MEM " + Sys.mem + "%" + (Sys.temp >= 0 ? " · " + Sys.temp + "°" : ""); font.pixelSize: 13; color: Qt.alpha(root.paper, 0.65) } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels) root.panels.history.toggle() }
}
