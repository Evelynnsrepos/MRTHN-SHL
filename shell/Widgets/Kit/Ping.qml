import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs

// The next event as a ping in the world: a marker, how long until it, and a line up to its name.
// Without a calendar it marks your next to-do.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var n: Config.calendar ? CalJs.next(Calendar.events, clk.date.getTime()) : null
    readonly property var todo: Todo.open[0] || null
    art: Qt.size(400, 160)
    Pen {
        width: 400; height: 160; zoom: root.zoom; deps: [Theme.ink]
        pen: g => { g.strokeStyle = Theme.ink; g.lineWidth = 2; g.beginPath(); g.moveTo(70, 82); g.lineTo(150, 42); g.lineTo(390, 42); g.moveTo(60, 66); g.lineTo(60, 110); g.moveTo(38, 88); g.lineTo(82, 88); g.stroke(); g.beginPath(); g.arc(60, 88, 12, 0, 2 * Math.PI); g.stroke(); }
    }
    Tag { x: 44; y: 32; size: 14; text: root.n ? "E1" : "T1"; color: root.tone; ink: root.onTone }
    Micro { x: 0; y: 118; width: 146; raw: root.n ? root.n.label : Todo.open.length + " TO DO"; maxLength: 24; font.pixelSize: 16 }
    Word { x: 158; y: 14; width: 236; raw: root.n ? root.n.event.summary : root.todo ? root.todo.text : "All clear"; maxLength: 60; font.pixelSize: 19 }
    Micro { x: 158; y: 50; width: 236; raw: root.n ? CalJs.when(root.n.event, clk.date.getTime()) : "NEXT TO DO"; maxLength: 40; font.pixelSize: 14; color: root.tone }
    Micro { visible: !!root.n && !!root.n.event.location; x: 158; y: 70; width: 236; raw: root.n ? root.n.event.location : ""; maxLength: 60; font.pixelSize: 13; color: Qt.alpha(Theme.ink, 0.7) }
}
