import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Output volume: click mutes, wheel changes it, right click opens the mixer.
ChipW {
    show: Audio.ready
    tone: Audio.muted ? Theme.alarm : Theme.main
    label: Audio.muted ? "MUTE" : "VOL " + String(Math.round(Audio.volume * 100)).padStart(3, "0")
    brief: Audio.muted ? "MUT" : String(Math.round(Audio.volume * 100)).padStart(3, "0")
    onClicked: Audio.toggleMute()
    onSecondary: if (panels && panels.mixer) panels.mixer.toggle()
    onWheel: dir => Audio.step(dir * 0.05)
}
