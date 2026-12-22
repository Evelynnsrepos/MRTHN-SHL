import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/notifs.js" as NotifsJs

// What is playing, laid out like an item you inspect: the cover behind, a serif title plate over it,
// what comes next on a card over both.
KitBase {
    id: root
    readonly property var p: Players.current || Players.all[0] || null
    readonly property var next: Players.queue
    readonly property string cover: p ? NotifsJs.safeImage(p.trackArtUrl) : ""
    art: Qt.size(560, 330); clickable: true
    Timer { running: !!root.p && root.p.isPlaying && root.visible; interval: 1000; repeat: true; onTriggered: root.p.positionChanged() }
    Rectangle {
        y: 16; width: 330; height: 300; clip: true; color: root.dark
        Image { id: img; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: root.cover; asynchronous: true }
        // no cover: colored light, different per song
        Pen {
            visible: img.status !== Image.Ready; anchors.fill: parent; zoom: 1; deps: [root.p ? root.p.trackTitle : "", root.tone]
            pen: g => {
                const s = root.p ? (root.p.trackTitle || "").length : 0;
                for (let i = 6; i > 0; i--) { g.fillStyle = Qt.alpha(i % 2 ? root.tone : Theme.accent, 0.22); g.beginPath(); g.arc(120 + (s * 37) % 140, 80 + (s * 53) % 120, i * 34, 0, 2 * Math.PI); g.fill(); }
                g.fillStyle = Qt.alpha(Theme.bg, 0.35); for (let y = 0; y < 300; y += 4) g.fillRect(0, y, 330, 2);
            }
        }
    }
    Rectangle {
        x: 300; width: 260; height: 226; color: Theme.bg
        MText { id: title; x: 18; y: 10; width: 226; height: 92; wrapMode: Text.Wrap; maximumLineCount: 2; fontSizeMode: Text.Fit; minimumPixelSize: 20; lineHeight: 0.85; raw: root.p ? root.p.trackTitle || "Untitled" : "Nothing playing"; maxLength: 80; font.family: Theme.serif; font.pixelSize: 44 }
        Micro { x: 18; y: 112; width: 226; raw: root.p ? root.p.trackArtist || root.p.identity : ""; maxLength: 60; font.pixelSize: 13; color: Qt.alpha(Theme.ink, 0.6) }
        Seg { x: 18; y: 140; width: 224; height: 12; parts: 8; value: root.p && root.p.length > 0 ? root.p.position / root.p.length : 0; color: root.tone }
        Row {
            x: 18; y: 172; spacing: 8; visible: !!root.p
            Keycap { text: "«"; onClicked: if (root.p && root.p.canGoPrevious) root.p.previous() }
            Tag { size: 14; text: root.p && root.p.isPlaying ? "PAUSE" : "PLAY"; color: root.tone; ink: root.onTone; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.p && root.p.canTogglePlaying) root.p.togglePlaying() } }
            Keycap { text: "»"; onClicked: if (root.p && root.p.canGoNext) root.p.next() }
        }
    }
    Rectangle {
        visible: root.next.length > 0
        x: 186; y: 206; width: 224; height: 40 + Math.min(3, root.next.length) * 22; color: Qt.hsla((root.tone.hslHue + 0.42) % 1, 0.8, 0.4, 1)
        Rectangle { width: parent.width; height: 3; color: Theme.ink }
        Word { x: 12; y: 12; text: "Next up"; font.pixelSize: 12; color: "white" }
        Column { x: 12; y: 34; Repeater { model: root.next.slice(0, 3); MText { required property var modelData; width: 200; height: 22; raw: typeof modelData === "string" ? modelData : modelData.title || modelData.name || ""; maxLength: 60; font.pixelSize: 12; color: "white" } } }
    }
}
