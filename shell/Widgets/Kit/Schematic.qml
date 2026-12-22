import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// Heat pinned to the parts it comes from, on a line drawing of the case. Parts without a sensor stay
// unlabelled.
KitBase {
    id: root
    readonly property var parts: [["CPU", Sys.temp, 85, 80, 118, 262, 60], ["GPU", Sys.gpuTemp, 88, 190, 160, 288, 140], ["SSD", Sys.ssdTemp, 70, 150, 230, 262, 220]].filter(p => p[1] >= 0)
    art: Qt.size(440, 280)
    Watch { target: Sys }
    Pen {
        width: 440; height: 280; zoom: root.zoom; deps: [root.parts, root.tone, Theme.ink, Theme.accent]
        pen: g => {
            const poly = (p, close) => { g.beginPath(); p.forEach((q, i) => i ? g.lineTo(q[0], q[1]) : g.moveTo(q[0], q[1])); if (close) g.closePath(); g.stroke(); };
            g.strokeStyle = Theme.ink; g.lineWidth = 2;
            poly([[40, 60], [150, 20], [230, 50], [230, 220], [120, 262], [40, 226]], true); poly([[40, 60], [120, 92], [230, 50]]); poly([[120, 92], [120, 262]]);
            g.strokeStyle = root.tone; g.lineWidth = 3; poly([[60, 100], [100, 116], [100, 150], [60, 134]], true);
            g.fillStyle = Theme.accent; g.beginPath(); g.moveTo(136, 170); g.lineTo(216, 140); g.lineTo(216, 166); g.lineTo(136, 197); g.fill();
            g.strokeStyle = Theme.ink; g.lineWidth = 2; poly([[136, 226], [176, 211], [176, 224], [136, 239]], true);
            root.parts.forEach(p => { g.strokeStyle = p[1] >= p[2] ? Theme.alarm : root.tone; g.lineWidth = 1.5; poly([[p[3], p[4]], [p[5], p[6]]]); g.lineWidth = 2; g.beginPath(); g.arc(p[5], p[6], 9, 0, 7); g.stroke(); poly([[p[5] - 15, p[6]], [p[5] + 15, p[6]]]); poly([[p[5], p[6] - 15], [p[5], p[6] + 15]]); });
        }
    }
    Repeater { model: root.parts; Word { required property var modelData; x: modelData[5] + 24; y: modelData[6] - 11; text: modelData[0] + " " + modelData[1] + "°"; font.pixelSize: 17; color: modelData[1] >= modelData[2] ? Theme.alarm : Theme.ink } }
    Micro { visible: !root.parts.length; x: 256; y: 130; text: "NO SENSORS"; font.pixelSize: 14; color: Qt.alpha(Theme.ink, 0.6) }
}
