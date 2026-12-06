import QtQuick
import qs.Theme
import qs.Components

// ROLL: every digit sits on its own 0-9 strip and slides to its new value; other characters stay put.
// Idea from x-shell's ui/Roll.qml (MIT, shinkuan). `value` is always our own formatted text (clock, levels).
Row {
    id: root
    property string value: "00"
    property string family: Theme.mono
    property int pixelSize: 14
    property int weight: Font.Normal
    property color color: Theme.ink
    property int duration: 460
    readonly property real cellH: Math.ceil(fm.height)
    readonly property real digitW: { fm.font; return Math.ceil(fm.advanceWidth("0")); }

    FontMetrics { id: fm; font.family: root.family; font.pixelSize: root.pixelSize; font.weight: root.weight }

    Repeater {
        model: root.value.length
        Item {
            id: cell
            required property int index
            readonly property string ch: root.value.charAt(index)
            readonly property bool digit: ch >= "0" && ch <= "9"
            width: digit ? root.digitW : glyph.implicitWidth
            height: root.cellH
            clip: digit
            MText {
                id: glyph
                visible: !cell.digit
                text: cell.ch
                color: root.color
                font: fm.font
            }
            Column {
                visible: cell.digit
                y: cell.digit ? -Number(cell.ch) * root.cellH : 0
                Behavior on y { NumberAnimation { duration: Theme.dur(root.duration); easing.type: Easing.OutQuart } }
                Repeater {
                    model: 10
                    MText {
                        required property int index
                        width: root.digitW; height: root.cellH
                        horizontalAlignment: Text.AlignHCenter
                        text: String(index)
                        color: root.color
                        font: fm.font
                    }
                }
            }
        }
    }
}
