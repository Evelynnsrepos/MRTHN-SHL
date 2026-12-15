import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.Theme
import qs.Services
import qs.Components

// Output and mic levels (click, drag or scroll them), mute switches and the output devices.
Tile {
    id: root
    title: "Sound"
    note: Audio.muted ? "Muted" : Audio.deviceName
    noteColor: Audio.muted ? Theme.alarm : Theme.main
    PwObjectTracker { objects: Audio.sinks }

    RowLayout {
        Layout.fillWidth: true; spacing: 10
        MText { Layout.preferredWidth: 34; text: "VOL"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
        Level { Layout.fillWidth: true; value: Audio.volume; max: Audio.maxVolume; overAt: 1 / Math.max(1, Audio.maxVolume); dim: Audio.muted; onMoved: v => Audio.setVolume(Audio.sink, v) }
        MText { Layout.preferredWidth: 30; text: String(Math.round(Audio.volume * 100)); horizontalAlignment: Text.AlignRight }
    }
    RowLayout {
        visible: !!Audio.source && !!Audio.source.audio
        Layout.fillWidth: true; spacing: 10
        MText { Layout.preferredWidth: 34; text: "MIC"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
        Level { Layout.fillWidth: true; value: Audio.source && Audio.source.audio ? Audio.source.audio.volume : 0; max: 1; dim: Audio.micMuted; onMoved: v => Audio.setVolume(Audio.source, v) }
        MText { Layout.preferredWidth: 30; text: Audio.source && Audio.source.audio ? String(Math.round(Audio.source.audio.volume * 100)) : ""; horizontalAlignment: Text.AlignRight }
    }
    Row {
        spacing: 6
        Chip { label: Audio.muted ? "UNMUTE" : "MUTE"; tone: Audio.muted ? Theme.alarm : Theme.main; selected: Audio.muted; onClicked: Audio.toggleMute() }
        Chip { label: Audio.micMuted ? "MIC OFF" : "MIC ON"; tone: Audio.micMuted ? Theme.alarm : Theme.main; selected: Audio.micMuted; onClicked: Audio.toggleMic() }
    }
    Item { Layout.preferredHeight: 2 }
    Repeater {
        model: Audio.sinks
        Rectangle {
            required property var modelData
            readonly property bool current: Audio.sink === modelData
            Layout.fillWidth: true; implicitHeight: 28
            color: current ? Theme.main : "transparent"
            border.color: Qt.alpha(Theme.main, 0.5)
            MText {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: Text.AlignVCenter
                raw: Audio.nodeName(parent.modelData); maxLength: 60
                color: parent.current ? Theme.bg : Theme.ink
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.useSink(parent.modelData) }
        }
    }
    MText { visible: Audio.sinks.length === 0; text: "No output devices."; color: Qt.alpha(Theme.ink, 0.5) }
}
