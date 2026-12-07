import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.Theme
import qs.Services
import qs.Effects
import "../Services/notifs.js" as NotifsJs

// Popup stack, top-right of the focused monitor. Only exists while there is something to show.
PanelWindow {
    id: root
    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    visible: Notifs.popups.length > 0
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    implicitWidth: 400
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "mrthn-notifications"
    WlrLayershell.layer: WlrLayer.Overlay

    Column {
        id: stack
        width: parent.width
        spacing: 8

        Repeater {
            model: ScriptModel { values: Notifs.popups }
            Glitch {
                id: card
                required property var modelData
                readonly property var n: modelData
                readonly property var e: Notifs.entryFor(n)
                width: stack.width
                implicitHeight: content.implicitHeight

                PixelDissolve {
                    id: dissolve
                    anchors.fill: parent
                    progress: 0
                    NotificationCard {
                        id: content
                        width: parent.width
                        app: card.e.app
                        summary: card.e.summary
                        body: card.e.body
                        urgency: card.n.urgency
                        image: card.e.image
                        icon: card.e.icon
                        actions: card.n.actions.map(a => ({ text: a.text, invoke: () => a.invoke() }))
                        onActivated: {
                            const def = card.n.actions.find(a => a.identifier === "default");
                            if (def) def.invoke();
                            Notifs.dismiss(card.n);
                        }
                        onCloseRequested: Notifs.dismiss(card.n)
                    }
                }

                Timer {
                    interval: NotifsJs.timeoutFor(card.n.expireTimeout, card.n.urgency)
                    running: interval > 0 && !hover.hovered
                    onTriggered: Notifs.hidePopup(card.n)
                }
                HoverHandler { id: hover }

                Component.onCompleted: {
                    dissolve.show();
                    hit.start();
                }
                Timer { id: hit; interval: 30; onTriggered: card.hit() }
            }
        }
    }
}
