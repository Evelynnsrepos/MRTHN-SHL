import QtQuick
import qs.Widgets
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import "../../Services/notifs.js" as NotifsJs
import "../../Services/cava.js" as CavaJs

// SPECTRUM: the audio visualizer (cava over PipeWire, any player). Option style:
//   bars     hard columns with peak ticks that fall in steps
//   ring     radial bars around the album art; snaps solid for a frame on a heavy beat
//   horizon  the spectrum as a line on a rule bank: solid where the song has played, dotted ahead
//   ridge    spectrum snapshots standing on a plate in perspective, newest at the far end (options: lines,
//            default 44; every, cava frames per trace, default 3; yaw / pitch, view angles in radians)
// Flat when nothing plays or cava is missing. Resting the pointer on it opens the media card.
KitBase {
    id: root
    readonly property string style: opt("style", "bars")
    readonly property var player: Players.current
    readonly property var v: Cava.values
    property var peaks: []
    property real beat: 0
    property var history: []
    property int tick: 0
    title: "SPECTRUM // " + style.toUpperCase()
    note: player ? (player.identity || "PLAYER").toUpperCase() : (Cava.active ? "PIPEWIRE" : "NO SIGNAL")
    bodyHeight: style === "ring" ? Math.min(width - 24, 300) : style === "ridge" ? Math.max(160, Math.round(width * 0.4)) : 160
    Component.onCompleted: Cava.watching++
    Component.onDestruction: Cava.watching--

    onVChanged: {
        const p = peaks.slice(0, v.length);
        let energy = 0;
        for (let i = 0; i < v.length; i++) {
            p[i] = Math.max(v[i], (p[i] || 0) - 0.02);      // peaks drop in small steps
            if (i < v.length / 4) energy += v[i];
        }
        peaks = p;
        energy /= Math.max(1, v.length / 4);
        beat = energy > 0.85 && beat < 0.5 ? 1 : beat * 0.6;
        if (style === "ridge" && ++tick % Math.max(1, opt("every", 3)) === 0) {
            const hs = history.slice(1 - Math.max(2, opt("lines", 44)));
            hs.push(v.slice());
            history = hs;
        }
        if (style !== "bars") canvas.requestPaint();
    }

    MediaPop {
        active: !root.host || root.host.hoverCard !== false      // off for the one inside that card
        edge: root.host && root.host.edge || null
        side: edge ? edge.which : "top"
    }

    // bars: plain rectangles (no canvas), cheap enough to run at cava's frame rate
    Row {
        visible: root.style === "bars"
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 2
        Repeater {
            model: Cava.bars
            Item {
                required property int index
                width: (root.bodyItem.width - (Cava.bars - 1) * 2) / Cava.bars
                height: root.bodyItem.height
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(2, (root.v[parent.index] || 0) * (parent.height - 8))
                    color: parent.index % 9 === 4 ? Theme.ink : Theme.main
                }
                Rectangle {
                    width: parent.width; height: 2
                    y: parent.height - 6 - (root.peaks[parent.index] || 0) * (parent.height - 8)
                    color: Theme.ink
                    visible: (root.peaks[parent.index] || 0) > 0.02
                }
            }
        }
    }

    Image {
        visible: root.style === "ring"
        anchors.centerIn: parent
        width: parent.height * 0.36; height: width
        fillMode: Image.PreserveAspectCrop
        source: root.player ? NotifsJs.safeImage(root.player.trackArtUrl) : ""
        Rectangle { anchors.fill: parent; visible: parent.status !== Image.Ready; color: Theme.main }
    }
    Canvas {
        id: canvas
        visible: root.style !== "bars"
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d"), w = width, h = height, v = root.v;
            ctx.reset();
            if (root.style === "ridge") {
                const r = CavaJs.ridge(root.history, w, h, opt("yaw", 0.45), opt("pitch", 0.55));
                const path = pts => pts.forEach((p, j) => j ? ctx.lineTo(p[0], p[1]) : ctx.moveTo(p[0], p[1]));
                ctx.fillStyle = Qt.alpha(Theme.bg, 0.92); ctx.strokeStyle = Qt.alpha(Theme.ink, 0.3); ctx.lineWidth = 1;
                ctx.beginPath(); path(r.plate); ctx.closePath(); ctx.fill(); ctx.stroke();
                ctx.lineWidth = 1.5; ctx.lineJoin = "round";
                for (const tr of r.traces) {            // far to near; each fill hides the traces behind it
                    ctx.fillStyle = Theme.bg;
                    ctx.beginPath(); path(tr.top.concat(tr.base.slice().reverse())); ctx.fill();
                    ctx.strokeStyle = tr.age === 0 ? Theme.main : Qt.alpha(Theme.ink, 0.35 + 0.65 * (1 - tr.age));
                    ctx.beginPath(); path(tr.top); ctx.stroke();
                }
                return;
            }
            if (root.style === "ring") {
                const cx = w / 2, cy = h / 2, r0 = h * 0.24, len = h * 0.24, n = Math.max(v.length * 2, 96);
                if (root.beat > 0.9) {           // the defrag ring resolving into one donut, for a frame
                    ctx.strokeStyle = Theme.main; ctx.lineWidth = len * 0.8;
                    ctx.beginPath(); ctx.arc(cx, cy, r0 + len * 0.5, 0, Math.PI * 2); ctx.stroke();
                    return;
                }
                for (let i = 0; i < n; i++) {
                    const a = i / n * Math.PI * 2 - Math.PI / 2;
                    const x = v.length ? v[Math.floor((i < n / 2 ? i : n - 1 - i) / (n / 2) * v.length) % v.length] || 0 : 0;
                    const r1 = r0 + 4 + x * len;
                    ctx.strokeStyle = x > 0.8 ? Theme.main : Theme.ink;
                    ctx.lineWidth = x > 0.7 ? 4 : 2;
                    ctx.beginPath();
                    ctx.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
                    ctx.lineTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
                    ctx.stroke();
                }
            } else {
                // rule bank behind, ragged lengths (fixed seed so it does not shimmer)
                let s = 11;
                for (let k = 0; k < 7; k++) {
                    s = (s * 16807) % 2147483647;
                    ctx.strokeStyle = Qt.alpha(k % 3 ? Theme.ink : Theme.main, 0.14);
                    ctx.lineWidth = 2;
                    ctx.beginPath(); ctx.moveTo(0, 10 + k * 22); ctx.lineTo(w * (0.45 + 0.55 * (s % 1000) / 1000), 10 + k * 22); ctx.stroke();
                }
                const pl = root.player;
                const done = pl && pl.length > 0 ? Math.min(1, pl.position / pl.length) : 0;
                const pts = [];
                for (let i = 0; i < Math.max(v.length, 2); i++) pts.push([i / Math.max(1, v.length - 1) * w, h / 2 - (v[i] || 0) * h * 0.42 * (i % 2 ? 1 : -1)]);
                const split = done * w;
                ctx.lineWidth = 2;
                ctx.save(); ctx.beginPath(); ctx.rect(0, 0, split, h); ctx.clip();
                ctx.strokeStyle = Theme.main; ctx.beginPath(); pts.forEach((p, i) => i ? ctx.lineTo(p[0], p[1]) : ctx.moveTo(p[0], p[1])); ctx.stroke();
                ctx.restore();
                ctx.save(); ctx.beginPath(); ctx.rect(split, 0, w - split, h); ctx.clip();
                ctx.setLineDash([2, 5]); ctx.strokeStyle = Theme.ink; ctx.beginPath(); pts.forEach((p, i) => i ? ctx.lineTo(p[0], p[1]) : ctx.moveTo(p[0], p[1])); ctx.stroke();
                ctx.restore();
                // circle-cross marker where the song is
                ctx.strokeStyle = Theme.ink; ctx.lineWidth = 2;
                ctx.beginPath(); ctx.arc(split, h / 2, 7, 0, Math.PI * 2); ctx.stroke();
                ctx.beginPath(); ctx.moveTo(split - 11, h / 2); ctx.lineTo(split + 11, h / 2); ctx.moveTo(split, h / 2 - 11); ctx.lineTo(split, h / 2 + 11); ctx.stroke();
            }
        }
    }
    // the horizon marker moves with the song even when the music is quiet
    Timer { running: root.style === "horizon" && !!root.player && root.player.isPlaying; interval: 1000; repeat: true; onTriggered: { root.player.positionChanged(); canvas.requestPaint(); } }
}
