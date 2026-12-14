pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "binds.js" as BindsJs

// Keybinds live in niri, not in the shell: this service keeps binds.json (your choices) and writes
// binds.kdl, a niri config fragment your niri config includes. niri reloads it live on every save.
// Directory: $MRTHN_BINDS_DIR (the preview uses its own), else ~/.config/mrthn-shl.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("MRTHN_BINDS_DIR") || ((Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/mrthn-shl")
    readonly property string kdlPath: dir + "/binds.kdl"
    readonly property string includeLine: 'include optional=true "' + (Quickshell.env("MRTHN_BINDS_DIR") ? kdlPath : "~/.config/mrthn-shl/binds.kdl") + '"'
    // the program niri runs for a bind: the wrapped mrthn-shl from the package, or whatever is on PATH
    readonly property string cli: Quickshell.env("MRTHN_CLI") || "mrthn-shl"
    readonly property var actions: BindsJs.ACTIONS

    property var binds: BindsJs.defaults()
    property var warnings: []
    property bool loaded: false
    readonly property var conflicts: BindsJs.conflicts(binds)
    readonly property bool hasConflicts: Object.keys(conflicts).length > 0
    property string savedAt: ""

    function defaultFor(id) { const a = BindsJs.actionById(id); return a ? a.def : ""; }

    // Returns false (and changes nothing) for an invalid chord.
    function set(id, chord) {
        const n = BindsJs.normalize(chord);
        if (n === null || !BindsJs.actionById(id)) return false;
        const b = Object.assign({}, binds);
        b[id] = n;
        binds = b;
        save();
        return true;
    }
    function resetAll() { binds = BindsJs.defaults(); save(); }
    // back to what is on disk (used when the editor closes with an unresolved conflict)
    property var savedBinds: BindsJs.defaults()
    function revert() { binds = Object.assign({}, savedBinds); }

    // Conflicting binds are not written: niri would take the later one silently.
    function save() {
        if (hasConflicts) return false;
        jsonFile.setText(BindsJs.serialize(binds));
        savedBinds = Object.assign({}, binds);
        writeKdl();
        return true;
    }
    function writeKdl() {
        kdlFile.setText(BindsJs.toKdl(binds, cli));
        writeDriftwm();
        savedAt = Qt.formatTime(new Date(), "hh:mm:ss");
    }

    // driftwm has no config includes, so its login session gives us the base config (MRTHN_DRIFTWM_BASE)
    // and we write base + binds to driftwm's own config file, which driftwm watches and reloads.
    readonly property string driftBase: Quickshell.env("MRTHN_DRIFTWM_BASE") || ""
    readonly property string driftConfig: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/driftwm/config.toml"
    function writeDriftwm() {
        if (Compositor.kind !== "driftwm" || !driftBase || !driftBaseFile.ready) return;
        const text = driftBaseFile.text() + "\n" + BindsJs.toDriftwmToml(binds, cli);
        if (text === driftConfigText) return;
        driftConfigText = text;
        driftConfigFile.setText(text);
    }
    property string driftConfigText: ""
    FileView {
        id: driftBaseFile
        property bool ready: false
        path: root.driftBase
        printErrors: false
        onLoaded: { ready = true; if (root.loaded) root.writeDriftwm(); }
    }
    FileView { id: driftConfigFile; path: root.driftBase ? root.driftConfig : ""; printErrors: false }

    Process {
        id: mkdir
        command: ["mkdir", "-p", "--", root.dir]
        running: true
        onExited: root.dirReady = true
    }
    property bool dirReady: false
    FileView {
        id: jsonFile
        path: root.dirReady ? root.dir + "/binds.json" : ""      // only after the folder exists
        printErrors: false
        blockLoading: false
        onLoaded: {
            const r = BindsJs.parse(text());
            root.binds = r.binds;
            root.savedBinds = Object.assign({}, r.binds);
            root.warnings = r.warnings;
            r.warnings.forEach(w => console.warn("[binds]", w));
            if (!root.loaded) { root.loaded = true; root.writeKdl(); }   // refresh the fragment on every start
        }
        onLoadFailed: if (!root.loaded) { root.loaded = true; root.save(); }   // first run: write the defaults
    }
    FileView { id: kdlFile; path: root.dirReady ? root.kdlPath : ""; printErrors: false }
}
