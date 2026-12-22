import QtQuick
import qs.Theme

// The wide black headline face, in capitals.
MText {
    font.family: Theme.headline; font.weight: Font.Black; font.capitalization: Font.AllUppercase
    font.variableAxes: ({ "wdth": 125 })
}
