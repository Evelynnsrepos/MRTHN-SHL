import QtQuick
import qs.Theme

// A level as a row of hard ticks (the trailer's meters, not a rounded slider). Click or drag sets it,
// the wheel steps it. `value` 0..max; `moved(v)` reports a new value, the owner writes it back.
Item {
    id: root
    property real value: 0
    property real max: 1
    property real step: 0.05
    property int ticks: 40
    property color tone: Theme.main
    property bool dim: false                 // muted: ticks drawn hollow
    property real overAt: 2                  // fraction of max past which ticks turn alarm (audio above 100 %)
    signal moved(real v)

    implicitWidth: 240
    implicitHeight: 14

    Row {
        anchors.fill: parent
        spacing: 2
        Repeater {
            model: root.ticks
            Rectangle {
                required property int index
                readonly property bool lit: (index + 0.5) / root.ticks <= root.value / root.max
                readonly property bool over: (index + 0.5) / root.ticks > root.overAt
                width: (root.width - (root.ticks - 1) * 2) / root.ticks
                height: index % 5 === 0 ? root.height : root.height * 0.7
                anchors.bottom: parent.bottom
                color: lit && !root.dim ? (over ? Theme.alarm : root.tone) : "transparent"
                border.color: lit ? (over ? Theme.alarm : root.tone) : Qt.alpha(Theme.ink, 0.2)
                border.width: 1
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function at(x) { return Math.max(0, Math.min(root.max, Math.round(x / width * root.max / root.step) * root.step)); }
        onPressed: e => root.moved(at(e.x))
        onPositionChanged: e => { if (pressed) root.moved(at(e.x)); }
        onWheel: e => root.moved(Math.max(0, Math.min(root.max, root.value + (e.angleDelta.y > 0 ? root.step : -root.step))))
    }
}
