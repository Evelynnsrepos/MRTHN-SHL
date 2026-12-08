pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "features.js" as FeaturesJs

// Idle and sleep, so no extra swayidle/hypridle is needed:
// - after `idle.lockAfter` minutes: lock; `screensOffAfter`: screens off (niri wakes them on input);
//   `suspendAfter`: suspend. Apps that inhibit idle (video players, games, the WAKE chip) pause all of it.
// - before ANY sleep (lid, power button, `systemctl suspend` from anywhere): lock first. The shell holds a
//   logind "delay" lock and lets go only once the lock screen is up, so the machine never wakes unlocked.
// - `loginctl lock-session` locks too.
Singleton {
    id: root
    readonly property var cfg: Config.fileConfig.idle
    readonly property bool simulated: Session.simulated
    property bool keepAwake: false          // the WAKE chip / `idle wake`
    property bool locked: false             // shell.qml keeps this in step with the lock screen
    property string lastAction: ""

    readonly property bool mediaPlaying: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool fullscreen: !!ToplevelManager.activeToplevel && ToplevelManager.activeToplevel.fullscreen
    readonly property bool held: keepAwake || (cfg.awakeMedia && mediaPlaying) || (cfg.awakeFullscreen && fullscreen)
    readonly property var stages: FeaturesJs.idleStages(cfg)
    readonly property string state: !cfg.enabled ? "OFF" : held ? "HELD" : "ARMED"

    function act(action) {
        lastAction = action;
        if (action === "lock") Session.lockRequested();
        else if (action === "screensOff") Compositor.powerOffMonitors();
        else if (action === "suspend") Session.run("suspend");
    }

    Instantiator {
        model: root.stages
        IdleMonitor {
            required property var modelData
            enabled: root.cfg.enabled && !root.held
            respectInhibitors: true
            timeout: modelData.after * 60
            onIsIdleChanged: if (isIdle) root.act(modelData.action)
        }
    }

    // ── logind: lock before sleep, lock on lock-session ──
    readonly property bool watchLogind: cfg.lockBeforeSleep && !simulated
    readonly property string sessionPath: {
        const id = Quickshell.env("XDG_SESSION_ID") || "";
        // object paths escape every non-alphanumeric char and a leading digit as _XX
        return id ? "/org/freedesktop/login1/session/" + id.replace(/[^A-Za-z0-9]|^[0-9]/g, c => "_" + c.charCodeAt(0).toString(16)) : "";
    }
    property bool sleeping: false
    Process {
        id: monitor
        running: root.watchLogind
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("PrepareForSleep (true") >= 0) { root.sleeping = true; if (root.locked) release.restart(); else root.act("lock"); }
                else if (line.indexOf("PrepareForSleep (false") >= 0) { root.sleeping = false; inhibit.running = root.watchLogind; }
                else if (line.indexOf(".Session.Lock ()") >= 0 && (!root.sessionPath || line.indexOf(root.sessionPath + ":") === 0)) root.act("lock");
            }
        }
        // gdbus missing or the bus went away: try again in a while rather than spin
        onExited: if (root.watchLogind) retry.restart()
    }
    Timer { id: retry; interval: 10000; onTriggered: monitor.running = root.watchLogind }
    // the delay lock: logind waits (up to its InhibitDelayMaxSec, 5 s by default) until this exits
    Process {
        id: inhibit
        running: root.watchLogind
        command: ["systemd-inhibit", "--what=sleep", "--who=MRTHN-SHL", "--why=Lock the screen before sleep", "--mode=delay", "sleep", "infinity"]
    }
    onLockedChanged: if (locked && sleeping) release.restart()
    // one frame for the lock surface to reach the screen, then let the machine sleep
    Timer { id: release; interval: 400; onTriggered: inhibit.running = false }
}
