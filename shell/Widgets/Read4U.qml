import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Read4U: click reads the highlighted text (again: stop), right click reads the clipboard.
// Shows what is being read while it speaks.
ChipW {
    label: Read4U.paused ? "‖ READ" : Read4U.speaking ? "▶ " + Read4U.current.slice(0, 32) : "READ"
    brief: Read4U.speaking ? "▶" : "RD"
    tone: Read4U.error ? Theme.alarm : Theme.main
    selected: Read4U.speaking
    onClicked: Read4U.run("sel")
    onSecondary: Read4U.run("clip")
}
