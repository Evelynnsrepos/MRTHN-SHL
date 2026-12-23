import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import "../Services/features.js" as FeaturesJs

// Notification history panel on the right edge of the focused monitor. Esc or the bar chip closes it.
PanelWindow {
    id: root
    property bool open: false
    // grouped: a header per app (newest app first), its newest message, the rest when expanded
    property var expanded: ({})
    readonly property bool grouped: Config.fileConfig.notifs.group
    readonly property var rows: {
        if (!grouped) return Notifs.history.map(n => Object.assign({ kind: "card", key: "n" + n.id }, n));
        const out = [];
        FeaturesJs.groupHistory(Notifs.history).forEach(g => {
            const open = !!expanded[g.app];
            out.push({ kind: "head", key: "h" + g.app, app: g.app, count: g.items.length, open: open, ids: g.items.map(n => n.id) });
            (open ? g.items : g.items.slice(0, 1)).forEach(n => out.push(Object.assign({ kind: "card", key: "n" + n.id }, n)));
        });
        return out;
    }
    function toggleGroup(app) { const e = Object.assign({}, expanded); e[app] = !e[app]; expanded = e; }
    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).
    property var pinnedScreen: null
    onVisibleChanged: pinnedScreen = visible ? screen : null
    screen: Compositor.panelScreen(pinnedScreen)
    visible: open || dissolve.progress > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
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
                    model: ScriptModel { values: root.rows; objectProp: "key" }
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        required property var modelData
                        width: ListView.view.width
                        implicitHeight: modelData.kind === "head" ? head.implicitHeight : card.implicitHeight
                        // group header: app, count, expand / clear the group
                        Rectangle {
                            id: head
                            visible: parent.modelData.kind === "head"
                            width: parent.width
                            implicitHeight: visible ? 26 : 0
                            color: Qt.alpha(Theme.main, 0.1)
                            Rectangle { width: 3; height: parent.height; color: Theme.main }
                            MText { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 150; raw: (head.parent.modelData.app || "").toUpperCase() + " // " + String(head.parent.modelData.count || 0).padStart(2, "0"); maxLength: 60; font.family: Theme.micro; color: Theme.main }
                            Row {
                                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                                spacing: 4
                                Chip { visible: (head.parent.modelData.count || 0) > 1; label: head.parent.modelData.open ? "FOLD" : "ALL " + head.parent.modelData.count; onClicked: root.toggleGroup(head.parent.modelData.app) }
                                Chip { label: "CLEAR"; onClicked: (head.parent.modelData.ids || []).forEach(id => Notifs.remove(id)) }
                            }
                        }
                    NotificationCard {
                        id: card
                        readonly property var modelData: parent.modelData
                        visible: modelData.kind === "card"
                        width: parent.width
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
