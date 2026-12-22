import QtQuick
import qs.Widgets
import Quickshell
import qs.Theme
import qs.Services
import qs.Components
import "../Services/calendar.js" as CalJs
import "../Services/heading.js" as HeadJs

// The day as a compass tape: hours slide past the bracketed time, a mark sits where your next event
// is, and its countdown (or the workspace name) hangs below. Options: width (px, default 560), span (hours, default 8).
WidgetBase {
    id: root
    show: !vertical
    readonly property int w: opt("width", 560)
    readonly property real span: Math.max(2, opt("span", 8))
    readonly property bool tall: thick >= 40
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property real now: clk.date.getTime()
    readonly property var next: CalJs.next(Calendar.events, now)
    readonly property real eventX: next ? HeadJs.at(next.event.start, now, w, span) : -1
    implicitWidth: w; implicitHeight: tall ? 40 : 22
    Component.onCompleted: if (Config.calendar) Calendar.refreshIfStale()
    Repeater {
        model: HeadJs.marks(root.now, root.w, root.span, mid.implicitWidth / 2 + 14)
        MText {
            required property var modelData
            x: modelData.x - implicitWidth / 2; y: 3
            text: modelData.text || "·"
            font.family: Theme.micro; font.pixelSize: 14
            opacity: Math.max(0, 1 - Math.pow(Math.abs(modelData.x / root.w * 2 - 1), 2))
        }
    }
    MText { id: mid; x: (root.w - implicitWidth) / 2; y: -1; text: "[ " + Qt.formatDateTime(clk.date, "ddd hh:mm").toUpperCase() + " ]"; font.family: Theme.micro; font.pixelSize: 19 }
    MText {
        visible: root.tall
        x: (root.w - width) / 2; y: 24
        width: Math.min(implicitWidth, root.w)
        raw: root.next ? root.next.event.summary.toUpperCase() + " · " + root.next.label : root.frame ? root.frame.wsName.toUpperCase() : ""
        maxLength: 60
        font.family: Theme.micro; font.pixelSize: 13; color: Theme.main
    }
    Rectangle { visible: root.eventX >= 0; x: root.eventX - 4; y: 20; width: 8; height: 8; rotation: 45; color: Theme.accent }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels && root.panels.dashboard) root.panels.dashboard.toggle() }
}
