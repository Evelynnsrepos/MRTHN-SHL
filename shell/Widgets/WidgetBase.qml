import QtQuick
import qs.Widgets
import qs.Theme
import "../Services/layout.js" as LayoutJs

// What every edge widget knows: its edge (vertical? how thick?), its monitor's frame, the shell's
// panels and its own options from config.json ({ id: "...", ...options }).
Item {
    property var host
    property bool show: true             // set this, not visible: the slot then closes up around it
    readonly property var edge: host ? host.edge : null
    readonly property bool vertical: !!edge && edge.vertical
    readonly property int thick: edge ? edge.size : 30
    // the bar look (plain, plate, wire, slant, ruler, console): the widget's own, else its bar's
    // turned text reads the way the bar's own drawing does; plain bars keep reading upward
    readonly property bool topDown: vertical && edge.look !== "plain"
    readonly property string look: LayoutJs.widgetLook(opts && opts.id ? opts : "") || (edge && !edge.vertical ? edge.look : "plain")
    readonly property var frame: edge ? edge.frame : null
    readonly property var panels: frame ? frame.panels : null
    // its color (option tone, else the main color), and the same for the ones written in plain text color
    readonly property color main: ({ accent: Theme.accent, ink: Theme.ink, alarm: Theme.alarm })[opts && opts.tone] || Theme.main
    readonly property color light: opts && opts.tone ? main : Theme.ink
    readonly property var opts: host ? host.opts : ({})
    readonly property string output: frame ? frame.output : ""
    function opt(key, fallback) { return opts && opts[key] !== undefined ? opts[key] : fallback; }
}
