import QtQuick
import qs.Widgets
import Quickshell.Services.UPower
import qs.Theme
import qs.Services

// "[▣ 88%]": battery on laptops, else volume (option source: battery, cpu, ram, volume).
ChipW {
    readonly property bool hasBattery: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery
    readonly property string source: opt("source", hasBattery ? "battery" : "volume")
    readonly property int value: source === "battery" ? Math.round((UPower.displayDevice ? UPower.displayDevice.percentage : 0) * 100)
                               : source === "cpu" ? Sys.cpu : source === "ram" ? Sys.mem : Math.round(Audio.volume * 100)
    label: "[▣ " + value + "%]"
    brief: String(value)
    Component.onCompleted: if (source === "cpu" || source === "ram") Sys.watching++
    Component.onDestruction: if (source === "cpu" || source === "ram") Sys.watching--
}
