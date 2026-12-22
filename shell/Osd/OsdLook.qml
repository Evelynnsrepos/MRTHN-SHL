import QtQuick
import qs.Theme
import qs.Components

// The other volume and brightness meters (screens.meter): ammo (a counter leaning in from the
// corner), checker (squares filling up), ring (half a ring on the screen edge) and crop (a number
// cut off by its own frame). Draws the level only; Osd.qml decides when and where.
Item {
    id: root
    property string look: "ammo"
    property real level: 0
    property bool off: false
    property string word: ""
    property string icon: "sound"
    property color tone: Theme.main
    readonly property int v: Math.round(level * 100)
    readonly property string num: off ? "OFF" : v
    readonly property var size: ({ ammo: [460, 130], checker: [420, 210], ring: [250, 420], crop: [640, 300] })[look] || [340, 150]
    implicitWidth: size[0]; implicitHeight: size[1]

    Item {
        visible: root.look === "ammo"
        width: 440; height: 110; y: 10
        layer.enabled: visible; layer.smooth: true
        transform: Rotation { axis { x: 0; y: 1; z: 0 } angle: -22; origin.x: 440; origin.y: 55 }
        Micro { width: 430; y: 4; horizontalAlignment: Text.AlignRight; raw: root.word; maxLength: 48; font.pixelSize: 13; style: Text.Outline; styleColor: Theme.bg }
        Rectangle {
            y: 26; width: 440; height: 60; color: Qt.alpha(Theme.bg, 0.88)
            Rectangle { y: 57; width: 440; height: 3; color: root.tone }
            Micro { x: 14; y: 6; text: root.num; font.pixelSize: 40 }
            Row { x: 124; y: 17; spacing: 3; Repeater { model: 20; Rectangle { required property int index; width: 8; height: 25; color: Qt.alpha(Theme.ink, !root.off && index < root.v / 5 ? 1 : 0.2) } } }
            Icon { x: 372; y: 8; size: 44; name: root.icon; stroke: 2.4 }
        }
    }
    Item {
        visible: root.look === "checker"
        width: 420; height: 210
        Pen { width: 420; height: 210; deps: [root.v, root.off, root.tone]; zoom: 1; pen: g => { for (let x = 0; x < 20; x++) for (let y = x % 2; y < 10; y += 2) { const on = !root.off && x < root.v / 5; g.fillStyle = on ? (x > 16 ? Theme.accent : root.tone) : Qt.alpha(root.tone, 0.18); g.fillRect(x * 21, y * 21, 21, 21); } } }
        Rectangle { anchors.centerIn: parent; width: ck.implicitWidth + 26; height: 88; color: Theme.bg; Word { id: ck; anchors.centerIn: parent; text: root.num; font.pixelSize: 62 } }
    }
    Item {
        visible: root.look === "ring"
        width: 250; height: 420
        // the middle of the ring lies on the screen's right edge
        Pen { width: 250; height: 420; zoom: 1.5; deps: [root.v, root.off, root.tone]; pen: g => { g.lineWidth = 7; for (let i = 0; i <= 50; i++) { const a = Math.PI * 1.5 - i / 50 * Math.PI, on = !root.off && 50 - i < root.v / 2, r = on ? 205 : 178; g.strokeStyle = on ? root.tone : Qt.alpha(Theme.ink, 0.35); g.beginPath(); g.moveTo(250 + 152 * Math.cos(a), 210 + 152 * Math.sin(a)); g.lineTo(250 + r * Math.cos(a), 210 + r * Math.sin(a)); g.stroke(); } } }
        Word { x: 112; width: 130; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; fontSizeMode: Text.HorizontalFit; text: root.num; font.pixelSize: 58; style: Text.Outline; styleColor: Theme.bg }
    }
    Rectangle {
        visible: root.look === "crop"
        width: 640; height: 300; color: Theme.bg; clip: true
        Word { x: -26; y: -96; text: root.num; font.pixelSize: root.off || root.v > 99 ? 300 : 400; font.letterSpacing: -24; color: root.tone }
        Rectangle { y: 286; width: root.off ? 0 : 640 * Math.min(1, root.level); height: 14; color: Theme.ink }
        Micro { anchors { right: parent.right; rightMargin: 12 } y: 262; raw: root.word; maxLength: 40; font.pixelSize: 14; style: Text.Outline; styleColor: Theme.bg }
    }
}
