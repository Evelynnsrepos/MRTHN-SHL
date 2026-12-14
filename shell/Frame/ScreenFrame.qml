import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components

// Marks that frame the working area of a monitor (screens.frame): corners, ruler ticks, a hairline
// outline, edge crosshairs, or letterbox rules with the monitor's name and size. They sit in the
// outer gap around your windows, so they never cover a window. Click-through, top layer.
PanelWindow {
    id: root
    required property var frame
    screen: frame.screen
    readonly property string look: Config.screens.frame
    visible: look !== "none"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "mrthn-screenframe"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property color ink: Qt.alpha(Theme.main, 0.7)
    // the working area, inset to the middle of niri's outer gap
    readonly property int inset: 4
    Item {
        id: area
        x: root.frame.reserved("left") + root.inset
        y: root.frame.reserved("top") + root.inset
        width: root.width - x - root.frame.reserved("right") - root.inset
        height: root.height - y - root.frame.reserved("bottom") - root.inset

        // corners: every look but letterbox has them; "corners" draws them long
        Repeater {
            model: root.look === "letterbox" ? 0 : 4
            Item {
                required property int index
                readonly property bool r: index % 2 === 1
                readonly property bool b: index > 1
                readonly property int arm: root.look === "corners" ? 44 : 14
                x: r ? area.width - arm : 0; y: b ? area.height - arm : 0
                width: arm; height: arm
                Rectangle { x: parent.r ? parent.arm - 2 : 0; width: 2; height: parent.arm; color: Theme.main }
                Rectangle { y: parent.b ? parent.arm - 2 : 0; width: parent.arm; height: 2; color: Theme.main }
            }
        }

        // outline: a hairline all round
        Rectangle {
            visible: root.look === "outline"
            anchors.fill: parent
            color: "transparent"; border.color: Qt.alpha(Theme.main, 0.35); border.width: 1
        }

        // ticks: a ruler along each edge, every 40 px, longer every 200
        Repeater {
            model: root.look === "ticks" ? Math.max(0, Math.floor(area.width / 40) - 1) : 0
            Item {
                required property int index
                readonly property int len: (index + 1) % 5 === 0 ? 8 : 4
                x: (index + 1) * 40; width: 1; height: area.height
                Rectangle { width: 1; height: parent.len; color: root.ink }
                Rectangle { y: parent.height - parent.len; width: 1; height: parent.len; color: root.ink }
            }
        }
        Repeater {
            model: root.look === "ticks" ? Math.max(0, Math.floor(area.height / 40) - 1) : 0
            Item {
                required property int index
                readonly property int len: (index + 1) % 5 === 0 ? 8 : 4
                y: (index + 1) * 40; height: 1; width: area.width
                Rectangle { height: 1; width: parent.len; color: root.ink }
                Rectangle { x: parent.width - parent.len; height: 1; width: parent.len; color: root.ink }
            }
        }

        // crosshair: a small cross at the middle of each edge
        Repeater {
            model: root.look === "crosshair" ? 4 : 0
            Item {
                required property int index
                x: index === 0 || index === 1 ? area.width / 2 : index === 2 ? 0 : area.width
                y: index === 2 || index === 3 ? area.height / 2 : index === 0 ? 0 : area.height
                Rectangle { x: -8; width: 17; height: 1; color: Theme.main }
                Rectangle { y: -8; width: 1; height: 17; color: Theme.main }
            }
        }

        // letterbox: rules top and bottom with the monitor's name and size in the corners
        Repeater {
            model: root.look === "letterbox" ? 2 : 0
            Item {
                required property int index
                y: index === 0 ? 0 : area.height - 2
                width: area.width; height: 2
                Rectangle { width: parent.width; height: 2; color: Theme.main }
                MText {
                    x: 0; y: parent.index === 0 ? 4 : -height - 2
                    raw: parent.index === 0 ? (root.screen ? root.screen.name : "") : (root.screen ? root.screen.width + "×" + root.screen.height : "")
                    maxLength: 40
                    font.family: Theme.micro; font.pixelSize: 10; color: root.ink
                }
                MText {
                    x: parent.width - width; y: parent.index === 0 ? 4 : -height - 2
                    raw: parent.index === 0 ? Config.wsLabel(root.frame.activeWs ? root.frame.activeWs.name : "", root.frame.activeWs ? root.frame.activeWs.idx : 0).toUpperCase() : Compositor.kind.toUpperCase()
                    maxLength: 40
                    font.family: Config.wsKanji ? Theme.kanji : Theme.micro; font.pixelSize: 10; color: root.ink
                }
            }
        }
    }
}
