pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "read4u.js" as Read4UJs

// Read4U (github.com/Evelynnsrepos/Reed4U), the natural-voice screen reader: runs `r4u` for the
// binds, the IPC, the READ chip and its settings page, on your usual Read4U setup or on one of the
// shell's own (read4u.mode). While it reads, `r4u follow` tells what; a Read4U too old for that is
// asked for its status, and only after a command, because each ask starts a Python process.
Singleton {
    id: root
    readonly property string mode: Config.fileConfig.read4u.mode
    property bool speaking: false
    property bool paused: false
    property string current: ""
    property string error: ""
    property string state: ""           // "" (not asked yet) | "ok" | "old" (no `r4u info`) | "missing"
    property var info: null             // read4u.js parseInfo, while state is "ok"
    // the settings page builds its rows from this: a string, so a new value alone doesn't rebuild them
    readonly property string menu: info ? JSON.stringify(info.menu) : ""
    property var wanted: ({})           // settings on their way to r4u, shown until it has them
    property var todo: []               // changes waiting for the one that runs: [{ key, command, announce }]
    property var sleep: "off"           // the sleep timer: "off", "end" (of the chapter) or minutes left
    property int waiting: 0             // texts queued after this one
    property string orca: ""            // "on" | "off", asked once, `info` leaves it out
    property string held: ""            // a command waiting to hear whether this Read4U knows it
    // it reads: also when a hotkey outside the shell started it
    readonly property var player: Mpris.players.values.find(p => Read4UJs.isPlayer(mode, p.dbusName)) || null
    readonly property bool playing: !!player && player.isPlaying
    readonly property bool controls: !!player || !!info && info.menu.controls
    property bool started: false        // a read was just asked for, so an error is about that one, not an old one
    property int settle: 0              // seconds left to look for speech that started outside `act`

    function argv(args) { return Read4UJs.argv(mode, args); }
    function run(cmd) {
        const c = Read4UJs.command(cmd);
        if (!c) return "usage: read4u " + Read4UJs.USAGE;
        if (c.isNew && !controls) {
            if (state === "old" || state === "ok") { fail(1, tooOld); return tooOld; }
            held = cmd;
            refresh();
            return "ok";
        }
        cmd = c.args[0];
        if (cmd === "look" || cmd === "box") {
            // runs for as long as the glass is open; a second one closes it
            if (glass.running) Quickshell.execDetached(argv(c.args));
            else { glass.command = argv(c.args); glass.running = true; }
            return "ok";
        }
        if (act.running) return "busy";
        if (cmd === "pause" || cmd === "resume") paused = cmd === "pause";
        if (cmd === "stop") { speaking = false; paused = false; }
        started = cmd === "sel" || cmd === "clip" || cmd === "add";
        act.command = argv(c.args);
        act.running = true;
        return "ok";
    }
    function setup() { Quickshell.execDetached(argv(["setup"])); }
    function refresh() { if (!asker.running) { asker.mode = mode; asker.command = argv(["info"]); asker.running = true; } }
    readonly property string tooOld: "this Read4U is too old for that, update it"
    function value(key) { return key in wanted ? wanted[key] : info ? info.values[key] : undefined; }
    // Sets `key` to v by running r4u with args; returns the settings page's warnings. announce: say so in a
    // notification. While one runs, only the last change of each setting waits: a dragged slider makes many.
    function change(key, v, args, announce) {
        error = "";
        const w = Object.assign({}, wanted); w[key] = v; wanted = w;
        todo = todo.filter(t => t.key !== key).concat([{ key: key, command: argv(args), announce: announce || "" }]);
        nextChange();
        return [];
    }
    function nextChange() {
        if (setter.running) return;
        if (!todo.length) return refresh();
        const t = todo[0];
        todo = todo.slice(1);
        setter.announce = t.announce;
        setter.command = t.command;
        setter.running = true;
    }
    function setSleep(v) { return change("sleep", v, ["sleep", String(v)]); }
    // what it reads now, for as long as it reads
    function watch() {
        if (follow.running) return;
        if (controls) { follow.mode = mode; follow.command = argv(["follow"]); follow.running = true; }
        else if (!poll.running) poll.running = true;
    }
    function quiet() { speaking = false; paused = false; current = ""; sleep = "off"; waiting = 0; started = false; }
    onPlayingChanged: if (playing) watch()
    function setOrca(on) { return change("orca", on ? "on" : "off", ["orca", on ? "on" : "off"]); }
    function askOrca() { if (!orcaAsk.running) orcaAsk.running = true; }
    // the next (1) or previous (-1) hotkey voice
    function cycleVoice(dir) {
        if (lister.running || setter.running) return;
        lister.dir = dir;
        lister.command = argv(["use"]);
        lister.running = true;
    }
    function notify(title, body) { Quickshell.execDetached(["notify-send", "-a", "READ4U", title, body]); }
    function fail(code, text) {
        error = code === 127 ? "r4u is not installed, get it from github.com/Evelynnsrepos/Reed4U"
            : (text || "").trim().split("\n").pop().slice(0, 200) || "r4u exited " + code;
        notify("READ4U // FAILED", error);
    }

    onModeChanged: {
        // the other setup has its own daemon: don't leave it talking where the chip can't stop it
        if (speaking) Quickshell.execDetached(Read4UJs.argv(mode === "own" ? "shared" : "own", ["stop"]));
        follow.running = false;
        quiet();
        wanted = ({});
        if (state) refresh();
    }

    Process {
        id: act
        stderr: StdioCollector { id: actErr }
        onExited: code => {
            if (code !== 0) return root.fail(code, actErr.text);
            root.error = "";
            root.watch();
        }
    }
    Process {
        id: glass
        stderr: StdioCollector { id: glassErr }
        onExited: code => {
            if (code !== 0) return root.fail(code, glassErr.text);
            root.error = "";
            root.started = true;
            root.settle = 5;            // a click on the glass reads on its own, a moment after it closes
        }
    }
    Process {
        id: poll
        command: root.argv(["status"])
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim();
                if (follow.running) return;
                root.speaking = line.startsWith("speaking: ");
                root.current = root.speaking ? line.slice(10) : "";
                if (line.startsWith("error: ") && root.started) root.error = line.slice(7);
                root.started = false;
                if (!root.speaking) root.paused = false;
            }
        }
    }
    Timer {
        running: !follow.running && (root.speaking || root.settle > 0); repeat: true; interval: 1000
        onTriggered: { if (root.settle > 0) root.settle--; root.watch(); }
    }
    Process {
        id: follow
        property string mode: ""
        stdout: SplitParser {
            onRead: line => {
                const s = follow.mode === root.mode ? Read4UJs.parseFollow(line) : null;
                if (!s) return;
                if (s.error && (root.speaking || root.started)) root.error = s.error;     // Read4U sends the notification itself
                root.speaking = s.speaking; root.paused = s.paused; root.current = s.current;
                root.sleep = s.sleep; root.waiting = s.waiting;
            }
        }
        onExited: { root.quiet(); if (root.playing) root.watch(); }
    }
    Process {
        id: asker
        property string mode: ""
        stdout: StdioCollector { id: askOut }
        onExited: code => {
            if (mode !== root.mode) return root.refresh();      // the mode changed while it ran
            const i = code === 0 ? Read4UJs.parseInfo(askOut.text) : null;
            // an unchanged answer keeps the object, so the settings page doesn't rebuild its rows
            if (JSON.stringify(i) !== JSON.stringify(root.info)) root.info = i;
            root.state = i ? "ok" : code === 127 ? "missing" : "old";
            if (!setter.running && !root.todo.length) root.wanted = ({});
            if (i && i.menu.controls && !root.orca) root.askOrca();
            if (root.held) {
                const cmd = root.held;
                root.held = "";
                if (code === 127) root.fail(127); else root.run(cmd);
            }
        }
    }
    Process {
        id: setter
        property string announce: ""
        stderr: StdioCollector { id: setErr }
        onExited: code => {
            if (code !== 0) root.fail(code, setErr.text);
            else if (announce) root.notify("READ4U // VOICE", announce);
            if (command.indexOf("orca") >= 0) root.askOrca();
            root.nextChange();
        }
    }
    Process {
        id: orcaAsk
        command: root.argv(["orca"])
        stdout: StdioCollector { id: orcaOut }
        onExited: code => { if (code === 0) root.orca = orcaOut.text.trim(); }
    }
    Process {
        id: lister
        property int dir: 1
        stdout: StdioCollector { id: listOut }
        stderr: StdioCollector { id: listErr }
        onExited: code => {
            const next = code === 0 ? Read4UJs.nextVoice(listOut.text, dir) : "";
            if (next) root.change("voice", next, ["use", next], next);
            else root.fail(code, code === 0 ? "this Read4U can't switch voices yet, update it" : listErr.text);
        }
    }
}
