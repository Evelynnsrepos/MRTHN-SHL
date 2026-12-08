import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// MIX: every app that plays sound with its own level, then the output and input devices (click one
// to make it the default). Wheel over a level steps it, click the name mutes. Mod+F4 / `mixer`.
Console {
    id: root
    word: "MIX"
    heading: "AUDIO // MIX // " + String(Audio.streams.length).padStart(2, "0") + " FEEDS"
    code: "MAX " + Config.fileConfig.audio.maxVolume + "% // 混音"
    onOpenChanged: Audio.mixerOpen = open

    component Strip: Rectangle {
        id: strip
        required property var node
        property string tag: ""
        property bool isDefault: false
        property bool selectable: false
        signal pick()
        readonly property bool muted: !!node && !!node.audio && node.audio.muted
        Layout.fillWidth: true
        implicitHeight: 52
        color: isDefault ? Qt.alpha(Theme.main, 0.12) : "transparent"
        border.color: isDefault ? Theme.main : Qt.alpha(Theme.main, 0.25)
        Rectangle { visible: strip.isDefault; width: 4; height: parent.height; color: Theme.main }
        MText {
            id: tagText
            x: 10; y: 7
            text: strip.tag
            font.family: Theme.micro; font.pixelSize: 10
            color: strip.muted ? Theme.alarm : Theme.main
        }
        MText {
            anchors { left: tagText.right; leftMargin: 8; right: pct.left; rightMargin: 8; baseline: tagText.baseline }
            raw: Audio.nodeName(strip.node).toUpperCase() + (Audio.nodeDetail(strip.node) ? " // " + Audio.nodeDetail(strip.node) : "")
            maxLength: 90
            font.family: Theme.micro
            color: strip.muted ? Qt.alpha(Theme.ink, 0.5) : Theme.ink
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => { if (e.button === Qt.RightButton || !strip.selectable) { if (strip.node.audio) strip.node.audio.muted = !strip.node.audio.muted; } else strip.pick(); }
            }
        }
        MText {
            id: pct
            anchors { right: parent.right; rightMargin: 10; baseline: tagText.baseline }
            text: strip.muted ? "MUTE" : String(Math.round((strip.node && strip.node.audio ? strip.node.audio.volume : 0) * 100)).padStart(3, "0")
            font.family: Theme.micro
            color: strip.muted ? Theme.alarm : Theme.main
        }
        Level {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
            height: 12
            max: Audio.maxVolume
            overAt: 1 / Audio.maxVolume
            value: strip.node && strip.node.audio ? strip.node.audio.volume : 0
            dim: strip.muted
            onMoved: v => Audio.setVolume(strip.node, v)
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 6

            MText { text: "FEEDS // APPLICATIONS"; font.family: Theme.micro; color: Theme.accent; visible: Config.fileConfig.audio.showApps }
            Repeater {
                model: Config.fileConfig.audio.showApps ? Audio.streams : []
                Strip { required property var modelData; required property int index; node: modelData; tag: "F-" + String(index + 1).padStart(2, "0") }
            }
            MText {
                visible: Config.fileConfig.audio.showApps && Audio.streams.length === 0
                text: "NO FEEDS // NOTHING IS PLAYING"
                font.family: Theme.micro; color: Qt.alpha(Theme.ink, 0.5)
            }

            Item { Layout.preferredHeight: 6 }
            MText { text: "OUTPUTS // CLICK TO ROUTE"; font.family: Theme.micro; color: Theme.accent }
            Repeater {
                model: Audio.sinks
                Strip {
                    required property var modelData; required property int index
                    node: modelData; tag: "O-" + String(index + 1).padStart(2, "0")
                    isDefault: Audio.sink === modelData; selectable: true
                    onPick: { Audio.useSink(modelData); root.flashCut(); }
                }
            }
            Item { Layout.preferredHeight: 6 }
            MText { text: "INPUTS // CLICK TO ROUTE"; font.family: Theme.micro; color: Theme.accent }
            Repeater {
                model: Audio.sources
                Strip {
                    required property var modelData; required property int index
                    node: modelData; tag: "I-" + String(index + 1).padStart(2, "0")
                    isDefault: Audio.source === modelData; selectable: true
                    onPick: { Audio.useSource(modelData); root.flashCut(); }
                }
            }
            MText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "CLICK NAME = ROUTE / MUTE // RIGHT CLICK = MUTE // WHEEL OR DRAG = LEVEL"
                font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.45)
            }
        }
    }
}
