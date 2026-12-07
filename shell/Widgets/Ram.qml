import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Memory use. Turns to the alarm color past `alarm` percent (default 90).
ChipW {
    tone: Sys.mem >= opt("alarm", 90) ? Theme.alarm : Theme.main
    label: "RAM " + String(Sys.mem).padStart(2, "0") + "%"
    brief: String(Sys.mem).padStart(2, "0")
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
}
