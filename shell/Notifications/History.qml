import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Notification history panel on the right edge of the focused monitor. Esc or the bar chip closes it.
PanelWindow {
    id: root
    property bool open: false
    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: open || dissolve.progress > 0
    anchors { top: true; right: true; bottom: true }
    margins { top: 8; right: 8; bottom: 8 }
    implicitWidth: 440
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "mrthn-history"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    onOpenChanged: {
        if (open) { Notifs.markRead(); dissolve.show(); }
        else dissolve.hide();
    }

    PixelDissolve {
        id: dissolve
        anchors.fill: parent
        progress: 0
        block: 14

        Frame {
            anchors.fill: parent
            focus: root.open
            Keys.onEscapePressed: root.open = false

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Headline { text: "Transmissions"; font.pixelSize: 26; color: Theme.main }
                    MText { text: "记录"; font.family: Theme.cjk; font.pixelSize: 14; Layout.alignment: Qt.AlignBottom }
                    Item { Layout.fillWidth: true }
                    MText { text: String(Notifs.history.length).padStart(3, "0"); font.family: Theme.micro; color: Theme.main }
                }

                RowLayout {
                    spacing: 6
                    Chip { label: Notifs.dnd ? "DND ON" : "DND OFF"; selected: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
                    Chip { label: "CLEAR ALL"; onClicked: Notifs.clearAll() }
                    Item { Layout.fillWidth: true }
                    Chip { label: "CLOSE"; onClicked: root.open = false }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: ScriptModel { values: Notifs.history; objectProp: "id" }
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: NotificationCard {
                        required property var modelData
                        width: ListView.view.width
                        app: modelData.app
                        summary: modelData.summary
                        body: modelData.body
                        urgency: modelData.urgency
                        time: modelData.time
                        image: modelData.image
                        icon: modelData.icon
                        showTime: true
                        onCloseRequested: Notifs.remove(modelData.id)
                    }

                    MText {
                        anchors.centerIn: parent
                        visible: Notifs.history.length === 0
                        text: "NO SIGNAL"
                        font.family: Theme.micro
                        color: Qt.alpha(Theme.ink, 0.5)
                    }
                }
            }
        }
        Scanlines { anchors.fill: parent; strength: 0.12 }
    }
}
