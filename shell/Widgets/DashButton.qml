import QtQuick
import qs.Widgets

// Opens the dashboard.
ChipW {
    label: "SYS"
    selected: !!panels && !!panels.dashboard && panels.dashboard.open
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
}
