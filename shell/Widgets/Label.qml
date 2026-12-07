import QtQuick
import qs.Widgets
import qs.Theme
import qs.Components

// Fixed text from the config: { "id": "label", "text": "..." }. Plain text only.
WidgetBase {
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    Turned {
        id: t; on: vertical; cw: true
        MText {
            raw: String(opt("text", ""))
            maxLength: 80
            font.family: Theme.micro; font.pixelSize: 10
            color: Qt.alpha(Theme.main, 0.6)
        }
    }
}
