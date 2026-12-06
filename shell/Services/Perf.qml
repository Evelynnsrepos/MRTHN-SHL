pragma Singleton
import QtQuick
import Quickshell

// Frame statistics for the phase-0 performance gate (scripts/perf-test.sh).
// A frame counts as dropped when it takes over 1.5x the monitor's refresh interval
// (i.e. it missed at least one vblank).
Singleton {
    id: root
    property bool running: false
    property var screens: ({})   // name -> { frames, dropped, best, worst }

    function start() { screens = {}; running = true; }
    function stop() { running = false; }

    function record(screen, seconds, refreshHz) {
        const ms = seconds * 1000;
        if (ms <= 0) return;
        const interval = 1000 / (refreshHz > 0 ? refreshHz : 60);
        const s = screens[screen] || { frames: 0, dropped: 0, best: 1e9, worst: 0, hz: refreshHz };
        s.frames++;
        // ignore the first frames while the render loop settles
        if (s.frames > 10 && ms > interval * 1.5) s.dropped++;
        s.best = Math.min(s.best, ms);
        s.worst = Math.max(s.worst, ms);
        screens[screen] = s;
    }

    function report() {
        let frames = 0, dropped = 0, worst = 0;
        const per = {};
        for (const name in screens) {
            const s = screens[name];
            frames += s.frames; dropped += s.dropped; worst = Math.max(worst, s.worst);
            per[name] = { hz: Math.round(s.hz), frames: s.frames, dropped: s.dropped, fastestMs: +s.best.toFixed(2), worstMs: +s.worst.toFixed(2) };
        }
        return JSON.stringify({ frames: frames, dropped: dropped, worstMs: +worst.toFixed(2), screens: per });
    }
}
