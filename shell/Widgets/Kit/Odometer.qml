import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// How much came and went over the network since the machine started, on mechanical digits.
KitBase {
    id: root
    readonly property real bytes: Sys.moved.rx + Sys.moved.tx
    readonly property bool giga: bytes >= 1e9
    readonly property real value: bytes / (giga ? 1e9 : 1e6)
    readonly property string digits: String(Math.min(9999, Math.floor(value))).padStart(4, "0")
    art: Qt.size(400, 150)
    Watch { target: Sys }
    Repeater {
        model: 4
        Item {
            id: wheel
            required property int index
            readonly property int d: Number(root.digits[index])
            readonly property bool last: index === 3
            x: index * 76; width: 72; height: 150; clip: true
            Rectangle { y: 29; width: 72; height: 92; color: wheel.last ? root.tone : root.dark }
            Repeater { model: [-1, 0, 1]; Word { required property int modelData; width: 72; y: 27 + modelData * 74; horizontalAlignment: Text.AlignHCenter; text: (wheel.d + modelData + 10) % 10; font.pixelSize: 78; font.variableAxes: ({ wdth: 100 }); opacity: modelData ? 0.25 : 1; color: !modelData && wheel.last ? root.onTone : Theme.ink } }
        }
    }
    Micro { x: 312; y: 52; lineHeight: 1.2; text: "." + Math.floor(root.value * 10 % 10) + (root.giga ? " G" : " M") + "\nMOVED"; font.pixelSize: 18; color: root.tone }
}
