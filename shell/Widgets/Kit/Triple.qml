import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell

// The time three times on one plate, the weight sliding from hairline to black. Option text shows
// your own word instead.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property string word: String(opt("text", "")).slice(0, 9).toUpperCase() || Qt.formatTime(clk.date, "HH:mm")
    art: Qt.size(440, 300)
    Micro { width: 440; horizontalAlignment: Text.AlignHCenter; text: Qt.formatDate(clk.date, "dddd dd MMM"); font.pixelSize: 18 }
    Pen {
        y: 28; width: 440; height: 272; zoom: root.zoom; deps: [root.tone]
        pen: g => {
            const r = 14, p = [[12, 114], [12, 158], [0, 170]];
            g.fillStyle = root.tone; g.beginPath(); g.moveTo(r, 0); g.lineTo(440 - r, 0); g.quadraticCurveTo(440, 0, 440, r); g.lineTo(440, 272 - r); g.quadraticCurveTo(440, 272, 440 - r, 272);
            g.lineTo(r, 272); g.quadraticCurveTo(0, 272, 0, 272 - r); g.lineTo(0, 170); g.lineTo(12, 158); g.lineTo(12, 114); g.lineTo(0, 102); g.lineTo(0, r); g.quadraticCurveTo(0, 0, r, 0); g.fill();
        }
    }
    Column {
        y: 40; width: 440; spacing: -12
        Repeater {
            model: 3
            Row {
                id: line
                required property int index
                anchors.horizontalCenter: parent.horizontalCenter
                scale: Math.min(1, 400 / Math.max(1, width))
                Repeater {
                    model: root.word.length
                    MText {
                        required property int index
                        text: root.word[index]; color: root.onTone; font.family: Theme.headline; font.pixelSize: 86; font.letterSpacing: 2
                        font.variableAxes: ({ wdth: 112, wght: Math.round(150 + 750 * Math.max(0, Math.min(1, (index + line.index * 0.9) / (root.word.length - 0.4)))) })
                    }
                }
            }
        }
    }
}
