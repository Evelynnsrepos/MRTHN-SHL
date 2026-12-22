import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import Quickshell.Bluetooth
import "../../Services/kit.js" as KitJs

// Bluetooth devices on a sweep, connected ones in the inner rings with their battery. The arm is the
// second hand. Click opens the links panel.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Seconds; enabled: Theme.motionOn }
    readonly property var devices: Bluetooth.devices.values.filter(d => d.connected || d.paired).sort((a, b) => b.connected - a.connected).slice(0, 7)
    art: Qt.size(320, 300); clickable: true
    Repeater { model: [140, 95, 50]; Rectangle { required property int modelData; x: 150 - modelData; y: 150 - modelData; width: 2 * modelData; height: width; radius: modelData; color: "transparent"; border.color: Qt.alpha(root.tone, 0.5) } }
    Pen {
        width: 300; height: 300; zoom: root.zoom; deps: [root.tone]; rotation: clk.date.getSeconds() * 6
        pen: g => { g.fillStyle = Qt.alpha(root.tone, 0.3); g.beginPath(); g.moveTo(150, 150); g.arc(150, 150, 140, -Math.PI / 2 - 0.9, -Math.PI / 2); g.fill(); g.strokeStyle = root.tone; g.lineWidth = 3; g.beginPath(); g.moveTo(150, 150); g.lineTo(150, 10); g.stroke(); }
    }
    Repeater {
        model: root.devices.length
        Item {
            id: dev
            required property int index
            readonly property var d: root.devices[index]
            readonly property real a: index * 2.4 + 0.6
            readonly property real r: d && d.connected ? 62 + 20 * KitJs.rnd(index) : 112
            x: 150 + r * Math.cos(a); y: 150 + r * Math.sin(a)
            Rectangle { x: -8; y: -8; width: 16; height: 16; radius: 8; color: dev.d && dev.d.connected ? Theme.accent : "transparent"; border.color: Theme.accent; border.width: 2 }
            Micro { x: 14; y: -8; width: Math.min(implicitWidth, 320 - dev.x - 14); raw: dev.d ? (dev.d.name || "?") + (dev.d.batteryAvailable ? " " + Math.round(dev.d.battery * 100) + "%" : "") : ""; maxLength: 24; font.pixelSize: 12; color: dev.d && dev.d.connected ? Theme.ink : Qt.alpha(Theme.ink, 0.55) }
        }
    }
    Micro { visible: !root.devices.length; width: 300; y: 172; horizontalAlignment: Text.AlignHCenter; text: Bluetooth.defaultAdapter ? "NOTHING PAIRED" : "NO BLUETOOTH"; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.7) }
    MouseArea { width: 300; height: 300; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels) root.panels.links.toggle() }
}
