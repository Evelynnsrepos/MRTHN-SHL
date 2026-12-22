import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// The focus timer in its big pill, with what comes next. Click starts or pauses, scroll sets the
// minutes, right click resets.
KitBase {
    id: root
    readonly property bool rest: FocusTimer.phase === "break"
    readonly property color hue: rest ? Theme.accent : root.tone
    art: Qt.size(290, 124); clickable: true
    Rectangle {
        width: 236; height: 78; radius: 39; color: Qt.alpha(Theme.bg, 0.55); border.width: 4; border.color: FocusTimer.paused ? Qt.alpha(Theme.ink, 0.4) : Theme.ink
        Micro { anchors.centerIn: parent; text: FocusTimer.text; font.pixelSize: 48; color: parent.border.color }
    }
    Seg { y: 88; width: 236; height: 8; parts: 5; value: FocusTimer.progress; color: root.hue }
    Micro {
        y: 103; font.pixelSize: 14; color: root.hue
        text: FocusTimer.phase === "idle" ? "CLICK TO START" : FocusTimer.paused ? "PAUSED" : root.rest ? "BREAK · THEN FREE" : "FOCUS · THEN BREAK " + String(FocusTimer.breakMinutes).padStart(2, "0") + ":00"
    }
    Rectangle { visible: FocusTimer.phase !== "idle"; x: 248; y: 20; width: 36; height: 36; radius: 18; color: root.hue; Word { anchors.centerIn: parent; text: root.rest ? "Z" : "!"; font.pixelSize: 22; color: root.onTone } }
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
        onClicked: e => e.button === Qt.RightButton ? FocusTimer.reset() : FocusTimer.toggle()
        onWheel: e => FocusTimer.setMinutes(FocusTimer.minutes + (e.angleDelta.y > 0 ? 5 : -5))
    }
}
