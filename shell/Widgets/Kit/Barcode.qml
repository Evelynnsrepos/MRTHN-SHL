import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/kit.js" as KitJs
import "../../Services/sys.js" as SysJs

// Memory in use as a barcode: the bars past what is used are faint.
KitBase {
    id: root
    art: Qt.size(440, 170)
    Watch { target: Sys }
    Rectangle { width: 440; height: 170; color: root.paper }
    Pen { x: 16; y: 16; width: 408; height: 96; zoom: root.zoom; deps: [Sys.mem, root.onPaper]; pen: g => { for (let i = 0; i < 100; i++) { g.fillStyle = Qt.alpha(root.onPaper, i < Sys.mem ? 1 : 0.13); g.fillRect(i * 4.08, 0, 1 + Math.floor(KitJs.rnd(i) * 3), 96); } } }
    Word { x: 14; y: 120; text: Sys.mem + "%"; font.pixelSize: 34; color: Sys.mem >= 90 ? Theme.alarm : root.onPaper }
    Micro { anchors { right: parent.right; rightMargin: 16 } y: 132; text: SysJs.gb(Sys.memory.used) + " OF " + SysJs.gb(Sys.memory.total); font.pixelSize: 16; color: root.onPaper }
}
