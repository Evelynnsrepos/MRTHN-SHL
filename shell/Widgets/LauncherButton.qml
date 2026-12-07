import QtQuick
import qs.Widgets

// Opens the launcher.
ChipW {
    label: "RUN //"; brief: "//"
    selected: !!panels && !!panels.launcher && panels.launcher.open
    onClicked: if (panels && panels.launcher) panels.launcher.toggle()
}
