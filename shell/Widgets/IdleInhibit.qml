import QtQuick
import qs.Widgets
import Quickshell.Wayland

// Keep the screen awake while on (a coffee toggle).
ChipW {
    id: root
    label: inhibitor.enabled ? "WAKE ON" : "WAKE"
    brief: "WK"
    selected: inhibitor.enabled
    onClicked: inhibitor.enabled = !inhibitor.enabled
    IdleInhibitor { id: inhibitor; window: root.edge; enabled: false }
}
