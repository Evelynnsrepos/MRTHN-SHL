import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Read4U: click reads the highlighted text (again: stop), right click reads the clipboard,
// scrolling switches the hotkey voice.
// Shows what is being read while it speaks, and how many texts wait after it.
ChipW {
    label: Read4U.paused ? "‖ READ" : Read4U.speaking ? "▶ " + Read4U.current.slice(0, 32) + (Read4U.waiting ? " +" + Read4U.waiting : "") : "READ"
    brief: Read4U.speaking ? "▶" : "RD"
    tone: Read4U.error ? Theme.alarm : Theme.main
    selected: Read4U.speaking
    onClicked: Read4U.run("sel")
    onSecondary: Read4U.run("clip")
    onWheel: dir => Read4U.cycleVoice(-dir)
}
