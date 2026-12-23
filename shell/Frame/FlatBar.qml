import QtQuick

// The bar a bar widget is told it sits on when it stands somewhere else: a plain level one.
QtObject {
    required property var frame
    readonly property bool vertical: false
    readonly property bool band: false
    property int size: 40
    readonly property real width: frame ? frame.screen.width : 0
    readonly property string which: "top"
    readonly property string look: "plain"
    readonly property var spec: ({})
    property int holds: 0
}
