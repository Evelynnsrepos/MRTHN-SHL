import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// SECTOR // RULES: each workspace of this monitor as a rule bank, one line per window; a line's length
// is how long the window has been open (since the shell first saw it). The focused window's line is lit.
KitBase {
    id: root
    readonly property var wss: frame ? frame.workspaces : []
    property var seen: ({})
    property real now: Date.now()
    title: "SECTOR // RULES"
    note: "WIN " + String(Compositor.windowCount).padStart(3, "0")
    bodyHeight: Math.max(60, col.implicitHeight)
    Timer { interval: 30000; repeat: true; running: root.visible; onTriggered: root.now = Date.now() }
    function age(id) {
        if (seen[id] === undefined) seen[id] = Date.now();
        return Math.max(1, now - seen[id]);
    }
    Column {
        id: col
        width: parent.width
        spacing: 10
        Repeater {
            model: root.wss
            Column {
                id: ws
                required property var modelData
                readonly property var wins: Compositor.windowsFor(modelData.id)
                width: col.width
                spacing: 3
                MText {
                    raw: ((ws.modelData.name || "SECTOR") + " // " + String(ws.modelData.idx).padStart(2, "0")).toUpperCase()
                    maxLength: 40
                    font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 13
                    color: ws.modelData.isActive ? Theme.main : Theme.ink
                }
                Repeater {
                    model: ws.wins
                    Rectangle {
                        required property var modelData
                        // log scale: a minute is short, a day is the full width
                        width: Math.max(12, ws.width * Math.min(1, Math.log(root.age(modelData.id) / 60000 + 1) / Math.log(1441)))
                        height: 3
                        color: modelData.isFocused ? Theme.main : Qt.alpha(Theme.ink, 0.25)
                    }
                }
            }
        }
    }
}
