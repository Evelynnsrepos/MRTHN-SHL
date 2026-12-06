import QtQuick
import qs.Theme
import qs.Components

// Integer that counts to its value ("YEAR 2472"), zero-padded to `digits`.
MText {
    id: root
    property real value: 0
    property real shown: value
    property int digits: 0
    property string suffix: ""
    Behavior on shown { NumberAnimation { duration: Theme.dur(520); easing.type: Easing.OutQuart } }
    text: String(Math.round(shown)).padStart(digits, "0") + suffix
    elide: Text.ElideNone
}
