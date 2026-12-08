import QtQuick
import qs.Widgets
import qs.Services

// Opens the mixer; shows how many apps are playing.
ChipW {
    label: "MIX " + String(Audio.streams.length).padStart(2, "0")
    brief: "MIX"
    selected: !!panels && !!panels.mixer && panels.mixer.open
    onClicked: if (panels && panels.mixer) panels.mixer.toggle()
}
