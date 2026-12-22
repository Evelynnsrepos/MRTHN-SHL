import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell

// The time cut into five strips, one of them slipped; which one moves on with every minute.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property int off: clk.date.getMinutes() % 5
    art: Qt.size(480, 130)
    Repeater {
        model: 5
        Item {
            id: strip
            required property int index
            readonly property bool out: index === root.off
            y: index * 26; x: out ? 16 : 0; width: 480; height: 26; clip: true
            Behavior on x { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutBack } }
            Word { y: -strip.index * 26 - 25; text: Qt.formatTime(clk.date, "HH:mm"); font.pixelSize: 150; font.letterSpacing: -9; color: strip.out ? root.tone : Theme.ink }
        }
    }
}
