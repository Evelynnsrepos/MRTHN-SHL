import QtQuick
import qs.Widgets
import Quickshell
import qs.Theme
import qs.Components

// Today's date. Option: format (Qt date format), default "ddd dd MMM".
WidgetBase {
    implicitWidth: t.implicitWidth; implicitHeight: t.implicitHeight
    SystemClock { id: clk; precision: SystemClock.Hours }
    Turned {
        id: t; on: vertical; cw: topDown
        MText { text: Qt.formatDateTime(clk.date, String(opt("format", "ddd dd MMM"))).toUpperCase(); font.family: Theme.micro; font.pixelSize: 11; color: Theme.main }
    }
}
