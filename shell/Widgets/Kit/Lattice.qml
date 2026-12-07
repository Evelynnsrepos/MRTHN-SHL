import QtQuick
import qs.Widgets.Kit
import Quickshell
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/calendar.js" as CalJs

// LATTICE // CALENDAR: the month as plus marks; days with events get a tick, today is a filled square
// with a leader line running to the next event. Events need "calendar": true in the config.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Hours }
    readonly property var d: clk.date
    readonly property int first: (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7     // monday first
    readonly property int days: new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
    readonly property var busy: CalJs.busyDays(Calendar.events, d.getFullYear(), d.getMonth())
    readonly property var next: CalJs.upcoming(Calendar.events, Date.now(), 1)[0] || null
    readonly property real cw: width / 7.6
    title: "LATTICE // " + Qt.formatDateTime(d, "MMM yyyy").toUpperCase()
    note: Config.calendar ? String(Calendar.events.length).padStart(2, "0") + " EVENTS" : "CALENDAR OFF"
    bodyHeight: Math.ceil((first + days) / 7) * 32 + (next ? 26 : 4)
    Component.onCompleted: if (Config.calendar) Calendar.refreshIfStale()
    Repeater {
        model: root.days
        Item {
            required property int index
            readonly property int cell: root.first + index
            readonly property bool today: index + 1 === root.d.getDate()
            x: (cell % 7) * root.cw + root.cw * 0.3
            y: Math.floor(cell / 7) * 32 + 8
            width: 18; height: 18
            Rectangle { visible: parent.today; anchors.fill: parent; color: Theme.main }
            Rectangle { visible: !parent.today; anchors.centerIn: parent; width: 10; height: 1.5; color: Qt.alpha(Theme.ink, 0.3) }
            Rectangle { visible: !parent.today; anchors.centerIn: parent; width: 1.5; height: 10; color: Qt.alpha(Theme.ink, 0.3) }
            Rectangle { visible: !!root.busy[parent.index + 1] && !parent.today; anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 2 } width: 12; height: 2; color: Theme.accent }
            MText { visible: parent.today; anchors.centerIn: parent; text: String(parent.index + 1); font.family: Theme.micro; font.pixelSize: 10; color: Theme.bg }
        }
    }
    MText {
        visible: !!root.next
        anchors { right: parent.right; bottom: parent.bottom }
        raw: root.next ? CalJs.when(root.next, Date.now()) + "  " + root.next.summary.toUpperCase() : ""
        maxLength: 60
        font.family: Theme.micro; font.pixelSize: 10
        color: Theme.ink
    }
}
