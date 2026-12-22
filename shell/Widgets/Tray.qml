import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// System tray icons. Left click activates, right click (or a menu-only item) opens its menu, middle = secondary.
// The menu is drawn by the shell (a themed pop-up) rather than as a Qt platform menu, which needs a
// QApplication the shell doesn't run. Submenus open in place, with a back row on top.
WidgetBase {
    id: root
    show: SystemTray.items.values.length > 0      // an empty one would leave an empty plate
    implicitWidth: g.implicitWidth; implicitHeight: g.implicitHeight
    // which side of the bar the pop-up opens on: Edge has `which`, the dock window `edge`
    readonly property string side: edge ? (edge.which || edge.edge || "top") : "top"

    property var menuItem: null          // the tray item whose menu is open
    property Item menuAnchor: null
    property var trail: []                // submenu entries opened, deepest last
    function openMenu(item, icon) {
        trail = [];
        menuAnchor = icon;
        menuItem = item;
        OnePopup.show(root, host.inside);
    }
    function closeMenu() { menuItem = null; trail = []; OnePopup.drop(root); }
    Connections { target: OnePopup; function onChainChanged() { if (root.menuItem && !OnePopup.has(root)) root.closeMenu(); } }

    Grid {
        id: g
        rows: root.vertical ? 0 : 1
        columns: root.vertical ? 1 : 0
        spacing: 6
        Repeater {
            model: SystemTray.items
            IconImage {
                id: trayIcon
                required property var modelData
                implicitSize: 16
                source: modelData.icon
                asynchronous: true
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        const item = trayIcon.modelData;
                        if (mouse.button === Qt.MiddleButton) item.secondaryActivate();
                        else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            if (item.hasMenu) {
                                if (root.menuItem === item) root.closeMenu();
                                else root.openMenu(item, trayIcon);
                            }
                        } else item.activate();
                    }
                    onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y / 120, false)
                }
            }
        }
    }

    // the item went away (app quit) while its menu was open
    Connections {
        target: SystemTray.items
        function onValuesChanged() { if (root.menuItem && SystemTray.items.values.indexOf(root.menuItem) < 0) root.closeMenu(); }
    }

    // one opener per open level: letting go of a parent menu would drop the submenu entries under it
    QsMenuOpener { id: opener; menu: root.menuItem ? root.menuItem.menu : null }
    Instantiator {
        id: subs
        model: root.trail
        QsMenuOpener { required property var modelData; menu: modelData }
    }
    readonly property var shownEntries: trail.length && subs.count === trail.length ? subs.objectAt(trail.length - 1).children : opener.children

    PopupWindow {
        visible: !!root.menuItem && !!root.menuAnchor
        onVisibleChanged: if (!visible) root.closeMenu()
        anchor.item: root.menuAnchor
        anchor.edges: root.side === "bottom" ? Edges.Top : root.side === "left" ? Edges.Right : root.side === "right" ? Edges.Left : Edges.Bottom
        anchor.gravity: anchor.edges
        // a little past the icon, so the menu clears the bar
        anchor.rect: root.menuAnchor ? Qt.rect(-10, -10, root.menuAnchor.width + 20, root.menuAnchor.height + 20) : Qt.rect(0, 0, 1, 1)
        grabFocus: true
        color: "transparent"
        implicitWidth: 260
        implicitHeight: list.implicitHeight + 16
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.bg, 0.96)
            border.color: Qt.alpha(Theme.main, 0.5)
            Rectangle { width: parent.width; height: 2; color: Theme.main; y: root.side === "bottom" ? parent.height - 2 : 0 }
            focus: true
            Keys.onEscapePressed: root.closeMenu()
            Column {
                id: list
                x: 8; y: 8
                width: parent.width - 16
                // back row inside a submenu
                Row_ {
                    visible: root.trail.length > 0
                    label: "‹ " + (root.trail.length ? root.trail[root.trail.length - 1].text : "")
                    onPick: root.trail = root.trail.slice(0, -1)
                }
                Repeater {
                    model: root.shownEntries
                    Item {
                        id: entry
                        required property var modelData
                        width: list.width
                        implicitHeight: modelData.isSeparator ? 9 : row.implicitHeight
                        Rectangle { visible: entry.modelData.isSeparator; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Qt.alpha(Theme.main, 0.35) }
                        Row_ {
                            id: row
                            visible: !entry.modelData.isSeparator
                            width: parent.width
                            label: entry.modelData.text
                            icon: entry.modelData.icon
                            on: entry.modelData.enabled
                            check: entry.modelData.buttonType === QsMenuButtonType.None ? -1 : entry.modelData.checkState === Qt.Checked ? 1 : 0
                            radio: entry.modelData.buttonType === QsMenuButtonType.RadioButton
                            more: entry.modelData.hasChildren
                            onPick: {
                                if (entry.modelData.hasChildren) root.trail = root.trail.concat([entry.modelData]);
                                else { entry.modelData.triggered(); root.closeMenu(); }
                            }
                        }
                    }
                }
            }
        }
    }

    // one menu row: optional check/radio mark, icon, label, › for a submenu
    component Row_: Rectangle {
        id: r
        property string label: ""
        property string icon: ""
        property bool on: true
        property int check: -1               // -1 none, 0 off, 1 on
        property bool radio: false
        property bool more: false
        signal pick()
        width: parent ? parent.width : 0
        implicitHeight: 26
        color: hover.hovered && on ? Qt.alpha(Theme.main, 0.18) : "transparent"
        Rectangle { visible: hover.hovered && r.on; width: 2; height: parent.height; color: Theme.accent }
        Row {
            id: rowIn
            x: 8; anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Rectangle {
                visible: r.check >= 0
                anchors.verticalCenter: parent.verticalCenter
                width: 10; height: 10; radius: r.radio ? 5 : 0
                color: r.check === 1 ? Theme.accent : "transparent"
                border.color: Theme.main
            }
            IconImage {
                visible: r.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 14
                source: r.icon
                asynchronous: true
            }
            MText {
                anchors.verticalCenter: parent.verticalCenter
                width: r.width - 40 - (r.check >= 0 ? 18 : 0) - (r.icon !== "" ? 22 : 0)
                // drop the app's keyboard-mnemonic underscores ("_Quit"), keep doubled ones as one
                raw: r.label.replace(/__/g, "\u0001").replace(/_/g, "").replace(/\u0001/g, "_")
                maxLength: 80
                font.pixelSize: 12
                color: r.on ? Theme.ink : Qt.alpha(Theme.ink, 0.35)
            }
        }
        MText {
            visible: r.more
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: "›"; color: Theme.main; font.pixelSize: 13
        }
        HoverHandler { id: hover }
        TapHandler { enabled: r.on; onTapped: r.pick() }
    }
}
