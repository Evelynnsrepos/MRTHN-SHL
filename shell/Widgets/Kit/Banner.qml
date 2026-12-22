import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs

// A serif headline on a solid banner with its corner squares outside the plate: your own text, else
// the newest message, else the next event, else the date. Option text.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var line: {
        const own = String(opt("text", "")), n = Notifs.history[0], e = Config.calendar ? CalJs.upcoming(Calendar.events, clk.date.getTime(), 1)[0] : null;
        if (own) return [own, Qt.formatDate(clk.date, "dddd d MMMM")];
        if (n && Notifs.unread) return [n.summary, n.app + (n.body ? " | " + n.body : "")];
        if (e) return [e.summary, CalJs.when(e, clk.date.getTime())];
        return [Qt.formatDate(clk.date, "dddd"), Qt.formatDate(clk.date, "d MMMM") + " | Week " + CalJs.week(clk.date)];
    }
    art: Qt.size(658, 136)
    Rectangle {
        x: 9; y: 9; width: 640; height: 118; color: root.tone
        MText { x: 40; y: 2; width: 560; height: 76; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 26; raw: root.line[0]; maxLength: 80; font.family: Theme.serif; font.pixelSize: 62; color: root.onTone }
        Rectangle { y: 80; width: 640; height: 1; color: Qt.alpha(root.onTone, 0.5) }
        Word { x: 40; y: 90; width: 560; horizontalAlignment: Text.AlignHCenter; raw: root.line[1]; maxLength: 80; font.pixelSize: 15; color: root.onTone }
        Repeater { model: [[8, 8], [621, 8], [8, 99], [621, 99]]; Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: 11; height: 11; color: "transparent"; border.color: root.onTone; border.width: 1.5 } }
    }
    Repeater { model: [[0, 0], [649, 0], [0, 127], [649, 127]]; Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: 9; height: 9; color: root.tone } }
}
