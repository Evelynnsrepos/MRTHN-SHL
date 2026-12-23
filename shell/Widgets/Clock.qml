import QtQuick
import qs.Widgets
import Quickshell
import qs.Theme
import qs.Effects

// "YR 2026 21:14" with rolling digits. Options: format (Qt date format for the prefix, "" hides it),
// seconds (bool). On a vertical edge: hours over minutes. Click opens the dashboard (calendar).
WidgetBase {
    id: root
    readonly property string prefix: opt("format", "'YR' yyyy")
    readonly property bool secs: opt("seconds", false)
    // bar looks: plate puts it on an accent plate, console and ruler set it big
    readonly property bool plate: look === "plate" && !vertical
    readonly property int px: look === "console" ? 32 : look === "ruler" ? 24
        : look === "notch" || look === "cable" ? (host && host.slot === "center" ? thick + 8 : 16)
        : look === "vault" || look === "lean" || look === "shingle" || look === "stairs" ? 28 : look === "breaking" || look === "type" || look === "pixel" || look === "tabs" ? 22 : plate ? Math.round(thick * 0.62) : 16
    implicitWidth: vertical ? col.implicitWidth : row.implicitWidth + (plate ? 32 : 0)
    implicitHeight: vertical ? col.implicitHeight : plate ? thick : row.implicitHeight
    Rectangle { visible: root.plate; anchors.fill: parent; color: root.opts && root.opts.tone ? root.main : Theme.accent }
    SystemClock { id: clk; precision: root.secs ? SystemClock.Seconds : SystemClock.Minutes }
    Row {
        id: row
        visible: !root.vertical
        x: root.plate ? 16 : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        ScrambleText {
            id: yr
            visible: root.prefix !== ""
            target: root.prefix ? Qt.formatDateTime(clk.date, root.prefix) : ""
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 16
            color: root.plate ? Theme.bg : root.light
        }
        Roll { value: Qt.formatDateTime(clk.date, root.secs ? "hh:mm:ss" : "hh:mm"); family: Theme.headline; weight: Font.Black; pixelSize: root.px; color: root.plate ? Theme.bg : root.look === "console" ? Theme.accent : root.light }
    }
    Column {
        id: col
        visible: root.vertical
        Roll { value: Qt.formatDateTime(clk.date, "hh"); family: Theme.headline; weight: Font.Black; pixelSize: 16; color: root.light }
        Roll { value: Qt.formatDateTime(clk.date, "mm"); family: Theme.headline; weight: Font.Black; pixelSize: 16; color: root.main }
    }
    Connections { target: root.frame; function onPerfTick() { yr.play(); } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels && root.panels.dashboard) root.panels.dashboard.toggle() }
}
