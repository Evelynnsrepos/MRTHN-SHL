import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs

// The next days as an upgrade tree: one track per day, a node per event, the next one lit and spelled
// out below. The week runs along the bottom. Needs the calendar on.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property real now: clk.date.getTime()
    readonly property var days: [0, 1, 2].map(k => {
        const a = new Date(clk.date.getFullYear(), clk.date.getMonth(), clk.date.getDate() + k).getTime(), b = new Date(clk.date.getFullYear(), clk.date.getMonth(), clk.date.getDate() + k + 1).getTime();
        return { name: k ? Qt.formatDate(new Date(a), "ddd").toUpperCase() : "TODAY", list: (Config.calendar ? Calendar.events : []).filter(e => e.start < b && e.end > a && e.start >= a).slice(0, 5) };
    })
    readonly property var next: Config.calendar ? CalJs.next(Calendar.events, now) : null
    art: Qt.size(640, 372)
    Component.onCompleted: if (Config.calendar) Calendar.refreshIfStale()
    Rectangle { width: 640; height: 372; color: Qt.alpha(Theme.bg, 0.94) }
    Pen {
        width: 640; height: 260; zoom: root.zoom; deps: [root.days, root.tone, root.now]
        pen: g => {
            g.strokeStyle = Qt.alpha(Theme.ink, 0.4); g.lineWidth = 1; g.beginPath(); g.moveTo(8, 24); g.lineTo(8, 8); g.lineTo(632, 8); g.lineTo(632, 24); g.stroke();
            root.days.forEach((d, k) => {
                const y = 58 + k * 80, n = d.list.length;
                g.fillStyle = Qt.tint(Theme.bg, Qt.alpha(Theme.ink, 0.16)); g.fillRect(96, y - 13, n ? n * 108 - 60 : 30, 26);
                if (k < 2 && root.days[k + 1].list.length) g.fillRect(108, y, 26, 80);
                const past = d.list.filter(e => e.start <= root.now).length;
                if (past) { g.fillStyle = Qt.alpha(root.tone, 0.35); g.fillRect(96, y - 13, past * 108 - 60, 26); }
            });
        }
    }
    Repeater {
        model: 3
        Item {
            id: track
            required property int index
            readonly property var d: root.days[index]
            y: 58 + index * 80
            Word { x: 18; y: -9; text: track.d.name; font.pixelSize: 14; color: track.index ? Qt.alpha(Theme.ink, 0.6) : Theme.ink }
            Micro { visible: !track.d.list.length; x: 136; y: -7; text: "OPEN"; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.5) }
            Repeater {
                model: track.d.list.length
                Item {
                    id: node
                    required property int index
                    readonly property var e: track.d.list[index]
                    readonly property bool lit: !!root.next && root.next.event === e
                    readonly property bool past: e.start <= root.now
                    x: 96 + index * 108; y: -25
                    Rectangle { visible: node.lit; x: -6; y: -6; width: 62; height: 62; color: "transparent"; border.color: Qt.alpha(Theme.ink, 0.5) }
                    Rectangle {
                        width: 50; height: 50; color: node.lit ? root.tone : root.dark; border.color: node.lit ? Theme.ink : Qt.alpha(Theme.ink, 0.25); border.width: node.lit ? 2 : 1
                        Word { anchors.centerIn: parent; raw: node.e.summary.trim().slice(0, 1); font.pixelSize: 24; color: node.lit ? root.onTone : node.past ? root.tone : Qt.alpha(Theme.ink, 0.55) }
                    }
                    Micro { x: -10; y: node.lit ? 58 : 53; width: 70; horizontalAlignment: Text.AlignHCenter; text: node.e.allDay ? "ALL DAY" : Qt.formatTime(new Date(node.e.start), "HH:mm"); font.pixelSize: 11; color: node.past || node.lit ? Theme.ink : Qt.alpha(Theme.ink, 0.6) }
                }
            }
        }
    }
    Rectangle { x: 18; y: 268; width: 604; height: 1; color: Qt.alpha(Theme.ink, 0.2) }
    Word { x: 18; y: 284; width: 320; raw: root.next ? root.next.event.summary : Config.calendar ? "Nothing coming up" : "Calendar is off"; maxLength: 50; font.pixelSize: 19 }
    Micro { x: 18; y: 310; width: 320; raw: root.next ? CalJs.when(root.next.event, root.now) + " · " + root.next.label : ""; maxLength: 60; font.pixelSize: 13; color: Qt.alpha(Theme.ink, 0.65) }
    Rectangle { x: 18; y: 336; width: 320; height: 16; radius: 8; color: root.dark; Rectangle { visible: !!root.next && root.next.soon > 0; height: 16; radius: 8; width: Math.max(16, 320 * (root.next ? root.next.soon : 0)); color: root.tone } }
    Row {
        x: 372; y: 302; spacing: 3
        Repeater {
            model: 7
            Rectangle {
                required property int index
                readonly property int today: (clk.date.getDay() + 6) % 7
                width: 33; height: 33; radius: 17; color: index === today ? root.paper : index < today ? Qt.alpha(Theme.ink, 0.5) : root.dark
                MText { anchors.centerIn: parent; text: "MTWTFSS"[parent.index]; font.weight: Font.Bold; color: parent.index === parent.today ? root.onPaper : parent.index < parent.today ? Theme.bg : Qt.alpha(Theme.ink, 0.6) }
            }
        }
    }
}
