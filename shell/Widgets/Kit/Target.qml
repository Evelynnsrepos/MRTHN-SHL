import QtQuick
import qs.Widgets.Kit
import Quickshell.Services.UPower
import qs.Theme
import qs.Services
import qs.Components

// TARGET: nested targeting rectangles around a value that close in as it drops. Option source:
// battery (default on laptops), cpu, ram, volume (default elsewhere). Alarm color under `alarm` (default 15).
KitBase {
    id: root
    readonly property bool hasBattery: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery
    readonly property string source: opt("source", hasBattery ? "battery" : "volume")
    readonly property int value: source === "battery" ? Math.round((UPower.displayDevice ? UPower.displayDevice.percentage : 0) * 100)
                               : source === "cpu" ? 100 - Sys.cpu : source === "ram" ? 100 - Sys.mem : Math.round(Audio.volume * 100)
    readonly property string label: ({ battery: "POWER CELL // 電池", cpu: "CPU FREE // 处理器", ram: "RAM FREE // 内存", volume: "VOLUME // 音量" })[source] || "TARGET"
    readonly property bool low: source !== "volume" && value <= opt("alarm", 15)
    title: "TARGET // " + source.toUpperCase()
    bodyHeight: Math.round(width * 0.5)
    Component.onCompleted: if (source === "cpu" || source === "ram") Sys.watching++
    Component.onDestruction: if (source === "cpu" || source === "ram") Sys.watching--
    Repeater {
        model: 4
        Rectangle {
            required property int index
            // the rings close in on the value: at 100% they sit wide, at 0% they meet
            readonly property real k: (4 - index) / 4 * (0.35 + 0.65 * root.value / 100)
            anchors.centerIn: parent
            width: Math.max(90, root.bodyItem.width * k); height: Math.max(44, root.bodyItem.height * k)
            color: "transparent"
            border.width: index === 3 ? 2 : 1
            border.color: root.low ? Theme.alarm : index === 3 ? Theme.main : Qt.alpha(Theme.ink, 0.6)
            Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.dur(Theme.tBase); easing.type: Easing.OutCubic } }
        }
    }
    MText { anchors.centerIn: parent; text: root.value + "%"; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: Math.round(root.bodyHeight * 0.22); color: root.low ? Theme.alarm : Theme.ink }
    MText { anchors.horizontalCenter: parent.horizontalCenter; y: 0; text: root.label; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
}
