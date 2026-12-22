import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components

// WEATHER: the temperature big, what it is like, then the coming days as min/max bars on one scale.
// Needs weather on in Settings › Services (a place to look up).
KitBase {
    id: root
    readonly property var w: Weather.enabled ? Weather.now : null
    readonly property var days: w && w.days ? w.days.slice(0, 5) : []
    readonly property real lo: days.length ? Math.min(...days.map(d => d.min)) : 0
    readonly property real hi: days.length ? Math.max(...days.map(d => d.max)) : 1
    title: "WEATHER // 天气"
    note: Weather.enabled ? (Weather.error || Weather.placeName.toUpperCase()) : "WEATHER OFF"
    bodyHeight: w ? 120 + days.length * 22 : 60

    MText {
        visible: !root.w
        anchors.centerIn: parent
        text: Weather.enabled ? "WAITING FOR A READING" : "TURN ON IN SETTINGS › SERVICES"
        font.family: Theme.micro; font.pixelSize: 11; color: Qt.alpha(Theme.ink, 0.5)
    }
    MText {
        id: temp
        visible: !!root.w
        y: 0
        raw: root.w ? Math.round(root.w.temp) + Weather.unit : ""
        maxLength: 12
        font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 64; color: Theme.ink
    }
    Column {
        visible: !!root.w
        x: temp.implicitWidth + 18; y: 10
        spacing: 4
        MText { raw: root.w ? String(root.w.word).toUpperCase() : ""; maxLength: 40; font.family: Theme.micro; font.pixelSize: 13; color: Theme.main }
        MText { width: temp.parent.width - temp.implicitWidth - 18; wrapMode: Text.Wrap; maximumLineCount: 2; raw: root.w ? "FEELS " + Math.round(root.w.feels) + Weather.unit + " · WIND " + Math.round(root.w.wind) + " · HUM " + Math.round(root.w.humidity) + "%" : ""; maxLength: 80; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
    }
    Rectangle { visible: !!root.w; y: 100; width: parent.width; height: 1; color: Qt.alpha(Theme.main, 0.4) }
    Repeater {
        model: root.days.length
        Item {
            required property int index
            readonly property var d: root.days[index]
            readonly property real span: Math.max(1, root.hi - root.lo)
            y: 110 + index * 22; width: root.bodyItem.width; height: 18
            MText { width: 46; anchors.verticalCenter: parent.verticalCenter; raw: index === 0 ? "TODAY" : String(d.date).slice(5).replace("-", "."); maxLength: 8; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.7) }
            MText { x: 52; width: 34; anchors.verticalCenter: parent.verticalCenter; raw: Math.round(d.min) + "°"; maxLength: 6; font.family: Theme.micro; font.pixelSize: 10; color: Qt.alpha(Theme.ink, 0.6) }
            Item {
                id: track
                x: 90; width: parent.width - 90 - 44; height: parent.height
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Qt.alpha(Theme.ink, 0.2) }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter; height: 6
                    x: (d.min - root.lo) / span * track.width
                    width: Math.max(4, (d.max - d.min) / span * track.width)
                    color: index === 0 ? Theme.main : Qt.alpha(Theme.main, 0.55)
                }
            }
            MText { x: parent.width - 38; anchors.verticalCenter: parent.verticalCenter; raw: Math.round(d.max) + "°"; maxLength: 6; font.family: Theme.micro; font.pixelSize: 10; color: Theme.ink }
        }
    }
}
