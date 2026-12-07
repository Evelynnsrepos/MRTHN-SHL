pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "text.js" as TextJs

// Clipboard history. Off unless config.json says "clipboard": true. Text only, kept in memory
// (never written to disk), capped at 50 entries of 4000 characters. Entries a password manager
// marks with x-kde-passwordManagerHint are skipped.
Singleton {
    id: root
    readonly property bool enabled: Config.clipboard
    readonly property int maxEntries: 50
    property var entries: []          // newest first, plain strings

    function copy(text) { Quickshell.execDetached(["wl-copy", "--", text]); }
    function clear() { entries = []; }
    function remove(i) { const e = entries.slice(); e.splice(i, 1); entries = e; }

    onEnabledChanged: if (!enabled) clear()

    // The watch script is fixed text; clipboard content only ever arrives on stdout.
    Process {
        running: root.enabled
        command: ["wl-paste", "--no-newline", "--type", "text", "--watch", "sh", "-c",
            "wl-paste --list-types | grep -q x-kde-passwordManagerHint && exit 0; head -c 16000; printf '\\036'"]
        stdout: SplitParser {
            splitMarker: "\u001e"
            onRead: data => {
                const t = TextJs.clean(data, 4000);
                if (!t.trim()) return;
                root.entries = [t].concat(root.entries.filter(e => e !== t)).slice(0, root.maxEntries);
            }
        }
    }
}
