import QtQuick
import qs.Widgets

// Opens the power menu.
ChipW { label: "PWR"; onClicked: if (panels && panels.power) panels.power.toggle() }
