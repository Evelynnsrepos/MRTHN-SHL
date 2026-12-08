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
    implicitWidth: vertical ? col.implicitWidth : row.implicitWidth
    implicitHeight: vertical ? col.implicitHeight : row.implicitHeight
    SystemClock { id: clk; precision: root.secs ? SystemClock.Seconds : SystemClock.Minutes }
    Row {
        id: row
        visible: !root.vertical
        spacing: 8
        ScrambleText {
            id: yr
            visible: root.prefix !== ""
            target: root.prefix ? Qt.formatDateTime(clk.date, root.prefix) : ""
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 16
            color: Theme.ink
        }
        Roll { value: Qt.formatDateTime(clk.date, root.secs ? "hh:mm:ss" : "hh:mm"); family: Theme.headline; weight: Font.Black; pixelSize: 16; color: Theme.ink }
    }
    Column {
        id: col
        visible: root.vertical
        Roll { value: Qt.formatDateTime(clk.date, "hh"); family: Theme.headline; weight: Font.Black; pixelSize: 16; color: Theme.ink }
        Roll { value: Qt.formatDateTime(clk.date, "mm"); family: Theme.headline; weight: Font.Black; pixelSize: 16; color: Theme.main }
    }
    Connections { target: root.frame; function onPerfTick() { yr.play(); } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels && root.panels.dashboard) root.panels.dashboard.toggle() }
}
