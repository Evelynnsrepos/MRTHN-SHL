import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import "../../Services/calendar.js" as CalJs

// AGENDA: the next events as a timeline down the left, each with its time, how long until it, and
// where. Needs "calendar" on in Settings › Services. Option count (default 5).
KitBase {
    id: root
    property real now: Date.now()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.now = Date.now() }
    readonly property var list: Config.calendar ? CalJs.upcoming(Calendar.events, now, opt("count", 5)) : []
    title: "AGENDA // 日程"
    note: Config.calendar ? String(list.length).padStart(2, "0") + " NEXT" : "CALENDAR OFF"
    bodyHeight: list.length ? list.length * 48 : 50
    Component.onCompleted: if (Config.calendar) Calendar.refreshIfStale()

    MText {
        visible: !root.list.length
        anchors.centerIn: parent
        text: Config.calendar ? "NOTHING COMING UP" : "TURN ON IN SETTINGS › SERVICES"
        font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.5)
    }
    // the spine, with a square per event
    Rectangle { visible: root.list.length > 0; x: 5; y: 6; width: 1; height: Math.max(0, root.bodyHeight - 18); color: Qt.alpha(Theme.main, 0.5) }
    Repeater {
        model: root.list.length
        Item {
            required property int index
            readonly property var e: root.list[index]
            readonly property bool live: e.start <= root.now
            y: index * 48; width: root.bodyItem.width; height: 44
            Rectangle { x: 1; y: 4; width: 9; height: 9; color: parent.live || index === 0 ? Theme.main : Theme.bg; border.color: Theme.main }
            MText {
                x: 22; y: 0
                raw: (e.allDay ? "ALL DAY" : Qt.formatTime(new Date(e.start), "HH:mm")) + " · " + (parent.live ? "NOW" : CalJs.when(e, root.now).toUpperCase())
                maxLength: 60; font.family: Theme.micro; font.pixelSize: 10; color: parent.live ? Theme.main : Qt.alpha(Theme.ink, 0.6)
            }
            MText { x: 22; y: 14; width: parent.width - 22; raw: e.summary; maxLength: 80; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold; color: Theme.ink }
            MText { visible: !!e.location; x: 22; y: 32; width: parent.width - 22; raw: e.location || ""; maxLength: 80; elide: Text.ElideRight; font.family: Theme.micro; font.pixelSize: 9; color: Qt.alpha(Theme.ink, 0.45) }
        }
    }
}
