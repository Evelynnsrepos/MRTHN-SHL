pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// VPN and WireGuard connections from NetworkManager (nmcli). Names come from NetworkManager and go
// back to it as one argv entry, never through a shell. Refreshed while someone looks.
Singleton {
    id: root
    property var list: []          // [{ name, type, active }]
    property bool available: true
    property int watchers: 0
    property string busy: ""

    function refresh() { if (!lister.running) lister.running = true; }
    function toggle(name) {
        const c = list.find(x => x.name === name);
        if (!c || switcher.running) return;
        busy = name;
        switcher.command = ["nmcli", "connection", c.active ? "down" : "up", "id", name];
        switcher.running = true;
    }
    readonly property int activeCount: list.filter(c => c.active).length

    Timer { running: root.watchers > 0; repeat: true; interval: 4000; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: lister
        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                // terse mode escapes ':' inside names as '\:'
                root.list = text.split("\n").filter(l => l).map(l => {
                    const parts = l.split(/(?<!\\):/).map(p => p.replace(/\\:/g, ":").replace(/\\\\/g, "\\"));
                    return { name: parts[0] || "", type: parts[1] || "", active: parts[2] === "yes" };
                }).filter(c => c.type === "vpn" || c.type === "wireguard");
            }
        }
        onExited: code => root.available = code === 0
    }
    Process {
        id: switcher
        onExited: { root.busy = ""; root.refresh(); }
    }
}
