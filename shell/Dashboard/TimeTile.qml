import QtQuick
import QtQuick.Layouts
import qs.Theme
import qs.Services
import qs.Components
import qs.Effects
import "../Services/calendar.js" as CalJs

// Time, date, weather, the month with busy days marked, then the next events with a countdown.
// `clockSize` 0 hides the big clock (the column dashboard shows it in its own header).
Tile {
    id: root
    required property date now
    property int clockSize: 110
    property int events: 4
    title: clockSize ? "Time" : "Calendar"
    note: Qt.formatDate(now, "ddd // dd.MM.yyyy")

    Row {
        visible: root.clockSize > 0
        Roll { value: Qt.formatTime(root.now, "HH:mm"); family: Theme.headline; weight: Font.Black; pixelSize: root.clockSize; duration: 700 }
    }
    MText {
        Layout.fillWidth: true
        raw: "WEEK " + CalJs.week(root.now) + (Weather.enabled && Weather.now ? " · " + Weather.now.temp + Weather.unit + " " + Weather.now.word + " · " + Weather.placeName : "")
        maxLength: 90
        font.family: Theme.micro; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.75)
    }
    Item { Layout.preferredHeight: 6 }
    Grid {
        id: cal
        columns: 7; spacing: 3
        readonly property real cell: (root.width - 32 - 6 * 3) / 7
        readonly property date first: new Date(root.now.getFullYear(), root.now.getMonth(), 1)
        readonly property int offset: (first.getDay() + 6) % 7          // weeks start on Monday
        readonly property int days: new Date(root.now.getFullYear(), root.now.getMonth() + 1, 0).getDate()
        readonly property var busy: CalJs.busyDays(Calendar.events, root.now.getFullYear(), root.now.getMonth())
        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            MText { required property string modelData; width: cal.cell; text: modelData; font.family: Theme.micro; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter; color: Theme.main }
        }
        Repeater {
            model: Math.ceil((cal.offset + cal.days) / 7) * 7
            Rectangle {
                required property int index
                readonly property int day: index - cal.offset + 1
                readonly property bool inMonth: day >= 1 && day <= cal.days
                readonly property bool today: day === root.now.getDate()
                readonly property bool busy: inMonth && !!cal.busy[day]
                width: cal.cell; height: Math.min(30, cal.cell * 0.7)
                color: today ? Theme.main : "transparent"
                border.color: busy && !today ? Theme.accent : inMonth ? Qt.alpha(Theme.main, 0.2) : "transparent"
                MText {
                    anchors.centerIn: parent
                    text: parent.inMonth ? String(parent.day) : ""
                    font.pixelSize: 12
                    color: parent.today ? Theme.bg : parent.busy ? Theme.accent : Theme.ink
                }
            }
        }
    }
    Item { Layout.preferredHeight: 8 }
    Headline { visible: root.events > 0; text: "Next up"; font.pixelSize: 15 }
    // how to get events in: off in settings, or no Google account in GNOME Online Accounts yet
    MText {
        visible: root.events > 0 && (!Config.calendar || Calendar.error !== "" || !Calendar.events.length)
        Layout.fillWidth: true
        raw: !Config.calendar ? "Calendar events are off. Turn them on in Settings › Look › Calendar events; Google signs in through GNOME Online Accounts."
            : Calendar.error ? Calendar.error + (/evolution|not found|not running/i.test(Calendar.error) ? ". Add Google in GNOME Online Accounts." : "")
            : Calendar.updated === 0 ? "Reading the calendar…" : "Nothing coming up."
        maxLength: 200
        wrapMode: Text.Wrap; font.pixelSize: 12; color: Qt.alpha(Theme.ink, 0.6)
    }
    Repeater {
        model: Config.calendar && root.events > 0 ? CalJs.upcoming(Calendar.events, root.now.getTime(), root.events) : []
        RowLayout {
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.preferredWidth: when.implicitWidth + 14; Layout.preferredHeight: 20
                color: index === 0 ? Theme.main : "transparent"; border.color: modelData.color || Theme.main
                MText { id: when; anchors.centerIn: parent; text: CalJs.when(modelData, root.now.getTime()).toUpperCase(); font.family: Theme.micro; font.pixelSize: 10; color: index === 0 ? Theme.bg : Theme.main }
            }
            MText { Layout.fillWidth: true; raw: modelData.summary || "Untitled"; maxLength: 120 }
        }
    }
}
