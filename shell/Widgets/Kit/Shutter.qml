import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs

// Two doors closing in on your next event: open three hours before, nearly shut when it starts.
// Without a calendar they count down to midnight.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property real now: clk.date.getTime()
    readonly property var n: Config.calendar ? CalJs.next(Calendar.events, now) : null
    readonly property real ends: n ? (n.event.start > now ? n.event.start : n.event.end) : new Date(clk.date.getFullYear(), clk.date.getMonth(), clk.date.getDate() + 1).getTime()
    readonly property int mins: Math.max(0, Math.ceil((ends - now) / 60000))
    readonly property var words: { const w = (n ? n.event.summary : "Day end").toUpperCase().split(" "); return [w[0], w.slice(1).join(" ")]; }
    readonly property real gap: 110 + 120 * Math.min(1, mins / 180)
    art: Qt.size(440, 220)
    Pen {
        width: 440; height: 220; zoom: root.zoom; deps: [root.gap, root.tone]
        pen: g => {
            const c = root.gap / 2; g.fillStyle = root.tone;
            g.beginPath(); g.moveTo(0, 0); g.lineTo(240 - c, 0); g.lineTo(200 - c, 220); g.lineTo(0, 220); g.fill();
            g.beginPath(); g.moveTo(440, 0); g.lineTo(240 + c, 0); g.lineTo(200 + c, 220); g.lineTo(440, 220); g.fill();
        }
    }
    Word { x: 14; y: 12; width: 206 - root.gap / 2; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; raw: root.words[0]; maxLength: 20; font.pixelSize: 30; color: root.onTone }
    Word { x: 214 + root.gap / 2; y: 170; width: 212 - root.gap / 2; horizontalAlignment: Text.AlignRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; raw: root.words[1]; maxLength: 24; font.pixelSize: 30; color: root.onTone }
    Word { width: 440; y: 78; horizontalAlignment: Text.AlignHCenter; text: root.mins >= 1440 ? Math.floor(root.mins / 1440) + "D" : Math.floor(root.mins / 60) + ":" + String(root.mins % 60).padStart(2, "0"); font.pixelSize: 38; style: Text.Outline; styleColor: Theme.bg }
    Micro { width: 440; y: 126; horizontalAlignment: Text.AlignHCenter; text: root.n && root.n.event.start <= root.now ? "LEFT" : "TO GO"; font.pixelSize: 13; color: Theme.accent }
}
