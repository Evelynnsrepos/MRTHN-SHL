import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components

// The focus timer in its pill. Click: start or pause; wheel: minutes (while idle); right click: reset.
WidgetBase {
    id: root
    readonly property color tone: FocusTimer.phase === "break" ? Theme.accent : FocusTimer.paused ? Qt.alpha(Theme.ink, 0.5) : Theme.ink
    implicitWidth: pill.width; implicitHeight: pill.height
    Rectangle {
        id: pill
        width: vertical ? thick - 8 : txt.implicitWidth + 26; height: vertical ? 20 : Math.min(28, thick - 8)
        radius: height / 2
        color: "transparent"
        border.color: root.tone; border.width: 2
        Rectangle {     // how far along, inside the pill's foot
            visible: FocusTimer.phase !== "idle"
            x: pill.radius; y: pill.height - 5; height: 2
            width: (pill.width - 2 * pill.radius) * FocusTimer.progress; color: Theme.main
        }
        MText { id: txt; anchors.centerIn: parent; text: FocusTimer.text; font.family: Theme.micro; font.pixelSize: vertical ? 9 : 16; color: root.tone }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? FocusTimer.reset() : FocusTimer.toggle()
        onWheel: e => FocusTimer.setMinutes(FocusTimer.minutes + (e.angleDelta.y > 0 ? 5 : -5))
    }
}
