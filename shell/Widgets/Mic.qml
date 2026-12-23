import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Shown only while the microphone is muted. Option: always (bool) shows it all the time.
ChipW {
    show: Audio.micMuted || opt("always", false)
    tone: Audio.micMuted ? Theme.alarm : main
    label: Audio.micMuted ? "MIC OFF" : "MIC"
    brief: "MIC"
    onClicked: Audio.toggleMic()
}
