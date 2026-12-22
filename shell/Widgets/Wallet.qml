import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components
import "../Services/sys.js" as SysJs

// CPU, heat, download and disk as pills joined end to end. A reading the machine lacks is left out;
// one that runs high turns to the alarm color. Click opens the dashboard.
WidgetBase {
    id: root
    show: !vertical
    readonly property color grey: Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.8))
    readonly property var parts: {
        const n = Sys.nets[0], hot = (v, lim, c) => v >= lim ? Theme.alarm : c;
        return [{ t: "CPU " + Sys.cpu + "%", c: hot(Sys.cpu, 90, Theme.main) }].concat(
            Sys.temp >= 0 ? [{ t: Sys.temp + "°", c: hot(Sys.temp, 85, Theme.accent) }] : [],
            n ? [{ t: "↓" + SysJs.human(n.rx), c: grey }] : [],
            [{ t: "RAM " + Sys.mem + "%", c: hot(Sys.mem, 90, Theme.accent) }],
            Sys.disk >= 0 ? [{ t: "DISK " + Sys.disk + "%", c: hot(Sys.disk, 90, grey) }] : []);
    }
    implicitWidth: row.implicitWidth; implicitHeight: 26
    Row {
        id: row
        Repeater {
            model: root.parts.length
            Rectangle {
                required property int index
                readonly property var p: root.parts[index] || { t: "", c: root.grey }
                readonly property int end: index === 0 ? -1 : index === root.parts.length - 1 ? 1 : 0
                width: t.implicitWidth + (end ? 28 : 22); height: 26
                color: p.c
                topLeftRadius: end < 0 ? 13 : 0; bottomLeftRadius: topLeftRadius
                topRightRadius: end > 0 ? 13 : 0; bottomRightRadius: topRightRadius
                MText { id: t; anchors.centerIn: parent; text: parent.p.t; font.family: Theme.mono; font.weight: Font.Bold; font.pixelSize: 13; color: Theme.bg }
            }
        }
    }
    Watch { target: Sys }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels && root.panels.dashboard) root.panels.dashboard.toggle() }
}
