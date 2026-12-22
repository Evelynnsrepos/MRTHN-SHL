import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/kit.js" as KitJs

// Disk use as a ring of blocks, the used ones reaching far out.
KitBase {
    id: root
    readonly property int used: Math.max(0, Sys.disk)
    art: Qt.size(300, 300)
    Watch { target: Sys }
    Pen {
        width: 300; height: 300; zoom: root.zoom; deps: [root.used, root.tone, Theme.ink]
        pen: g => {
            g.lineWidth = 5;
            for (let i = 0; i < 100; i++) {
                const a = i / 100 * 2 * Math.PI - Math.PI / 2, on = i < root.used, r = 62 + KitJs.rnd(i) * (on ? 80 : 14);
                g.strokeStyle = on ? (root.used >= 90 ? Theme.alarm : root.tone) : Qt.alpha(Theme.ink, 0.25);
                g.beginPath(); g.moveTo(150 + 58 * Math.cos(a), 150 + 58 * Math.sin(a)); g.lineTo(150 + r * Math.cos(a), 150 + r * Math.sin(a)); g.stroke();
            }
        }
    }
    Word { anchors.centerIn: parent; text: Sys.disk < 0 ? "--" : Sys.disk + "%"; font.pixelSize: 34 }
}
