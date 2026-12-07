import QtQuick
import qs.Theme
import qs.Components

// HAZARD: a band of diagonal stripes with a label plate near each end; the stripes crawl while `running`.
// Idea from x-shell's ui/Hazard.qml (MIT, shinkuan).
Rectangle {
    id: root
    property string text: ""
    property bool running: false
    property bool reverse: false
    property color stripe: Theme.bg
    height: 56
    color: Theme.alarm
    clip: true

    Item {
        id: stripes
        width: parent.width + 64
        height: parent.height
        Repeater {
            model: Math.max(0, Math.ceil(stripes.width / 32) + 2)
            Rectangle {
                required property int index
                x: index * 32 - 32; y: -20
                width: 16; height: root.height + 40
                color: root.stripe
                rotation: 45
            }
        }
        // one stripe period along x (32 / cos 45°) so the loop is seamless
        NumberAnimation on x {
            running: root.running && Theme.motionOn
            loops: Animation.Infinite
            from: root.reverse ? -45.25 : 0
            to: root.reverse ? 0 : -45.25
            duration: 1600
        }
    }
    Repeater {
        model: root.text ? 2 : 0
        Rectangle {
            required property int index
            x: index === 0 ? 120 : root.width - 120 - width
            anchors.verticalCenter: parent.verticalCenter
            width: plate.implicitWidth + 28; height: 28
            color: root.color
            MText {
                id: plate
                anchors.centerIn: parent
                raw: root.text
                maxLength: 60
                color: root.stripe
                font.family: Theme.micro; font.pixelSize: 13; font.letterSpacing: 3
            }
        }
    }
}
