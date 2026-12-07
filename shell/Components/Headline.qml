import QtQuick
import qs.Theme

// Heavy, wide, all-caps title (e.g. "INCOMING TRANSMISSION").
MText {
    font.family: Theme.headline
    font.pixelSize: 28
    font.weight: Font.Black
    font.capitalization: Font.AllUppercase
    font.letterSpacing: -0.5
    font.variableAxes: ({ "wdth": 125 })
    elide: Text.ElideNone
}
