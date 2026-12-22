import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import "../../Services/kit.js" as KitJs
import "../../Services/sky.js" as SkyJs

// The planet from above, dithered, with the day side where the sun is right now; the weather and the
// next sunrise or sunset in the corner. Needs weather on for the readings and the YOU mark.
KitBase {
    id: root
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property int tick: Math.floor(clk.date.getTime() / 900000)         // redrawn every 15 minutes
    readonly property var here: Weather.coords
    readonly property var sun: here ? SkyJs.sun(clk.date.getTime(), here.lat, here.lon) : null
    readonly property string sunLine: {
        if (!sun) return Qt.formatTime(clk.date, "HH:mm");
        const n = clk.date.getTime(), up = n < sun.rise || n > sun.set;
        return (up ? "SUN UP " : "SUN DOWN ") + Qt.formatTime(new Date(up ? sun.rise : sun.set), "HH:mm");
    }
    art: Qt.size(520, 300)
    Pen {
        width: 520; height: 300; zoom: 1; deps: [root.tick, root.tone, Theme.bg]
        pen: g => {
            g.fillStyle = "#000"; g.fillRect(0, 0, 520, 300);
            g.fillStyle = root.tone;
            for (let y = 0, s = 0; y < 300; y += 20) for (let x = 0; x < 520;) { const l = 26 * (1 + Math.floor(KitJs.rnd(++s) * 4)); if (KitJs.rnd(s + 500) < 0.5) g.fillRect(x, y, l, 18); x += l; }
            const cx = 260, cy = 430, r = 370, d = new Date(), a = ((d.getHours() + d.getMinutes() / 60) / 24 - 0.5) * 2 * Math.PI;   // 0 at noon
            const lx = -Math.sin(a), lz = Math.cos(a);
            g.fillStyle = "#050514"; g.beginPath(); g.arc(cx, cy, r, 0, 2 * Math.PI); g.fill();
            g.fillStyle = Qt.hsla((root.tone.hslHue + 0.42) % 1, 0.9, 0.52, 1);
            KitJs.dither(g, 520, 300, 2, (x, y) => {
                const dx = (x - cx) / r, dy = (y - cy) / r, q = dx * dx + dy * dy;
                if (q > 1) return 0;
                const n = Math.sin(x * 0.035 + Math.sin(y * 0.05) * 2) + Math.sin(y * 0.09 + x * 0.012) * 0.8;
                return 0.12 + Math.max(0, dx * lx + Math.sqrt(1 - q) * lz) * 0.8 + (n > 0.5 ? 0.22 : 0);
            });
            g.strokeStyle = Qt.alpha(Theme.ink, 0.35); g.lineWidth = 1;
            for (const k of [300, 220, 140]) { g.beginPath(); for (let i = 0; i <= 60; i++) { const t = Math.PI + i / 60 * Math.PI, x = cx + (r + 20) * Math.cos(t), y = cy + (k + 60) * Math.sin(t); if (i) g.lineTo(x, y); else g.moveTo(x, y); } g.stroke(); }
        }
    }
    Rectangle {
        x: 14; y: 286 - height; width: Math.max(big.implicitWidth, small.implicitWidth) + 24; height: 64; color: Qt.alpha(Theme.bg, 0.92)
        Word { id: big; x: 12; y: 8; raw: Weather.now ? Weather.now.temp + "° " + Weather.now.word : Weather.enabled ? Weather.error || "..." : Qt.formatTime(clk.date, "HH:mm"); maxLength: 24; font.pixelSize: 24 }
        Micro { id: small; x: 12; y: 41; text: root.sunLine; font.pixelSize: 13; color: root.tone }
    }
    Pen { visible: !!root.here; x: 356; y: 112; width: 26; height: 24; zoom: root.zoom; pen: g => { g.strokeStyle = Theme.ink; g.lineWidth = 2; g.beginPath(); g.moveTo(2, 2); g.lineTo(24, 2); g.lineTo(13, 21); g.closePath(); g.stroke(); } }
    Tag { visible: !!root.here; x: 388; y: 114; text: (Weather.placeName || "YOU").toUpperCase().slice(0, 14); color: Theme.ink }
}
