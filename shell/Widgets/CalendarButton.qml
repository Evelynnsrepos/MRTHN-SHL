import QtQuick
import Quickshell
import qs.Widgets

// Today's date as a chip; opens the dashboard with the month and upcoming events.
ChipW {
    SystemClock { id: clk; precision: SystemClock.Minutes }
    label: "CAL " + Qt.formatDate(clk.date, "dd.MM")
    brief: "CAL"
    selected: !!panels && !!panels.dashboard && panels.dashboard.open
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
}
