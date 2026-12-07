import QtQuick
import qs.Widgets
import Quickshell
import qs.Theme
import qs.Services
import "../Services/calendar.js" as CalJs

// Date and the next calendar event: "07 DEC ◆ 19:30 RAID NIGHT" (event part only with "calendar": true).
ChipW {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var next: CalJs.upcoming(Calendar.events, clk.date.getTime(), 1)[0] || null
    label: Qt.formatDateTime(clk.date, "dd MMM").toUpperCase() + (next ? " ◆ " + CalJs.when(next, clk.date.getTime()) + " " + next.summary.toUpperCase().slice(0, 24) : "")
    brief: Qt.formatDateTime(clk.date, "dd")
    Component.onCompleted: if (Config.calendar) Calendar.refreshIfStale()
}
