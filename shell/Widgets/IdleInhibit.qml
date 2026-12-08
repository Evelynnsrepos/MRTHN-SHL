import QtQuick
import qs.Widgets
import qs.Services
import Quickshell.Wayland

// Keep the screen awake while on (a coffee toggle). Shows HOLD while something else keeps it awake
// (media playing, a fullscreen game), so you can see why the screen isn't locking.
ChipW {
    id: root
    label: Idle.keepAwake ? "WAKE ON" : Idle.held ? "WAKE HOLD" : "WAKE"
    brief: "WK"
    selected: Idle.keepAwake
    onClicked: Idle.keepAwake = !Idle.keepAwake
    onSecondary: if (panels && panels.optics) panels.optics.toggle()
    IdleInhibitor { window: root.edge; enabled: Idle.keepAwake }
}
