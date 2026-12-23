import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs
import "../../Services/kit.js" as KitJs

// The next event as a ticket with a stub: name, day, place, start time.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var e: Config.calendar ? CalJs.upcoming(Calendar.events, clk.date.getTime(), 1)[0] || null : null
    art: Qt.size(440, 190)
    Pen {
        width: 440; height: 190; zoom: root.zoom; deps: [root.paper, root.e]
        pen: g => {
            g.fillStyle = root.paper; g.beginPath(); g.moveTo(0, 0); g.lineTo(299, 0); g.arc(310, 0, 11, Math.PI, 0, true); g.lineTo(440, 0); g.lineTo(440, 190); g.lineTo(321, 190); g.arc(310, 190, 11, 0, Math.PI, true); g.lineTo(0, 190); g.closePath(); g.fill();
            g.fillStyle = root.onPaper; for (let y = 18; y < 172; y += 10) g.fillRect(309, y, 2, 6);
            const s = root.e ? root.e.start / 60000 % 997 : 1; for (let y = 66, i = 0; y < 170; i++) { const h = 1 + Math.floor(KitJs.rnd(s + i) * 5); g.fillRect(326, y, 96, h); y += h + 2 + Math.floor(KitJs.rnd(s - i) * 4); }
        }
    }
    Micro { x: 18; y: 14; text: "ADMIT 1 · " + Qt.formatDate(root.e ? new Date(root.e.start) : clk.date, "ddd dd MMM"); font.pixelSize: 13; color: root.onPaper }
    Word { x: 16; y: 40; width: 280; height: 112; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap; maximumLineCount: 2; fontSizeMode: Text.Fit; minimumPixelSize: 16; lineHeight: 0.9; raw: root.e ? root.e.summary : "No plans"; maxLength: 60; font.pixelSize: 46; color: root.onPaper }
    Micro { x: 18; y: 160; width: 270; raw: root.e ? root.e.location || root.e.calendar : Config.calendar ? "KEEP IT THAT WAY" : "CALENDAR IS OFF"; maxLength: 50; font.pixelSize: 13; color: root.onPaper }
    Word { x: 324; y: 20; width: 104; fontSizeMode: Text.HorizontalFit; text: !root.e ? "--:--" : root.e.allDay ? "ALL DAY" : Qt.formatTime(new Date(root.e.start), "HH:mm"); font.pixelSize: 30; color: root.onPaper }
}
