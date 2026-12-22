import QtQuick
import QtQuick.Shapes
import qs.Theme

// A line icon on a 24 px grid.
Item {
    id: root
    property string name: ""
    property real size: 24
    property color color: Theme.ink
    property real stroke: 2
    readonly property var paths: ({
        wifi: "M3 9a13 13 0 0 1 18 0M6 13a8 8 0 0 1 12 0M9.5 17a3.5 3.5 0 0 1 5 0", mute: "M4 9v6h4l5 4V5L8 9zM16 9l5 6M21 9l-5 6",
        sound: "M4 9v6h4l5 4V5L8 9zM16 9a4 4 0 0 1 0 6M18.5 6a8 8 0 0 1 0 12", shot: "M3 8V3h5M16 3h5v5M21 16v5h-5M8 21H3v-5M12 9v6M9 12h6",
        bolt: "M13 2L5 14h6l-1 8 8-12h-6z", cal: "M4 5h16v15H4zM4 10h16M9 3v4M15 3v4", grid: "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z",
        temp: "M10 4h4v10a4 4 0 1 1-4 0zM12 9v8", msg: "M3 5h18v12H10l-5 4v-4H3z", play: "M7 4l13 8-13 8z", check: "M4 12l6 6L20 6",
        bt: "M7 7l10 10-5 5V2l5 5L7 17", mic: "M9 4h6v9H9zM5 11a7 7 0 0 0 14 0M12 18v4", night: "M19 14A8 8 0 1 1 10 5a7 7 0 0 0 9 9z",
        quiet: "M6 17V10a6 6 0 0 1 12 0v7zM4 17h16M10 20h4M4 4l16 16", phones: "M4 15v-3a8 8 0 0 1 16 0v3M4 14h3v6H4zM17 14h3v6h-3z", wake: "M2 12s4-6 10-6 10 6 10 6-4 6-10 6S2 12 2 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6"
    })
    implicitWidth: size; implicitHeight: size
    Shape {
        width: 24; height: 24; scale: root.size / 24; transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: root.color; strokeWidth: root.stroke; fillColor: "transparent"; PathSvg { path: root.paths[root.name] || "" } }
    }
}
