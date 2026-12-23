import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/sys.js" as SysJs

// Memory as a segmented shield bar over a thin white processor bar, heat beside it, all turned
// away at the right like a helmet display. Click: the dashboard.
KitBase {
    id: root
    art: Qt.size(440, 104); lean: opt("lean", 22); clickable: true
    Watch { target: Sys }
    Rectangle { width: 330; height: 2; color: Qt.alpha(Theme.ink, 0.4) }
    Seg { y: 8; width: 330; height: 30; parts: 6; value: Sys.mem / 100; color: Sys.mem >= 90 ? Theme.alarm : root.tone }
    Micro { x: 8; y: 14; text: "MEM " + SysJs.gb(Sys.memory.used); color: Theme.ink; font.pixelSize: 15; style: Text.Outline; styleColor: Theme.bg }
    Rectangle {
        y: 42; width: 330; height: 14; color: Qt.alpha(Theme.ink, 0.13)
        Rectangle { width: parent.width * Sys.cpu / 100; height: 14; color: Theme.ink; Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tSlow) } } }
    }
    Rectangle {
        x: 340; y: 4; width: 98; height: 52; color: Qt.alpha(Theme.bg, 0.65)
        Rectangle { y: 50; width: parent.width; height: 2; color: Sys.temp >= 85 ? Theme.alarm : Theme.accent }
        Icon { x: 10; y: 14; name: Sys.temp >= 0 ? "temp" : "bolt" }
        Micro { x: 44; y: 14; text: Sys.temp >= 0 ? Sys.temp + "°" : Sys.load.toFixed(1); font.pixelSize: 20 }
    }
    Tag { y: 67; text: "C" + Sys.cores.length; color: Theme.accent }
    Micro { x: 44; y: 68; text: "CPU " + Sys.cpu + "%" + (Sys.gpu >= 0 ? " · GPU " + Sys.gpu + "%" : "") + " · UP " + Sys.uptime + "H"; font.pixelSize: 15 }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels) root.panels.dashboard.toggle() }
}
