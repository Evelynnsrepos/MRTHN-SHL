import QtQuick
import qs.Theme
import "../Services/text.js" as TextJs

// The only Text in the shell. Always plain text: other programs' strings must never be
// interpreted as markup (images, links). scripts/check-text.sh enforces this in CI.
Text {
    property string raw: ""
    property int maxLength: 512
    text: TextJs.clean(raw, maxLength)
    textFormat: Text.PlainText
    color: Theme.ink
    font.family: Theme.mono
    font.pixelSize: 13
    elide: Text.ElideRight
}
