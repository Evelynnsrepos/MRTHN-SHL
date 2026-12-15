import QtQuick
import qs.Widgets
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
    readonly property string look: LayoutJs.widgetLook(opts && opts.id ? opts : "") || (edge ? edge.look : "plain")
    readonly property var frame: edge ? edge.frame : null
    readonly property var panels: frame ? frame.panels : null
    readonly property var opts: host ? host.opts : ({})
    readonly property string output: frame ? frame.output : ""
    function opt(key, fallback) { return opts && opts[key] !== undefined ? opts[key] : fallback; }
}
