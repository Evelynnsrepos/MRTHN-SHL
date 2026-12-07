import QtQuick
import qs.Widgets

// Starts the screenshot area picker.
ChipW { label: "SHOT"; brief: "SHT"; onClicked: if (panels && panels.picker) panels.picker.start() }
