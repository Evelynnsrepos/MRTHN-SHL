import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/sky.js" as SkyJs

// Tonight's moon in halftone dots, lit as much as the real one.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Hours }
    readonly property var moon: SkyJs.moon(clk.date.getTime())
    art: Qt.size(300, 292)
    Pen {
        width: 300; height: 270; zoom: root.zoom; deps: [root.moon.age, Theme.ink]
        pen: g => {
            const edge = Math.cos(root.moon.age * 2 * Math.PI) * (root.moon.waxing ? 1 : -1), side = root.moon.waxing ? 1 : -1;
            g.fillStyle = Theme.ink;
            for (let y = 5; y < 270; y += 10) for (let x = 5; x < 300; x += 10) {
                const dx = (x - 150) / 130, dy = (y - 135) / 130, q = dx * dx + dy * dy;
                if (q > 1) continue;
                const v = (dx * side - edge * side * Math.sqrt(1 - dy * dy)) * 2.2;     // how far past the terminator
                g.beginPath(); g.arc(x, y, Math.max(0.9, Math.min(1, Math.max(0, v)) * (0.62 + 0.38 * Math.sqrt(1 - q)) * 6.4), 0, 7); g.fill();
            }
        }
    }
    Micro { y: 274; text: root.moon.name + " MOON " + Math.round(root.moon.lit * 100) + "%"; font.pixelSize: 15; color: root.tone }
}
