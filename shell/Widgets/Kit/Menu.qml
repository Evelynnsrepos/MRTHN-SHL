import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs

// The game's side menu: messages, agenda, to-dos and what plays, each with its count, and a big
// button for the launcher. Every line opens its own screen.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var next: Config.calendar ? CalJs.upcoming(Calendar.events, clk.date.getTime(), 9) : []
    readonly property var song: Players.current
    readonly property var rows: {
        const p = root.panels, last = Notifs.history[0], ev = next[0], todo = Todo.open[0];
        return [{ icon: "msg", t: "Messages", n: Notifs.unread, sub: last ? last.app + ": " + last.summary : "", go: p ? p.history : null },
                { icon: "cal", t: "Agenda", n: next.length, sub: ev ? CalJs.when(ev, clk.date.getTime()) + " " + ev.summary : "", go: p ? p.dashboard : null },
                { icon: "check", t: "To do", n: Todo.open.length, sub: todo ? todo.text : "", go: null },
                { icon: "play", t: song && song.isPlaying ? "Playing" : "Silence", n: 0, sub: song ? song.trackTitle || "" : "", go: null, song: true }];
    }
    art: Qt.size(320, 318); clickable: true
    Repeater {
        model: root.rows.length
        Item {
            id: row
            required property int index
            readonly property var e: root.rows[index]
            y: index * 66; width: 320; height: 60
            Icon { y: 4; name: row.e.icon; color: ma.containsMouse ? root.tone : Theme.ink }
            Word { id: t; x: 36; text: row.e.t; font.pixelSize: 25; color: ma.containsMouse ? root.tone : Theme.ink }
            Tag { visible: row.e.n > 0; x: t.x + t.width + 12; y: 5; text: row.e.n; size: 14; color: root.tone; ink: root.onTone }
            Rectangle {
                visible: !!row.e.sub; x: 36; y: 34; width: Math.min(284, sub.implicitWidth + 12); height: 20; color: Theme.ink
                Micro { id: sub; x: 6; width: 272; anchors.verticalCenter: parent.verticalCenter; raw: row.e.sub; maxLength: 60; font.pixelSize: 12; color: Theme.bg }
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (row.e.song) { if (root.song && root.song.canTogglePlaying) root.song.togglePlaying(); } else if (row.e.go) row.e.go.toggle(); } }
        }
    }
    Rectangle {
        y: 272; width: 320; height: 46; color: lm.containsMouse ? Theme.ink : root.tone
        Word { anchors.centerIn: parent; text: "Launch"; font.pixelSize: 19; color: lm.containsMouse ? Theme.bg : root.onTone }
        MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels) root.panels.launcher.toggle() }
    }
}
