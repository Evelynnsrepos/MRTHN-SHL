import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/layout.js" as LayoutJs

// The workspace you are on as a solid rank card with its number in kanji. Scroll switches.
KitBase {
    id: root
    readonly property var ws: frame ? frame.activeWs : null
    readonly property int wins: ws ? Compositor.windowsFor(ws.id).length : 0
    art: Qt.size(220, 264); clickable: true
    Rectangle { width: 220; height: 264; color: root.tone }
    Word { x: 12; y: 10; width: 196; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; raw: root.ws ? root.ws.name || "Sector" : "Nowhere"; maxLength: 24; font.pixelSize: 26; color: root.onTone }
    Micro { x: 12; y: 42; text: root.wins + (root.wins === 1 ? " WINDOW" : " WINDOWS") + (root.frame ? " · " + root.frame.output : ""); font.pixelSize: 13; color: root.onTone }
    // as long as the workspace's place among this monitor's
    Rectangle { y: 64; height: 4; color: root.onTone; width: root.ws && root.frame ? 220 * root.ws.idx / Math.max(1, root.frame.workspaces.length) : 0; Behavior on width { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutCubic } } }
    MText { anchors.horizontalCenter: parent.horizontalCenter; y: 62; width: 200; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; text: root.ws ? LayoutJs.cjkNumber(root.ws.idx) : ""; font.family: Theme.kanji; font.pixelSize: 150; color: root.onTone }
    Repeater { model: [[14, 82], [206, 82], [14, 250], [206, 250]]; Plus { required property var modelData; x: modelData[0]; y: modelData[1]; color: root.onTone } }
    MouseArea {
        anchors.fill: parent
        onWheel: e => { const l = root.frame.workspaces, i = l.findIndex(w => w.isActive) + (e.angleDelta.y > 0 ? -1 : 1); if (l[i]) Compositor.focusWorkspace(l[i]); }
    }
}
