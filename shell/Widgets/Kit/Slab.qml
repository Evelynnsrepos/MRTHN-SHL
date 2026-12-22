import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs
import "../../Services/kit.js" as KitJs

// The title-screen slab: the time stacked in black on a wall of color, a notch tab on its side. Sits
// well in a screen corner at a large size.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    art: Qt.size(508, 330)
    Rectangle { width: 460; height: 330; color: root.tone }
    Rectangle { x: 459; y: 130; width: 48; height: 70; color: root.tone; Rectangle { anchors.centerIn: parent; width: 32; height: 32; radius: 16; color: "transparent"; border.color: root.onTone; border.width: 7 } }
    Repeater {
        model: ["HH", "mm"]
        Word { required property string modelData; required property int index; x: 16; y: -8 + index * 98; text: Qt.formatTime(clk.date, modelData); font.pixelSize: 124; font.letterSpacing: -6; color: root.onTone }
    }
    Plus { x: 330; y: 150; color: root.onTone }
    Plus { x: 330; y: 40; color: root.onTone }
    Word { x: 24; y: 262; raw: String(root.opt("text", "")) || Qt.formatDate(clk.date, "dddd d MMMM"); maxLength: 40; font.pixelSize: 16; color: root.onTone }
    Pen { x: 24; y: 294; width: 120; height: 14; zoom: root.zoom; deps: [root.onTone]; pen: g => { g.fillStyle = root.onTone; for (let i = 0; i < 24; i++) g.fillRect(i * 5, 0, 1 + 3 * KitJs.rnd(i), 14); } }
    Micro { x: 156; y: 293; text: "DAY " + Math.ceil((clk.date - new Date(clk.date.getFullYear(), 0, 1)) / 86400000) + " · WEEK " + CalJs.week(clk.date); font.pixelSize: 13; color: root.onTone }
}
