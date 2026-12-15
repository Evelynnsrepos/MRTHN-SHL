import QtQuick
import QtQuick.Layouts
import qs.Theme
import qs.Services
import qs.Components
import "../Services/sys.js" as SysJs

// System: CPU, memory, GPU and temperature as big numbers over their last two minutes, then disk,
// network and uptime. Sampling runs only while this tile is up.
Tile {
    id: root
    property int columns: 2
    title: "System"
    note: "Up " + Sys.uptime + " h · load " + Sys.load.toFixed(2)
    onShownChanged: Sys.watching = Math.max(0, Sys.watching + (shown ? 1 : -1))
    Component.onDestruction: if (shown) Sys.watching = Math.max(0, Sys.watching - 1)

    GridLayout {
        Layout.fillWidth: true
        columns: root.columns; columnSpacing: 16; rowSpacing: 12
        Repeater {
            model: [
                { label: "CPU", value: Sys.cpu, unit: "%", hist: Sys.cpuHist, max: 100 },
                { label: "Memory", value: Sys.mem, unit: "%", hist: Sys.memHist, max: 100 },
                { label: "GPU", value: Sys.gpu, unit: "%", hist: Sys.gpuHist, max: 100 },
                { label: "Temp", value: Sys.temp, unit: "°", hist: [], max: 100 }
            ]
            ColumnLayout {
                required property var modelData
                visible: modelData.value >= 0         // no GPU or sensor found: leave it out
                Layout.fillWidth: true; Layout.preferredWidth: 1
                spacing: 2
                MText { text: modelData.label.toUpperCase(); font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                Row {
                    MText { text: modelData.value < 0 ? "—" : String(modelData.value); font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 40; color: modelData.label === "Temp" && modelData.value >= 80 ? Theme.alarm : Theme.ink }
                    MText { visible: modelData.value >= 0; text: modelData.unit; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 20; color: Theme.main }
                }
                Item {      // a Shape sizes itself from its path: kept out of the layout's sizing
                    Layout.fillWidth: true; Layout.preferredHeight: 28; visible: modelData.hist.length > 1
                    Spark { anchors.fill: parent; values: modelData.hist; max: modelData.max }
                }
            }
        }
    }
    Item { Layout.preferredHeight: 4 }
    RowLayout {
        visible: Sys.disk >= 0
        Layout.fillWidth: true; spacing: 10
        MText { text: "DISK /"; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 6
            color: Qt.alpha(Theme.main, 0.2)
            Rectangle { width: parent.width * Sys.disk / 100; height: parent.height; color: Sys.disk >= 90 ? Theme.alarm : Theme.main }
        }
        MText { text: Sys.disk + "%"; font.pixelSize: 12 }
    }
    Repeater {
        model: Sys.nets.slice(0, 2)
        RowLayout {
            required property var modelData
            Layout.fillWidth: true; spacing: 10
            MText { raw: modelData.name.toUpperCase(); maxLength: 16; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
            Item { Layout.fillWidth: true }
            MText { text: "↓ " + SysJs.human(modelData.rx) + "/s   ↑ " + SysJs.human(modelData.tx) + "/s"; font.pixelSize: 12 }
        }
    }
}
