import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Theme
import qs.Services
import qs.Components
import "../Services/media.js" as MediaJs
import "../Services/notifs.js" as NotifsJs

// What a visualizer opens into while the pointer rests on it: the 3D ridge, the song with its controls,
// what is up next, and one row per source (Spotify, Netflix in the browser…). Put it inside the
// visualizer; it watches the pointer over its parent and stays open while the pointer is on the card.
Item {
    id: root
    property bool active: true
    property string side: "top"          // the screen edge the parent sits on; the card opens away from it
    property var edge: null              // a bar, dock or sidebar that hides itself: held open meanwhile
    readonly property var player: Players.current
    readonly property bool want: active && (over.hovered || (!!pop.item && pop.item.hovered))
    property bool open: false
    anchors.fill: parent

    HoverHandler { id: over; enabled: root.active; margin: 8 }      // reaches across the bar's own padding
    // a short rest opens it (passing over doesn't), a longer one closes it (time to cross the gap)
    Timer { running: root.want !== root.open; interval: root.want ? 150 : 500; onTriggered: root.open = root.want }
    property bool holding: false
    function hold(on) { if (on === holding) return; holding = on; if (edge && edge.holds !== undefined) edge.holds += on ? 1 : -1; }
    onOpenChanged: hold(open)
    Component.onDestruction: hold(false)

    property real reveal: open ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: Theme.dur(root.open ? Theme.tBase : Theme.tFast); easing.type: Easing.OutCubic } }

    LazyLoader {
        id: pop
        active: root.reveal > 0
        PopupWindow {
            id: win
            visible: true
            readonly property bool hovered: cardOver.hovered
            anchor.item: root
            anchor.edges: root.side === "bottom" ? Edges.Top : root.side === "left" ? Edges.Right : root.side === "right" ? Edges.Left : Edges.Bottom
            anchor.gravity: anchor.edges
            anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
            color: "transparent"
            // the see-through strip between visualizer and card belongs to the window, so crossing it never closes it
            readonly property int gap: 10
            readonly property int cardW: 460
            readonly property int cardH: cardLoader.implicitHeight + 24
            implicitWidth: cardW + (clip.sideways ? gap : 0)
            implicitHeight: cardH + (clip.sideways ? 0 : gap)
            HoverHandler { id: cardOver }

            // grows out of the visualizer
            Item {
                id: clip
                readonly property bool sideways: root.side === "left" || root.side === "right"
                clip: true
                width: sideways ? win.cardW * root.reveal : win.cardW
                height: sideways ? win.cardH : win.cardH * root.reveal
                x: root.side === "right" ? win.cardW - width : root.side === "left" ? win.gap : 0
                y: root.side === "bottom" ? win.cardH - height : sideways ? 0 : win.gap
                Rectangle {
                    x: root.side === "right" ? clip.width - width : 0
                    y: root.side === "bottom" ? clip.height - height : 0
                    width: win.cardW; height: win.cardH
                    color: Qt.alpha(Theme.bg, 0.96)
                    border.color: Qt.alpha(Theme.main, 0.5)
                    Rectangle {
                        readonly property bool v: clip.sideways
                        width: v ? 2 : parent.width; height: v ? parent.height : 2; color: Theme.main
                        x: root.side === "right" ? parent.width - 2 : 0; y: root.side === "bottom" ? parent.height - 2 : 0
                    }
                    Loader { id: cardLoader; x: 12; y: 12; width: win.cardW - 24; sourceComponent: card }
                }
            }
        }
    }

    component Play: Chip {
        required property var target
        label: target && target.isPlaying ? "PAUSE" : "PLAY"
        selected: !!target && target.isPlaying
        onClicked: if (target && target.canTogglePlaying) target.togglePlaying()
    }
    component Micro: MText { font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.55) }

    Component {
        id: card
        Column {
            id: body
            spacing: 10
            readonly property var p: root.player
            readonly property real len: p && p.lengthSupported ? p.length : 0
            readonly property real f: len > 0 ? Math.min(1, p.position / len) : 0
            // MPRIS doesn't push the position
            Timer { running: !!body.p && body.p.isPlaying; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: body.p.positionChanged() }

            // by address: Spectrum holds a MediaPop itself, and a type can't contain itself
            Loader { width: parent.width; Component.onCompleted: setSource(Qt.resolvedUrl("Kit/Spectrum.qml"), { host: { opts: { style: "ridge" }, desktop: true, hoverCard: false, cardWidth: body.width } }) }

            Item {
                width: parent.width; height: 84
                Rectangle {
                    id: art
                    width: 84; height: 84
                    color: Qt.alpha(Theme.main, 0.08); border.color: Theme.main
                    Image { id: cover; anchors { fill: parent; margins: 1 } source: body.p ? NotifsJs.safeImage(body.p.trackArtUrl) : ""; sourceSize: Qt.size(168, 168); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    MText { visible: cover.status !== Image.Ready; anchors.centerIn: parent; text: body.p && body.p.isPlaying ? "▶" : "Ⅱ"; font.pixelSize: 26; color: Theme.main }
                }
                Column {
                    anchors { left: art.right; leftMargin: 14; right: parent.right; verticalCenter: art.verticalCenter }
                    spacing: 3
                    Micro {
                        readonly property var s: body.p ? Players.source(body.p) : null
                        width: parent.width; color: Theme.main; maxLength: 80
                        raw: s ? (s.name + (s.via ? " // " + s.via : "")).toUpperCase() : "NO SIGNAL"
                    }
                    MText { width: parent.width; raw: body.p ? body.p.trackTitle || "Untitled" : "Nothing is playing"; maxLength: 120; font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 20; font.capitalization: Font.AllUppercase }
                    MText { width: parent.width; visible: raw !== ""; raw: body.p ? [body.p.trackArtist, body.p.trackAlbum].filter(s => !!s).join(" · ") : ""; maxLength: 120; color: Qt.alpha(Theme.ink, 0.7) }
                }
            }

            Item {      // where the song is; click to jump
                visible: body.len > 0
                width: parent.width; height: 20
                Rectangle { y: 3; width: parent.width; height: 4; color: Qt.alpha(Theme.main, 0.25) }
                Rectangle { y: 3; width: parent.width * body.f; height: 4; color: Theme.main }
                Micro { y: 10; text: MediaJs.time(body.p ? body.p.position : 0) }
                Micro { y: 10; anchors.right: parent.right; text: MediaJs.time(body.len) }
                MouseArea { width: parent.width; height: 11; enabled: !!body.p && body.p.canSeek; cursorShape: Qt.PointingHandCursor; onClicked: m => body.p.position = body.len * m.x / width }
            }

            Row {       // only what this source can do
                visible: !!body.p
                spacing: 6
                Chip { visible: !!body.p && body.p.canGoPrevious; label: "◄◄"; onClicked: body.p.previous() }
                Chip { visible: !!body.p && body.p.canSeek; label: "-10"; onClicked: body.p.seek(-10) }
                Play { target: body.p }
                Chip { visible: !!body.p && body.p.canSeek; label: "+10"; onClicked: body.p.seek(10) }
                Chip { visible: !!body.p && body.p.canGoNext; label: "►►"; onClicked: body.p.next() }
                Chip { visible: !!body.p && body.p.shuffleSupported; label: "SHUFFLE"; selected: !!body.p && body.p.shuffle; onClicked: body.p.shuffle = !body.p.shuffle }
                Chip {
                    readonly property int l: body.p && body.p.loopSupported ? body.p.loopState : MprisLoopState.None
                    visible: !!body.p && body.p.loopSupported
                    label: l === MprisLoopState.Track ? "LOOP 1" : "LOOP"
                    selected: l !== MprisLoopState.None
                    onClicked: body.p.loopState = l === MprisLoopState.None ? MprisLoopState.Playlist : l === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }
            }

            Column {
                visible: !!body.p
                width: parent.width
                spacing: 4
                readonly property bool shown: Players.isSpotify(body.p) && Players.linked
                Micro { text: "UP NEXT"; color: Theme.main }
                Repeater {
                    model: parent.shown ? Players.queue : []
                    Row {
                        required property var modelData
                        required property int index
                        spacing: 8
                        Micro { anchors.verticalCenter: parent.verticalCenter; text: String(index + 1).padStart(2, "0") }
                        MText { raw: modelData.title; maxLength: 80; width: Math.min(implicitWidth, 240); font.pixelSize: 12 }
                        MText { raw: modelData.artist; maxLength: 80; width: Math.min(implicitWidth, 150); font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.55) }
                    }
                }
                Micro {
                    visible: !parent.shown || Players.queue.length === 0
                    width: parent.width; maxLength: 120
                    raw: parent.shown ? "The queue is empty."
                       : !Players.isSpotify(body.p) ? (body.p ? Players.source(body.p).name : "") + " doesn't share what's next."
                       : Players.queueOn ? "Waiting for the Spotify extension." : "Turn on Spotify's queue in Settings › Services."
                }
            }

            Column {    // the split: every source with its own controls
                visible: Players.all.length > 0
                width: parent.width
                spacing: 4
                Item {
                    width: parent.width; height: 24
                    Micro { anchors.verticalCenter: parent.verticalCenter; text: "SOURCES // " + String(Players.all.length).padStart(2, "0"); color: Theme.main }
                    Chip { anchors.right: parent.right; label: "ONE AT A TIME"; selected: Players.oneAtATime; onClicked: Config.save({ media: { oneAtATime: !Players.oneAtATime } }) }
                }
                Repeater {
                    model: Players.all
                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool on: modelData === body.p
                        readonly property var s: Players.source(modelData)
                        width: body.width; height: 40
                        color: on ? Qt.alpha(Theme.main, 0.12) : "transparent"
                        border.color: on ? Theme.main : Qt.alpha(Theme.main, 0.25)
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Players.picked = row.modelData }
                        Column {
                            anchors { left: parent.left; leftMargin: 10; right: btns.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            Micro { width: parent.width; maxLength: 80; raw: (row.s.name + (row.s.via ? " // " + row.s.via : "")).toUpperCase(); color: Theme.main }
                            MText { width: parent.width; maxLength: 120; raw: row.modelData.trackTitle || "Untitled"; font.pixelSize: 12 }
                        }
                        Row {
                            id: btns
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Play { target: row.modelData }
                            Chip { visible: row.modelData.canGoNext; label: "►►"; onClicked: row.modelData.next() }
                        }
                    }
                }
            }
        }
    }
}
