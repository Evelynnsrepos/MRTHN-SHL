import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Effects
import qs.Components
import "../Services/sys.js" as SysJs
import "../Services/layout.js" as LayoutJs

// One screen edge from the layout: start/center/end widget slots in one of four styles.
//   band     the Marathon frame: a black band flush to the edge, hairline on the inside
//   bar      a plain bar, opacity from the config
//   floating a bar held off the edge by `margin`, with an outline
//   islands  transparent; each non-empty slot is its own floating pill
// autohide "hover": a 2 px strip that opens while the pointer is on it.
// look (horizontal edges): plain, or a bar look drawn over the style: plate (solid, a heavy rule
// under it; widgets become label plates), wire (a hairline with registration squares), slant
// (islands as slanted pieces), ruler (a measured scale along the inner edge), console (a micro
// telemetry line on top of a two-tier bar).
// The other looks draw in BarLook.qml and may reach past the bar's own thickness (LayoutJs.OVERHANG)
// over your windows; that part lets every click through. hud keeps the space its plates take.
// Every widget sits on a plate picked apart from the look (BarWidget.qml).
// On the left and right edges the same drawings are turned a quarter (`stage`); widgets stand upright
// there or lie sideways (`turn`, for the edge or one widget).
// When an edge is too short for its widgets (a portrait monitor, a side bar), the ones that don't fit
// go behind a ⋯ chip that opens them in a menu, from the wider side first: the end slot's from the
// left (its last one, the clock, stays), the start slot's from the right (its first one stays), then the centre.
PanelWindow {
    id: root
    required property var frame
    required property string which
    readonly property var spec: frame.edges[which]
    readonly property bool vertical: which === "left" || which === "right"
    readonly property string style: spec.style
    readonly property int size: spec.size
    readonly property int gap: style === "floating" || style === "islands" ? spec.margin : 0
    readonly property bool autohide: spec.autohide === "hover"
    property bool revealed: false
    property int holds: 0               // open media cards: don't hide away under them
    readonly property bool open: !autohide || revealed
    readonly property bool band: style === "band"
    readonly property string look: spec.look || "plain"
    // the side the drawings think they are on: turned a quarter clockwise, "bottom" lands on the left
    readonly property string face: which === "left" ? "bottom" : which === "right" ? "top" : which

    readonly property int over: autohide && !revealed ? 0 : LayoutJs.OVERHANG[look] || 0
    readonly property int full: size + over
    readonly property bool floats: look === "hud"
    // looks that leave the desktop visible around them
    readonly property bool clear: ["hud", "lean", "shingle", "cable", "stairs"].indexOf(look) >= 0
    readonly property bool edgeToEdge: ["shingle", "breaking", "stairs"].indexOf(look) >= 0
    readonly property int wireY: 12
    readonly property int wireDip: Math.round(full / 2) + 2

    screen: frame.screen
    visible: style !== "none"
    anchors { top: which !== "bottom"; bottom: which !== "top"; left: which !== "right"; right: which !== "left" }
    margins { top: anchors.top ? gap : 0; bottom: anchors.bottom ? gap : 0; left: anchors.left ? gap : 0; right: anchors.right ? gap : 0 }
    implicitHeight: vertical ? 0 : (open ? full : 2)
    implicitWidth: vertical ? (open ? full : 2) : 0
    exclusionMode: autohide || over ? ExclusionMode.Normal : ExclusionMode.Auto
    exclusiveZone: autohide ? 0 : floats ? size + 10 : size       // hud plates start 10 px down
    mask: over && !autohide ? hits : null
    Region {
        id: hits
        item: root.floats ? null : strip
        Region { item: root.floats && startSlot.visible ? startSlot : null }
        Region { item: root.floats && centerSlot.visible ? centerSlot : null }
        Region { item: root.floats && endSlot.visible ? endSlot : null }
        Region { item: more.visible ? more : null }
    }
    Item {
        id: strip
        width: root.vertical ? root.size : parent.width; height: root.vertical ? parent.height : root.size
        x: root.which === "right" ? parent.width - width : 0; y: root.which === "bottom" ? parent.height - height : 0
    }
    color: band && !clear && !over ? Theme.bg : "transparent"
    WlrLayershell.namespace: "mrthn-frame"
    // a floating HUD lies over the window markers too, but never over a fullscreen window
    readonly property bool fullscreen: !!ToplevelManager.activeToplevel && ToplevelManager.activeToplevel.fullscreen
    WlrLayershell.layer: autohide || (floats && !fullscreen) ? WlrLayer.Overlay : WlrLayer.Top

    HoverHandler {
        enabled: root.autohide
        onHoveredChanged: if (hovered) { hideTimer.stop(); root.revealed = true; } else hideTimer.restart()
    }
    Timer { id: hideTimer; interval: Config.timings.autohide; onTriggered: if (root.holds) restart(); else root.revealed = false }

    // plain/floating background
    Rectangle {
        anchors.fill: strip
        visible: (root.style === "bar" || root.style === "floating" || (root.band && root.over > 0)) && !root.clear
        color: Qt.alpha(Theme.bg, root.look === "plate" || root.look === "console" ? 1 : root.spec.opacity)
        border.width: root.style === "floating" ? 1 : 0
        border.color: Qt.alpha(Theme.main, 0.5)
    }
    // ── bar looks ──
    Item {
        id: stage
        width: root.vertical ? root.height : root.width; height: root.vertical ? root.width : root.height
        anchors.centerIn: parent
        rotation: root.vertical ? 90 : 0
        Loader {
            active: LayoutJs.LOOKS.indexOf(root.look) < 0
            anchors.fill: parent
            sourceComponent: BarLook { edge: root; center: centerSlot }
        }
        // plate: a heavy rule on the inner edge
        Rectangle {
            visible: root.look === "plate"
            width: parent.width; height: 2; color: Theme.main
            y: root.face === "top" ? parent.height - 2 : 0
        }
        // wire: a hairline held in from the ends, registration squares at both ends
        Rectangle {
            visible: root.look === "wire"
            x: 8; width: parent.width - 16; height: 1; color: Theme.main
            y: root.face === "top" ? parent.height - 1 : 0
        }
        Repeater {
            model: root.look === "wire" ? 2 : 0
            Rectangle {
                required property int index
                x: index === 0 ? 3 : stage.width - 15; anchors.verticalCenter: parent.verticalCenter
                width: 12; height: 12; color: "transparent"; border.color: Theme.main; border.width: 2
            }
        }
        // ruler: ticks every 12 px along the inner edge, longer every 120
        Canvas {
            visible: root.look === "ruler"
            anchors.fill: parent
            property color c: Theme.main
            onCChanged: requestPaint(); onWidthChanged: requestPaint(); onVisibleChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"); g.reset();
                if (!visible) return;
                const y0 = root.face === "top" ? height - 0.5 : 0.5, dir = root.face === "top" ? -1 : 1;
                g.strokeStyle = c; g.lineWidth = 1; g.beginPath();
                g.moveTo(0, y0); g.lineTo(width, y0);
                for (let x = 0; x < width; x += 12) { const l = x % 120 === 0 ? 10 : 4; g.moveTo(x + 0.5, y0); g.lineTo(x + 0.5, y0 + dir * l); }
                g.stroke();
            }
        }
        // console: a micro line of readings across the top tier
        Rectangle {
            id: tier
            visible: root.look === "console"
            width: parent.width; height: 16
            y: root.face === "top" ? 0 : parent.height - 16
            color: Qt.alpha(Theme.main, 0.12)
            Row {
                x: 12; anchors.verticalCenter: parent.verticalCenter
                spacing: 28
                Repeater {
                    model: root.look === "console" ? root.tierText : []
                    MText { required property string modelData; text: modelData; font.family: Theme.micro; font.pixelSize: 10; color: Theme.main }
                }
            }
            Watch { target: Sys; on: root.look === "console" }
        }
    }
    readonly property var tierText: {
        const n = Sys.nets[0];
        return [root.frame.output + (root.screen ? " // " + root.screen.width + "×" + root.screen.height : ""),
                "CPU " + Sys.cpu + "%", "RAM " + Sys.mem + "%"].concat(Sys.gpu >= 0 ? ["GPU " + Sys.gpu + "%"] : [], Sys.temp >= 0 ? [Sys.temp + "°"] : [],
                n ? ["NET ↓" + SysJs.human(n.rx) + " ↑" + SysJs.human(n.tx)] : [], Audio.ready ? ["VOL " + Math.round(Audio.volume * 100)] : [], ["UP " + Sys.uptime + "H"]);
    }

    // inner hairline: band and bar
    Draw {
        id: line
        visible: (root.band || root.style === "bar") && root.look === "plain"
        from: root.vertical ? (root.which === "right" ? "bottom" : "top") : (root.which === "bottom" ? "right" : "left")
        color: Qt.alpha(Theme.main, 0.35)
        width: root.vertical ? 1 : parent.width
        height: root.vertical ? parent.height : 1
        x: root.which === "left" ? parent.width - 1 : 0
        y: root.which === "top" ? parent.height - 1 : 0
        Component.onCompleted: play(600)
    }

    Glitch {
        id: glitch
        anchors.fill: parent
        visible: root.open
        Connections {
            target: root.frame
            function onWsChanged() { if (root.band && root.vertical) glitch.hit(); }
            function onPerfTick() { if (root.band && root.vertical) glitch.hit(); }
        }

        Item {
            id: content
            anchors.fill: parent
            // bands line up with the frame's inner edge, like the original frame
            anchors.leftMargin: root.vertical ? (root.look === "console" && root.which === "left" ? 16 : 0) : (root.band ? root.frame.left + 16 : root.look === "wire" ? 30 : root.look === "plate" || root.edgeToEdge ? 0 : 10)
            anchors.rightMargin: root.vertical ? (root.look === "console" && root.which === "right" ? 16 : 0) : (root.band ? root.frame.right + 16 : root.look === "wire" ? 30 : root.look === "plate" || root.edgeToEdge ? 0 : 10)
            anchors.topMargin: root.vertical ? (root.band ? root.frame.top + 14 : root.edgeToEdge || root.look === "plate" ? 0 : 10) : (root.look === "console" && root.which === "top" ? 16 : 0)
            anchors.bottomMargin: root.vertical ? (root.band ? root.frame.bottom + 14 : root.edgeToEdge || root.look === "plate" ? 0 : 10) : (root.look === "console" && root.which !== "top" ? 16 : 0)

            Slot { id: startSlot; name: "start" }
            Slot { id: centerSlot; name: "center" }
            Slot { id: endSlot; name: "end" }
            onWidthChanged: Qt.callLater(root.fit)
            onHeightChanged: Qt.callLater(root.fit)

            // the overflow chip, just before the end slot
            Rectangle {
                id: more
                readonly property bool open: OnePopup.has(more)
                visible: Object.keys(root.tucked).length > 0
                width: moreTxt.implicitWidth + 14; height: Math.min(22, root.size - 6)
                readonly property real side: root.which === "bottom" || root.which === "right" ? root.over : 0
                x: root.vertical ? side + (root.size - width) / 2 : (endSlot.visible ? endSlot.x : content.width) - width - 8
                y: root.vertical ? (endSlot.visible ? endSlot.y : content.height) - height - 8 : side + (root.size - height) / 2
                color: open ? Theme.main : "transparent"
                border.color: Theme.main
                MText { id: moreTxt; anchors.centerIn: parent; text: "⋯"; font.family: Theme.micro; color: more.open ? Theme.bg : Theme.main }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: OnePopup.toggle(more) }
            }
        }
    }

    // which widgets are tucked away: { "end:0": true, … }. Measured from the widgets' own widths,
    // so hiding one never feeds back into the measurement.
    property var tucked: ({})
    // a tucked widget is hidden, and some report a smaller width while hidden (their hidden parts
    // drop out); measuring that would untuck it, then tuck it again, many times a second. So a tucked
    // widget keeps the width it had while shown.
    property var shownWidth: ({})
    function fit() {
        if (!visible) { if (Object.keys(tucked).length) tucked = {}; return; }
        const slots = { start: startSlot, center: centerSlot, end: endSlot };
        const items = { start: [], center: [], end: [] };
        for (const nm of ["start", "center", "end"]) {
            const rep = slots[nm].rep;
            for (let i = 0; i < rep.count; i++) {
                const h = rep.itemAt(i);
                const key = nm + ":" + i;
                if (!h || (h.item && !h.item.show)) continue;
                if (!tucked[key] || shownWidth[key] === undefined) shownWidth[key] = vertical ? h.implicitHeight : h.implicitWidth;
                items[nm].push({ key: key, w: shownWidth[key] + 8 });
            }
        }
        const out = {};
        const sum = l => l.length ? l.reduce((n, e) => n + e.w, 0) + 24 : 0;
        // the centre slot sits in the middle, so each side gets half of what it leaves
        const need = () => { const s = sum(items.start), e = sum(items.end) + (Object.keys(out).length ? 48 : 0), c = sum(items.center);
                             return c ? 2 * Math.max(s, e) + c : s + e; };
        const take = (list, fromEnd) => { const e = fromEnd ? list.pop() : list.shift(); out[e.key] = true; };
        while (need() > (vertical ? content.height : content.width)) {
            const s = sum(items.start), e = sum(items.end);
            // the wider side gives first: the end slot from the left (its last one stays), the start
            // slot from the right (its first one stays); then the centre
            if (e >= s && items.end.length > 1) take(items.end, false);
            else if (items.start.length > 1) take(items.start, true);
            else if (items.end.length > 1) take(items.end, false);
            else if (items.center.length) take(items.center, true);
            else break;
        }
        if (JSON.stringify(out) !== JSON.stringify(tucked)) tucked = out;
        if (!Object.keys(out).length) OnePopup.drop(more);
    }
    onSpecChanged: { shownWidth = ({}); Qt.callLater(fit); }

    PopupWindow {
        visible: more.open && more.visible
        onVisibleChanged: if (!visible) OnePopup.drop(more)
        anchor.item: more
        readonly property int away: ({ top: Edges.Bottom, bottom: Edges.Top, left: Edges.Right, right: Edges.Left })[root.which]
        anchor.edges: away
        anchor.gravity: away
        grabFocus: true
        color: "transparent"
        implicitWidth: menu.implicitWidth + 24
        implicitHeight: menu.implicitHeight + 24
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.bg, 0.96)
            border.color: Qt.alpha(Theme.main, 0.5)
            Rectangle { width: parent.width; height: 2; color: Theme.main; y: root.which === "bottom" ? parent.height - 2 : 0 }
            FlatBar { id: level; frame: root.frame; size: root.size }
            Column {
                id: menu
                x: 12; y: 12
                spacing: 10
                Repeater {
                    // the tucked widgets again, live, one per row, lying down also beside a vertical bar
                    model: ["start", "center", "end"].reduce((all, nm) => all.concat((root.spec[nm] || []).map((w, i) => ({ key: nm + ":" + i, w: w }))), []).filter(e => root.tucked[e.key])
                    Item {
                        required property var modelData
                        implicitWidth: host.implicitWidth; implicitHeight: Math.max(host.implicitHeight, 24)
                        WidgetHost { id: host; spec: parent.modelData.w; edge: root.vertical ? level : root; inside: more; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }
        }
    }

    component Slot: Rectangle {
        id: slot
        required property string name
        readonly property var list: root.spec[name] || []
        readonly property alias rep: rep
        readonly property bool pill: root.style === "islands"
        readonly property int pad: pill ? 10 : 0
        visible: list.length > 0
        width: root.vertical ? root.full : grid.implicitWidth + pad * 2
        height: root.vertical ? grid.implicitHeight + pad * 2 : root.full
        color: pill ? Qt.alpha(Theme.bg, root.spec.opacity) : "transparent"
        border.width: pill ? 1 : 0
        border.color: Qt.alpha(Theme.main, 0.5)
        transform: [
            Matrix4x4 { matrix: root.look !== "slant" ? Qt.matrix4x4() : root.vertical ? Qt.matrix4x4(1, 0, 0, 0, -0.25, 1, 0, slot.width * 0.125, 0, 0, 1, 0, 0, 0, 0, 1) : Qt.matrix4x4(1, -0.25, 0, slot.height * 0.125, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) },
            // lean: both halves turn inward, like a helmet display
            Rotation {
                axis { x: root.vertical ? 1 : 0; y: root.vertical ? 0 : 1; z: 0 }
                angle: !slot.leans ? 0 : (slot.name === "end") === root.vertical ? 14 : -14
                origin.x: root.vertical ? slot.width / 2 : slot.name === "end" ? slot.width : 0
                origin.y: root.vertical ? (slot.name === "end" ? slot.height : 0) : slot.height / 2
            }
        ]
        readonly property bool leans: root.look === "lean" && name !== "center"
        Item {
            visible: slot.leans
            readonly property bool far: slot.name === "end"
            readonly property real len: root.vertical ? Math.max(slot.height + 80, content.height * 0.42) : Math.max(slot.width + 120, content.width * 0.42)
            width: root.vertical ? root.size : len; height: root.vertical ? len : root.size
            x: !root.vertical && far ? slot.width - width : 0; y: root.vertical && far ? slot.height - height : 0
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal
                    GradientStop { position: slot.name === "end" ? 1 : 0; color: Qt.alpha(Theme.bg, 0.92) }
                    GradientStop { position: slot.name === "end" ? 0.4 : 0.6; color: Qt.alpha(Theme.bg, 0.8) }
                    GradientStop { position: slot.name === "end" ? 0 : 1; color: "transparent" }
                }
            }
            Rectangle {     // the rule on the inner side
                antialiasing: true
                width: root.vertical ? 3 : parent.width; height: root.vertical ? parent.height : 3
                x: root.which === "left" ? parent.width - 3 : 0; y: root.which === "top" ? parent.height - 3 : 0
                color: slot.name === "end" ? Theme.accent : Theme.main
            }
        }
        x: root.vertical ? (content.width - width) / 2 : (name === "start" ? 0 : name === "end" ? content.width - width : (content.width - width) / 2)
        y: root.vertical ? (name === "start" ? 0 : name === "end" ? content.height - height : (content.height - height) / 2) : (content.height - height) / 2
        Grid {
            id: grid
            anchors.centerIn: parent
            rows: root.vertical ? 0 : 1
            columns: root.vertical ? 1 : 0
            spacing: 8
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            Repeater {
                id: rep
                model: slot.list
                BarWidget {
                    required property var modelData
                    spec: modelData; edge: root
                    slot: grid.parent.name; count: rep.count
                    tucked: !!root.tucked[grid.parent.name + ":" + index]
                    onImplicitWidthChanged: Qt.callLater(root.fit)
                    onImplicitHeightChanged: Qt.callLater(root.fit)
                    onItemChanged: Qt.callLater(root.fit)
                    onVisibleChanged: Qt.callLater(root.fit)
                }
            }
        }
    }

    // registration squares on the inner corners (top and bottom bands), kept inside the band
    Repeater {
        model: root.band && root.frame.profile.corners && !root.vertical ? 2 : 0
        Rectangle {
            required property int index
            x: index === 0 ? root.frame.left - 5 : root.width - root.frame.right - 4
            y: root.which === "top" ? root.height - 9 : 0
            width: 9; height: 9; color: "transparent"; border.color: Theme.main
        }
    }

    Scanlines { id: perfProbe; visible: root.band; property real hz: Compositor.refreshHz[root.frame.output] || 0; anchors.fill: parent; strength: 0.12 }
    // shortcut: frame times are recorded from the top edge only; a layout without a top edge records nothing.
    FrameAnimation {
        running: Perf.running && root.which === "top" && root.visible
        onTriggered: Perf.record(root.frame.output, frameTime, perfProbe.hz)
    }
}
