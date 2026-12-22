import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell

// A mark for every day of the year: the past ones lit, today a block.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Hours }
    readonly property int year: clk.date.getFullYear()
    readonly property int days: Math.round((new Date(year + 1, 0, 1) - new Date(year, 0, 1)) / 86400000)
    readonly property int today: Math.round((new Date(year, clk.date.getMonth(), clk.date.getDate()) - new Date(year, 0, 1)) / 86400000)
    art: Qt.size(440, 248)
    Pen {
        width: 440; height: 226; zoom: root.zoom; deps: [root.today, root.tone, Theme.accent, Theme.ink]
        pen: g => { for (let i = 0; i < root.days; i++) {
            const x = 12 + i % 27 * 16, y = 8 + Math.floor(i / 27) * 16;
            if (i === root.today) { g.fillStyle = Theme.accent; g.fillRect(x - 8, y - 8, 16, 16); continue; }
            g.fillStyle = i < root.today ? root.tone : Qt.alpha(Theme.ink, 0.35); g.fillRect(x - 5, y - 1, 10, 2); g.fillRect(x - 1, y - 5, 2, 10);
        } }
    }
    Micro { x: 4; y: 230; text: root.year + " · " + (root.days - root.today - 1) + " DAYS LEFT"; font.pixelSize: 13; color: root.tone }
}
