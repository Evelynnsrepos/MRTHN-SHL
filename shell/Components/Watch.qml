import QtQuick

// Counts itself in a service's `watching` while `on` (Sys, Procs …), so the service only reads while
// something shows it. Safe through any order of changes and destruction.
QtObject {
    id: root
    required property var target
    property bool on: true
    property bool counted: false
    function sync(want) { if (want !== counted && target) { counted = want; target.watching += want ? 1 : -1; } }
    onOnChanged: sync(on)
    Component.onCompleted: sync(on)
    Component.onDestruction: sync(false)
}
