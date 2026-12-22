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
    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).
    property var pinnedScreen: null
    onVisibleChanged: pinnedScreen = visible ? screen : null
    screen: Compositor.panelScreen(pinnedScreen)
    property bool held: false           // hidden while a panel uses the same corner (the dashboard)
    visible: !held && Notifs.popups.length > 0
    // corner from config "screens.notifications.corner"; layer-shell keeps it inside the bars' reserved space
    readonly property string corner: Config.screens.notifications.corner
    anchors { top: corner.startsWith("top"); bottom: corner.startsWith("bottom"); left: corner.endsWith("Left"); right: corner.endsWith("Right") }
    margins { top: 14; bottom: 14; left: 0; right: 0 }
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
            model: ScriptModel { values: Notifs.popups.slice(0, Config.screens.notifications.max) }
            Item {
              id: slot
              required property var modelData
              required property int index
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
                    readonly property bool plain: Config.screens.toast === "message"
                    Loader { id: content; width: parent.width; sourceComponent: parent.plain ? classic : other }
                    Component {
                      id: other
                      ToastCard {
                        look: Config.screens.toast; index: slot.index
                        app: card.e.app; summary: card.e.summary; body: card.e.body; urgency: card.n.urgency
                        actions: card.n.actions.map(a => ({ text: a.text, invoke: () => a.invoke() }))
                        onActivated: card.activate()
                        onCloseRequested: card.leave(() => Notifs.dismiss(card.n))
                      }
                    }
                    Component {
                      id: classic
                      NotificationCard {
                        app: card.e.app
                        summary: card.e.summary
                        body: card.e.body
                        urgency: card.n.urgency
                        image: card.e.image
                        icon: card.e.icon
                        actions: card.n.actions.map(a => ({ text: a.text, invoke: () => a.invoke() }))
                        onActivated: card.activate()
                        onCloseRequested: card.leave(() => Notifs.dismiss(card.n))
                      }
                    }
                }

                function activate() {
                    const def = card.n.actions.find(a => a.identifier === "default");
                    if (def) def.invoke();
                    leave(() => Notifs.dismiss(card.n));
                }
                // exit: cut, slide back out to the right, then the slot folds shut and the stack closes up
                property var after: null
                function leave(fn) {
                    if (outAnim.running) return;
                    after = fn;
                    if (!Theme.motionOn) { fn(); return; }
                    cut.cut(2);
                    outAnim.start();
                }
                SequentialAnimation {
                    id: outAnim
                    NumberAnimation { target: card; property: "x"; to: slot.width; duration: Theme.dur(200); easing.type: Easing.InCubic }
                    NumberAnimation { target: slot; property: "implicitHeight"; to: 0; duration: Theme.dur(160); easing.type: Easing.InOutQuad }
                    ScriptAction { script: card.after() }
                }

                // time left, drawn as a line that burns down along the bottom edge; hovering holds it
                readonly property int timeout: NotifsJs.timeoutFor(card.n.expireTimeout, card.n.urgency, Config.timings.notification)
                Rectangle {
                    id: fuse
                    visible: card.timeout > 0
                    anchors { bottom: parent.bottom; right: parent.right }
                    height: 2
                    width: parent.width
                    color: card.n.urgency === 2 ? Theme.alarm : Theme.main
                    NumberAnimation on width {
                        id: burn
                        running: card.timeout > 0
                        paused: running && hover.hovered
                        from: card.width; to: 0
                        duration: card.timeout
                        onFinished: card.leave(() => Notifs.hidePopup(card.n))
                    }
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
