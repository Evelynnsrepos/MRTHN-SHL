import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// CPU use. Turns to the alarm color past `alarm` percent (default 90).
ChipW {
    tone: Sys.cpu >= opt("alarm", 90) ? Theme.alarm : Theme.main
    label: "CPU " + String(Sys.cpu).padStart(2, "0") + "%"
    brief: String(Sys.cpu).padStart(2, "0")
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
}
