import QtQuick
import qs.Widgets
import qs.Services

// Keyboard layout; click switches to the next one.
ChipW {
    show: Compositor.keyboardLayout !== ""
    label: Compositor.keyboardLayout.toUpperCase().slice(0, 12)
    brief: Compositor.keyboardLayout.toUpperCase().slice(0, 2)
    onClicked: Compositor.nextKeyboardLayout()
}
