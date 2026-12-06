import QtQuick
import qs.Theme
import qs.Components

// WARNING ACT: the screen goes black, two hazard bands wipe in from opposite sides, a giant outlined
// word crawls behind, corner brackets lock on. Content goes in the middle; `shown` brings it in and out.
// Idea from x-shell's ui/WarningAct.qml (MIT, shinkuan).
Item {
    id: root
    default property alias content: middle.data
    property bool shown: false
    property string code: ""
    property string word: "WARNING"
    property real level: 0
    anchors.fill: parent
    visible: shown || fade.running

    onShownChanged: {
        fade.to = shown ? 1 : 0;
        fade.duration = Theme.dur(shown ? 140 : 260);
        fade.restart();
        if (shown) { top.show(300); bottom.show(300); cut.cut(2); }
        else { top.hide(220); bottom.hide(220); }
    }
    NumberAnimation { id: fade; target: root; property: "level" }

    Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.bg, 0.94); opacity: root.level }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 320
        clip: true
        opacity: root.level
        Row {
            id: crawl
            spacing: 90
            Repeater {
                model: 8
                MText {
                    raw: root.word
                    maxLength: 40
                    color: "transparent"
                    style: Text.Outline
                    styleColor: Qt.alpha(Theme.alarm, 0.16)
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 300
                    elide: Text.ElideNone
                }
            }
            NumberAnimation on x {
                running: root.visible && Theme.motionOn
                loops: Animation.Infinite
                from: 0; to: -crawl.width / 2
                duration: 40000
            }
        }
    }

    Wipe {
        id: top
        dir: "right"; progress: 0
        y: 72; width: parent.width; height: 56
        Hazard { anchors.fill: parent; text: root.code; running: root.visible }
    }
    Wipe {
        id: bottom
        dir: "left"; progress: 0
        anchors { bottom: parent.bottom; bottomMargin: 72 }
        width: parent.width; height: 56
        Hazard { anchors.fill: parent; text: root.code; reverse: true; running: root.visible }
    }

    Item { id: middle; anchors.fill: parent; opacity: root.level }

    // corner brackets
    Repeater {
        model: 4
        Item {
            required property int index
            opacity: root.level
            width: 40; height: 40
            x: index % 2 ? root.width - 56 : 16
            y: index > 1 ? root.height - 56 : 16
            Rectangle { width: 40; height: 2; color: Theme.alarm; y: parent.index > 1 ? 38 : 0 }
            Rectangle { width: 2; height: 40; color: Theme.alarm; x: parent.index % 2 ? 38 : 0 }
        }
    }
    Cut { id: cut }
}
