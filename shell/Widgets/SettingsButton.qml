import QtQuick
import qs.Widgets

// Opens the settings screen.
ChipW { label: "CFG"; onClicked: if (panels && panels.settings) panels.settings.toggle() }
