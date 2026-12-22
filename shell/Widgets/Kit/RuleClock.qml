import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell

// One line per hour, this one thick with the time on it. Hours with something on in your calendar
// run long.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property int hour: clk.date.getHours()
    readonly property var busy: {
        const d0 = new Date(clk.date.getFullYear(), clk.date.getMonth(), clk.date.getDate()).getTime(), out = {};
        (Config.calendar ? Calendar.events : []).filter(e => !e.allDay).forEach(e => { for (let h = 0; h < 24; h++) if (e.start < d0 + (h + 1) * 3600000 && e.end > d0 + h * 3600000) out[h] = true; });
        return out;
    }
    art: Qt.size(400, 272)
    Repeater {
        model: 24
        Rectangle {
            required property int index
            readonly property bool on: index === root.hour
            y: index * 10.6 + (index > root.hour ? 16 : 0); width: on ? 400 : root.busy[index] ? 270 : index >= 7 && index < 23 ? 130 : 80; height: on ? 24 : 2
            color: on ? root.tone : index < root.hour ? Theme.ink : Qt.alpha(Theme.ink, 0.35)
            Word { visible: parent.on; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: Qt.formatTime(clk.date, "HH:mm"); font.pixelSize: 20; color: root.onTone }
        }
    }
    Word { anchors.right: parent.right; y: root.hour < 9 ? 200 : 4; text: Qt.formatDate(clk.date, "ddd"); font.pixelSize: 46 }
}
