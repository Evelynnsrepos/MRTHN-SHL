import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// One line of telemetry: "CPU 12 · GPU 34 · 61°" (readings the machine doesn't have are left out).
ChipW {
    readonly property var parts: [["CPU", Sys.cpu, ""], ["GPU", Sys.gpu, ""], ["RAM", Sys.mem, ""], ["", Sys.temp, "°"]].filter(p => p[1] >= 0)
    label: parts.map(p => (p[0] ? p[0] + " " : "") + p[1] + p[2]).join(" · ")
    brief: String(Sys.cpu)
    tone: Sys.cpu >= 90 || Sys.temp >= 90 ? Theme.alarm : Theme.main
    Component.onCompleted: Sys.watching++
    Component.onDestruction: Sys.watching--
    onClicked: if (panels && panels.dashboard) panels.dashboard.toggle()
}
