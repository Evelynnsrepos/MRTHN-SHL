import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services

// Capture: click starts/stops recording the focused monitor, right click saves the replay buffer.
// Blinks while recording; shows RPL while the replay buffer runs.
ChipW {
    id: root
    readonly property string clock: Math.floor(Record.elapsed / 60) + ":" + String(Record.elapsed % 60).padStart(2, "0")
    label: Record.recording ? "● REC " + clock : Record.replaying ? "RPL " + Config.fileConfig.record.replaySeconds + "s" : "REC"
    brief: Record.recording ? "●" : Record.replaying ? "RPL" : "REC"
    tone: Record.recording ? Theme.alarm : Theme.main
    selected: Record.recording && blink.on
    onClicked: Record.toggle()
    onSecondary: Record.saveReplay()
    Timer { id: blink; property bool on: true; running: Record.recording; repeat: true; interval: 600; onTriggered: on = !on; onRunningChanged: on = true }
}
