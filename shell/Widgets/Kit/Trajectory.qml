import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/lines.js" as LinesJs

// Today as a flight path: solid up to now, dotted ahead, a cross for every event on the way.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var curve: [10, 176, 170, 220, 230, -30, 430, 40]
    readonly property int from: 6
    function at(d) { return Math.max(0, Math.min(1, (d.getHours() + d.getMinutes() / 60 - from) / (24 - from))); }
    function point(t) { const p = LinesJs.subCubic(curve, 0, t); return Qt.point(p[6], p[7]); }
    readonly property real now: at(clk.date)
    readonly property var events: (Config.calendar ? Calendar.events : []).filter(e => !e.allDay && new Date(e.start).toDateString() === clk.date.toDateString()).slice(0, 6)
    art: Qt.size(440, 220)
    Pen {
        width: 440; height: 220; zoom: root.zoom; deps: [root.now, root.events, root.tone, Theme.ink]
        pen: g => {
            const line = p => { g.beginPath(); g.moveTo(p[0], p[1]); g.bezierCurveTo(p[2], p[3], p[4], p[5], p[6], p[7]); g.stroke(); };
            g.strokeStyle = root.tone; g.lineWidth = 4; line(LinesJs.subCubic(root.curve, 0, root.now));
            g.fillStyle = Theme.ink; for (let t = root.now + 0.03; t < 1; t += 0.022) { const p = root.point(t); g.beginPath(); g.arc(p.x, p.y, 1.6, 0, 7); g.fill(); }
            const n = root.point(root.now); g.fillStyle = root.tone; g.beginPath(); g.arc(n.x, n.y, 10, 0, 7); g.fill();
            root.events.forEach(e => {
                const d = new Date(e.start), p = root.point(root.at(d)); g.strokeStyle = d < clk.date ? root.tone : Theme.accent; g.lineWidth = 2;
                g.beginPath(); g.arc(p.x, p.y, 8, 0, 7); g.stroke(); g.beginPath(); g.moveTo(p.x - 15, p.y); g.lineTo(p.x + 15, p.y); g.moveTo(p.x, p.y - 15); g.lineTo(p.x, p.y + 15); g.stroke();
            });
        }
    }
    Word { readonly property point p: root.point(root.now); x: Math.max(0, Math.min(340, p.x - 110)); y: Math.max(0, p.y - 48); text: Qt.formatTime(clk.date, "HH:mm"); font.pixelSize: 30 }
    Repeater {
        model: root.events
        Micro {
            required property var modelData
            required property int index
            readonly property point p: root.point(root.at(new Date(modelData.start)))
            x: Math.min(440 - width, p.x + 14); y: p.y + (index % 2 ? 6 : 20); width: Math.min(150, implicitWidth)
            raw: Qt.formatTime(new Date(modelData.start), "HH:mm") + " " + modelData.summary; maxLength: 30; font.pixelSize: 11; color: modelData.start < clk.date.getTime() ? Qt.alpha(Theme.ink, 0.6) : Theme.accent
        }
    }
    Micro { y: 204; text: "06:00"; font.pixelSize: 11 }
    Micro { x: 400; y: 56; text: "24:00"; font.pixelSize: 11 }
}
