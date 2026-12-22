import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/kit.js" as KitJs

// Every processor core as a column of blocks that fills with its load.
KitBase {
    id: root
    readonly property int n: Math.max(1, Math.min(32, Sys.cores.length))
    art: Qt.size(400, 220)
    Watch { target: Sys }
    Pen {
        width: 400; height: 220; zoom: root.zoom; deps: [Sys.cores, root.tone, Theme.accent]
        pen: g => {
            const w = 400 / root.n;
            for (let c = 0; c < root.n; c++) for (let y = 0; y < 10; y++) {
                const fill = (Sys.cores[c] || 0) / 10 - (9 - y), k = fill > 0 ? 1 : 0.25 + 0.3 * KitJs.rnd(c * 10 + y);
                g.fillStyle = fill > 0 ? (y < 2 ? Theme.accent : root.tone) : Qt.alpha(root.tone, 0.25);
                g.fillRect(c * w, y * 22, w * k, 22 * k);
            }
        }
    }
    Rectangle { y: 176; width: t.implicitWidth + 16; height: 44; color: Theme.bg; Word { id: t; x: 6; anchors.verticalCenter: parent.verticalCenter; text: Sys.cpu + "% CPU"; font.pixelSize: 26 } }
}
