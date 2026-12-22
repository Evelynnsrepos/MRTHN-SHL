import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/media.js" as MediaJs

// The song title as a wall of tilted type, one line solid. Click plays or pauses.
KitBase {
    id: root
    readonly property var p: Players.current || Players.all[0] || null
    readonly property string title: p ? p.trackTitle || "Untitled" : frame && frame.activeWs ? frame.activeWs.name || "Silence" : "Silence"
    art: Qt.size(440, 240); clickable: true
    Timer { running: !!root.p && root.p.isPlaying && root.visible; interval: 1000; repeat: true; onTriggered: root.p.positionChanged() }
    Rectangle {
        width: 440; height: 240; color: root.tone; clip: true
        Repeater {
            model: 8
            Word {
                required property int index
                x: -60 - index * 30; y: index * 46 - 60; rotation: -12; transformOrigin: Item.Center
                raw: (root.title.slice(0, 40) + " ").repeat(5); maxLength: 200; font.pixelSize: 46; elide: Text.ElideNone
                color: index === 4 ? root.onTone : root.tone; style: index === 4 ? Text.Normal : Text.Outline; styleColor: Qt.tint(root.tone, Qt.alpha(root.onTone, 0.45))
            }
        }
        Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: Math.min(440, t.implicitWidth + 20); height: 32; color: Theme.bg; Micro { id: t; x: 10; width: Math.min(implicitWidth, 420); anchors.verticalCenter: parent.verticalCenter; raw: root.p ? (root.p.trackArtist || root.p.identity) + " · " + MediaJs.time(root.p.position) + " / " + MediaJs.time(root.p.length) : "NOTHING PLAYING"; maxLength: 70; font.pixelSize: 13; color: root.tone } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.p && root.p.canTogglePlaying) root.p.togglePlaying() }
}
