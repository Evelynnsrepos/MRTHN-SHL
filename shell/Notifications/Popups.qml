import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.Theme
import qs.Services
import qs.Effects
import "../Services/notifs.js" as NotifsJs

// Popup stack on the focused monitor, flush against the frame's right band: each card slides
// out from under the band, glitches once and cuts to place. Only exists while there is something to show.
PanelWindow {
    id: root
    screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) || Quickshell.screens[0]
    property bool held: false           // hidden while a panel uses the same corner (the dashboard)
    visible: !held && Notifs.popups.length > 0
    anchors { top: true; right: true }
    margins { top: 14; right: 0 }
    implicitWidth: 440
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
            Item {
              id: slot
              required property var modelData
              width: stack.width
              implicitHeight: card.implicitHeight
              clip: true
              Glitch {
                id: card
                readonly property var n: slot.modelData
                readonly property var e: Notifs.entryFor(n)
                width: stack.width
                implicitHeight: content.implicitHeight
                x: slot.width
                NumberAnimation on x { id: slide; running: false; to: 0; duration: Theme.dur(260); easing.type: Easing.OutCubic; onFinished: cut.cut(2) }

                Item {
                    anchors.fill: parent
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

                Cut { id: cut }

                Component.onCompleted: {
                    if (Theme.motionOn) slide.start(); else x = 0;
                    hit.start();
                }
                Timer { id: hit; interval: 30; onTriggered: card.hit() }
              }
            }
        }
    }
}
