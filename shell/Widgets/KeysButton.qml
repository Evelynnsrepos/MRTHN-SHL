import QtQuick
import qs.Widgets

// Opens the keybind sheet (every shell action with its keys; Enter rebinds).
ChipW {
    label: "KEYS"
    selected: !!panels && !!panels.keybinds && panels.keybinds.open
    onClicked: if (panels && panels.keybinds) panels.keybinds.toggle()
}
