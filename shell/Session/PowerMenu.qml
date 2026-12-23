import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects

// Power / session menu as one ASSERT ring: each action is a segment. Lock runs at once;
// the others arm first (segment turns red, "ASSERT: <ACTION>?") and need a second Enter/click.
// Keys: arrows or 1-5 pick, Enter confirms, Esc steps back / closes.
PanelWindow {
    id: root
    property bool open: false
    property int current: 0
    property string asserting: ""          // action waiting for confirmation
    property real draw: 0                  // 0..1, the ring drawing itself in

    readonly property var items: [
        { action: "lock", label: "Lock", code: "S-01" },
        { action: "suspend", label: "Suspend", code: "S-02" },
        { action: "shutdown", label: "Shut down", code: "S-03" },
        { action: "reboot", label: "Reboot", code: "S-04" },
        { action: "logout", label: "Log out", code: "S-05" }
    ]
    readonly property real seg: 360 / items.length
    readonly property real gap: 3

    // Shown on the focused screen, then held there while visible (see Compositor.panelScreen).

    property var pinnedScreen: null

    onVisibleChanged: pinnedScreen = visible ? screen : null

    screen: Compositor.panelScreen(pinnedScreen)
    visible: open || draw > 0
    mask: open ? null : gone            // on its way out it must not catch clicks meant for the windows
    Region { id: gone }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "mrthn-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function toggle() { open = !open; }
    function pick(i) {
        current = i;
        const a = items[i].action;
        if (a === "lock" || asserting === a) { cut.cut(2); open = false; Session.run(a); return; }
        asserting = a;
        cut.cut(2);
        glitch.hit();
        head.play();
    }
    function back() { if (asserting) asserting = ""; else open = false; }

    onOpenChanged: {
        if (open) { asserting = ""; current = 0; drawAnim.to = 1; drawAnim.duration = Theme.dur(420); drawAnim.restart(); head.play(); keys.forceActiveFocus(); }
        else { drawAnim.to = 0; drawAnim.duration = Theme.dur(200); drawAnim.restart(); }
    }
    NumberAnimation { id: drawAnim; target: root; property: "draw"; easing.type: Easing.OutCubic }

    // Dim backdrop; click outside the ring closes it.
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg, 0.78 * root.draw)
        MouseArea { anchors.fill: parent; onClicked: root.open = false }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.open
        Keys.onEscapePressed: root.back()
        Keys.onLeftPressed: { root.asserting = ""; root.current = (root.current + root.items.length - 1) % root.items.length; }
        Keys.onRightPressed: { root.asserting = ""; root.current = (root.current + 1) % root.items.length; }
        Keys.onUpPressed: { root.asserting = ""; root.current = (root.current + root.items.length - 1) % root.items.length; }
        Keys.onDownPressed: { root.asserting = ""; root.current = (root.current + 1) % root.items.length; }
        Keys.onReturnPressed: root.pick(root.current)
        Keys.onEnterPressed: root.pick(root.current)
        Keys.onPressed: event => {
            const n = parseInt(event.text);
            if (n >= 1 && n <= root.items.length) { root.pick(n - 1); event.accepted = true; }
        }
    }

    // texture: lattice and hairline banks either side
    MarkGrid { anchors.fill: parent; color: Theme.palette.blue; opacity: 0.3 * root.draw }
    RuleBank { id: bankA; x: 0; y: root.height * 0.18; width: root.width * 0.28; rows: 10; seed: 21; color: Qt.alpha(Theme.palette.blue, 0.7) }
    RuleBank { id: bankB; x: root.width * 0.72; y: root.height * 0.62; width: root.width * 0.28; rows: 10; seed: 4; from: "right"; color: Qt.alpha(Theme.main, 0.45) }
    Connections { target: root; function onOpenChanged() { if (root.open) { bankA.play(80, 600); bankB.play(160, 600); } } }

    // the defrag ring turns behind the menu; arming an action resolves it into one solid donut
    DefragRing {
        anchors.centerIn: parent
        width: Math.min(root.width, root.height) * 0.3 * 2 * 1.62; height: width
        opacity: root.draw * 0.55
        color: Qt.alpha(Theme.ink, 0.6)
        lit: root.asserting ? Theme.alarm : Theme.main
        lit2: Theme.palette.blue
        inner: 0.78
        solid: root.asserting ? 1 : 0
        Behavior on solid { NumberAnimation { duration: Theme.dur(Theme.tSlow); easing.type: Easing.OutQuart } }
    }

    Glitch {
        id: glitch
        readonly property real r: Math.min(root.width, root.height) * 0.3
        anchors.centerIn: parent
        width: r * 2 + 260; height: r * 2 + 120
        opacity: Math.min(1, root.draw * 1.5)

        // outer hairline
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: root.asserting ? Theme.alarm : Theme.palette.blue
                strokeWidth: 2
                PathAngleArc { centerX: glitch.width / 2; centerY: glitch.height / 2; radiusX: glitch.r * 1.2; radiusY: glitch.r * 1.2; startAngle: -90; sweepAngle: 360 * root.draw }
            }
        }

        // segments
        Repeater {
            model: root.items
            Item {
                id: segItem
                required property var modelData
                required property int index
                readonly property bool active: index === root.current
                readonly property bool armed: root.asserting === modelData.action
                readonly property real mid: -90 + index * root.seg + root.seg / 2
                anchors.fill: parent

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: segItem.armed ? Theme.alarm : (segItem.active ? Theme.ink : Theme.palette.blue)
                        strokeWidth: segItem.active ? glitch.r * 0.3 : glitch.r * 0.24
                        capStyle: ShapePath.FlatCap
                        PathAngleArc {
                            centerX: glitch.width / 2; centerY: glitch.height / 2
                            radiusX: glitch.r * 0.92; radiusY: glitch.r * 0.92
                            startAngle: -90 + segItem.index * root.seg + root.gap
                            sweepAngle: (root.seg - root.gap * 2) * root.draw
                        }
                    }
                }

                MText {
                    readonly property real rad: segItem.mid * Math.PI / 180
                    readonly property real lr: glitch.r * 1.32
                    x: glitch.width / 2 + Math.cos(rad) * lr - (Math.cos(rad) < -0.2 ? implicitWidth : Math.cos(rad) > 0.2 ? 0 : implicitWidth / 2)
                    y: glitch.height / 2 + Math.sin(rad) * lr - implicitHeight / 2
                    text: segItem.modelData.code + " " + segItem.modelData.label.toUpperCase() + (segItem.armed ? " // ARMED" : "")
                    font.family: Theme.micro; font.pixelSize: 12
                    color: segItem.armed ? Theme.alarm : (segItem.active ? Theme.main : Theme.ink)
                }
            }
        }

        // pointer input on the ring: angle picks the segment
        MouseArea {
            anchors.centerIn: parent
            width: glitch.r * 2.3; height: width
            hoverEnabled: true
            function segAt(mx, my) {
                const dx = mx - width / 2, dy = my - height / 2;
                const d = Math.sqrt(dx * dx + dy * dy);
                if (d < glitch.r * 0.7 || d > glitch.r * 1.15) return -1;
                const deg = (Math.atan2(dy, dx) * 180 / Math.PI + 90 + 360) % 360;
                return Math.floor(deg / root.seg);
            }
            onPositionChanged: mouse => { const i = segAt(mouse.x, mouse.y); if (i >= 0 && i !== root.current) { root.asserting = ""; root.current = i; } }
            onClicked: mouse => { const i = segAt(mouse.x, mouse.y); if (i >= 0) root.pick(i); }
            cursorShape: Qt.PointingHandCursor
        }

        // dashed inner ring, turning slowly
        Shape {
            anchors.centerIn: parent
            width: glitch.r * 1.3; height: width
            preferredRendererType: Shape.CurveRenderer
            RotationAnimation on rotation { running: root.open && Theme.motionOn; from: 0; to: 360; duration: 30000; loops: Animation.Infinite }
            ShapePath {
                fillColor: "transparent"
                strokeColor: root.asserting ? Theme.alarm : Qt.alpha(Theme.ink, 0.5)
                strokeWidth: 1
                strokeStyle: ShapePath.DashLine
                dashPattern: [3, 5]
                PathAngleArc { centerX: glitch.r * 0.65; centerY: glitch.r * 0.65; radiusX: glitch.r * 0.64; radiusY: glitch.r * 0.64; startAngle: 0; sweepAngle: 360 }
            }
        }

        // center text
        Column {
            anchors.centerIn: parent
            spacing: 4
            ScrambleText {
                id: head
                anchors.horizontalCenter: parent.horizontalCenter
                rotation: root.asserting ? -6 : 0
                target: root.asserting ? "ASSERT:" : "SESSION"
                font.family: Theme.headline; font.weight: Font.Black
                font.pixelSize: glitch.r * 0.26
                font.variableAxes: ({ "wdth": 125 })
                color: root.asserting ? Theme.alarm : Theme.main
            }
            Headline {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.items[root.current].label + (root.asserting ? "?" : "")
                font.pixelSize: glitch.r * 0.14
                color: Theme.ink
            }
            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.asserting ? "ENTER AGAIN // CONFIRM   ESC // ABORT" : "1-5 OR ARROWS // ENTER"
                font.family: Theme.micro; font.pixelSize: 11
                color: root.asserting ? Theme.alarm : Qt.alpha(Theme.ink, 0.7)
            }
            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Session.simulated
                text: "PREVIEW // POWER ACTIONS SIMULATED"
                font.family: Theme.micro; font.pixelSize: 10
                color: Theme.alarm
            }
        }
    }

    MText {
        anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
        opacity: root.draw
        text: root.asserting ? "—Power state change requested. Confirm to proceed.—" : "—Session control. Select an action.—"
        font.pixelSize: 12
    }

    Cut { id: cut }
    // one or two frames of a pattern flash as it opens, the video's hard-cut punctuation
    Interstitial { id: openFlash; Connections { target: root; function onOpenChanged() { if (root.open) openFlash.flash(); } } }
}
