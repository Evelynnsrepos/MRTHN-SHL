import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell

// The weather on a plate in two languages. Needs weather on.
KitBase {
    id: root
    readonly property var w: Weather.now
    readonly property var kanji: ({ "CLEAR": "晴", "BROKEN CLOUD": "薄曇", "OVERCAST": "曇", "FOG": "霧", "DRIZZLE": "小雨", "RAIN": "雨", "SNOW": "雪", "SHOWERS": "驟雨", "SNOW SHOWERS": "吹雪", "STORM": "嵐" })
    readonly property bool windy: !!w && w.wind >= (Weather.unit === "°F" ? 25 : 40)
    art: Qt.size(420, 122)
    Rectangle {
        width: 420; height: 76; color: root.tone
        Word { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 270; fontSizeMode: Text.HorizontalFit; raw: root.w ? root.w.word : Weather.enabled ? Weather.error || "Waiting" : "Weather off"; maxLength: 24; font.pixelSize: 44; color: root.onTone }
        MText { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.w ? root.kanji[root.w.word] || "空" : "空"; font.family: Theme.kanji; font.pixelSize: 48; color: root.onTone }
    }
    Rectangle {
        y: 76; width: 420; height: 46; color: Qt.alpha(Theme.bg, 0.8); border.color: root.tone; border.width: 2
        Micro { x: 14; anchors.verticalCenter: parent.verticalCenter; text: root.w ? root.w.temp + "° · FEELS " + root.w.feels + "° · WIND " + root.w.wind : "SETTINGS › SERVICES"; font.pixelSize: 16 }
        MText { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.windy ? "強風" : "風"; font.family: Theme.kanji; font.pixelSize: 18; color: root.windy ? Theme.alarm : Theme.accent }
    }
}
