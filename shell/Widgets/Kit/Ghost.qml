import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// The newest message typing itself out in big type, a block for the cursor. Click opens the history.
KitBase {
    id: root
    readonly property var last: Notifs.history[0] || null
    readonly property string line: last ? last.summary.slice(0, 90) : "Nobody is typing"
    property int shown: line.length
    onLineChanged: if (Theme.motionOn) { shown = 0; typist.restart(); } else shown = line.length
    art: Qt.size(440, Math.max(80, big.implicitHeight + 28)); clickable: true
    Timer { id: typist; interval: 45; repeat: true; onTriggered: if (++root.shown >= root.line.length) stop() }
    Word {      // holds the full height, so the widget doesn't grow while it types
        id: big; width: 440; wrapMode: Text.Wrap; maximumLineCount: 4; raw: root.line; maxLength: 90; font.pixelSize: 38; lineHeight: 0.95; opacity: 0.1
    }
    Word {
        width: 440; wrapMode: Text.Wrap; maximumLineCount: 4; raw: root.line.slice(0, Math.max(1, root.shown)); maxLength: 90; font.pixelSize: 38; lineHeight: 0.95
        onLineLaidOut: l => { if (l.isLast) { cur.x = l.x + l.implicitWidth + 6; cur.y = l.y + 6; } }
    }
    Rectangle { id: cur; width: 16; height: 32; color: root.tone }
    Micro { y: parent.height - 18; width: 440; raw: root.last ? root.last.app + " // " + Qt.formatTime(new Date(root.last.time), "HH:mm") : "// LINE OPEN"; maxLength: 60; font.pixelSize: 13; color: root.tone }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.panels) root.panels.history.toggle() }
}
