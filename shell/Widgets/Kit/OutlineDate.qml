import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/calendar.js" as CalJs
import "../../Services/layout.js" as LayoutJs

// The date with the weekday standing on its side in outline.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Hours }
    art: Qt.size(340, 330)
    Pen {
        width: 130; height: 330; zoom: root.zoom; deps: [clk.date.getDate(), root.tone]
        pen: g => {
            g.translate(112, 326); g.rotate(-Math.PI / 2);
            g.font = "900 122px '" + Theme.headline + "'"; g.strokeStyle = root.tone; g.lineWidth = 2.5;
            const t = Qt.formatDate(clk.date, "ddd").toUpperCase(), w = g.measureText(t).width;
            g.scale(Math.min(1.3, 320 / w), 1); g.strokeText(t, 0, 0);
        }
    }
    Word { x: 134; y: -14; text: clk.date.getDate(); font.pixelSize: 126; font.letterSpacing: -5 }
    MText { x: 140; y: 128; text: LayoutJs.cjkNumber(clk.date.getMonth() + 1) + "月"; font.family: Theme.kanji; font.pixelSize: 54; color: root.tone }
    Micro { x: 140; y: 212; text: "WEEK " + CalJs.week(clk.date) + " · DAY " + Math.ceil((clk.date - new Date(clk.date.getFullYear(), 0, 1)) / 86400000); font.pixelSize: 14 }
}
