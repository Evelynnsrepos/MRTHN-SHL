import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/sys.js" as SysJs

// The last two minutes of network: download above the line, upload below, each to its own scale.
KitBase {
    id: root
    art: Qt.size(440, 200)
    Watch { target: Sys }
    Pen {
        width: 440; height: 200; zoom: root.zoom; deps: [Sys.netHist, Sys.upHist, root.tone, Theme.ink]
        pen: g => {
            g.fillStyle = Qt.alpha(Theme.ink, 0.5); g.fillRect(0, 99.5, 440, 1);
            [[Sys.netHist, -1, root.tone], [Sys.upHist, 1, Theme.ink]].forEach(s => {
                const v = s[0], m = Math.max(1000, ...v); g.fillStyle = s[2]; g.beginPath(); g.moveTo(440, 100);
                for (let i = 0; i < v.length; i++) { const x = 440 - i * 440 / 59, h = v[v.length - 1 - i] / m * 72; g.lineTo(x + 3.7, 100 + s[1] * h * 0.3); g.lineTo(x, 100 + s[1] * h); }
                g.lineTo(440 - Math.max(0, v.length - 1) * 440 / 59, 100); g.closePath(); g.fill();
            });
        }
    }
    Micro { text: "DOWN " + SysJs.human(Sys.nets[0] ? Sys.nets[0].rx : 0) + "/S"; font.pixelSize: 14; color: root.tone }
    Micro { y: 184; text: "UP " + SysJs.human(Sys.nets[0] ? Sys.nets[0].tx : 0) + "/S"; font.pixelSize: 14 }
}
