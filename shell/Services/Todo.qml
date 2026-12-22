pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "todo.js" as TodoJs

// ~/.config/mrthn-shl/todo.txt, watched, so edits from any program show up. Written only when a task
// is added or ticked here, and never before the file has been read (that would lose its tasks).
Singleton {
    id: root
    property var list: []
    property bool ready: false
    readonly property var open: TodoJs.open(list)
    function write(l) { if (!ready) return false; list = l; mk.running = true; return true; }
    function add(text) { return write(TodoJs.add(list, text)); }
    function toggle(i) { return write(TodoJs.toggle(list, i)); }
    function clearDone() { return write(list.filter(t => !t.done)); }
    Process { id: mk; command: ["mkdir", "-p", "--", Config.dir]; onExited: file.setText(TodoJs.serialize(root.list)) }
    FileView {
        id: file
        path: Config.dir + "/todo.txt"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { root.list = TodoJs.parse(text()); root.ready = true; }
        onLoadFailed: error => { root.ready = error === FileViewError.FileNotFound; if (root.ready) root.list = []; }
    }
}
