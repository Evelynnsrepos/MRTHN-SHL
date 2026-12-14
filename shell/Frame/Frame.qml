import QtQuick
import Quickshell
import qs.Theme
import qs.Services

// Everything one monitor shows around its windows, from the layout in config.json: four edges
// (band, bar, floating bar, islands or nothing), the sidebar, the dock and the workspace-switch HUD.
// The marks on your windows (Targets), the marks around the screen (ScreenFrame) and the overview
// rail (Rail) live here too.
// The "frame" preset is the original Marathon frame: four bands, corner squares, no bar.
Scope {
    id: root
    required property var modelData
    readonly property var screen: modelData
    readonly property string output: modelData.name
    property var panels                  // shell.qml's panels (history, power, dashboard, launcher, …)

    readonly property var profile: Config.profileFor(output)
    readonly property var edges: profile.edges
    // space each edge takes, so content on the other edges can line up inside the frame
    readonly property int top: edges.top.style === "band" ? edges.top.size : 0
    readonly property int bottom: edges.bottom.style === "band" ? edges.bottom.size : 0
    readonly property int left: edges.left.style === "band" ? edges.left.size : 0
    readonly property int right: edges.right.style === "band" ? edges.right.size : 0

    readonly property var workspaces: Compositor.workspacesFor(output)
    readonly property var activeWs: workspaces.find(w => w.isActive) || null
    readonly property string wsName: activeWs ? Config.wsLabel(activeWs.name, activeWs.idx) : ""
    signal wsChanged()
    signal perfTick()                    // perf test: every animated widget replays
    onWsNameChanged: { wsChanged(); hud.flash(); }
    Timer { interval: 1200; repeat: true; running: Perf.running; onTriggered: root.perfTick() }

    Edge { frame: root; which: "top" }
    Edge { frame: root; which: "bottom" }
    Edge { frame: root; which: "left" }
    Edge { frame: root; which: "right" }
    Sidebar { id: sidebar; frame: root }
    Dock { frame: root }
    Hud { id: hud; frame: root }
    Desktop { frame: root }
    // what each edge keeps for itself, so marks over the desktop stay clear of the bars
    function reserved(which) {
        const e = edges[which];
        return e.style === "none" || e.autohide === "hover" ? 0 : e.size + (e.style === "floating" || e.style === "islands" ? e.margin : 0);
    }

    Targets { frame: root }
    ScreenFrame { frame: root }
    Rail { frame: root }

    function toggleSidebar() { sidebar.toggle(); }
}
