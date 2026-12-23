import QtQuick
import qs.Widgets
import qs.Theme
import qs.Services
import qs.Effects
import qs.Components

// The focused window as a film subtitle: "—title—". Titles are untrusted text (ScrambleText is plain text).
// Bar looks other than plain: the app's name on a tag, then the title, without the dashes.
WidgetBase {
    id: root
    readonly property int maxW: opt("width", vertical ? 400 : 700)
    readonly property bool tagged: !vertical && look !== "plain"
    readonly property string app: { const w = Compositor.niriState.windows.find(w => w.isFocused); return w ? String(w.appId || "").split(".").pop().toUpperCase() : ""; }
    implicitWidth: t.implicitWidth + (tagged && app ? appTag.width + 10 : 0); implicitHeight: Math.max(t.implicitHeight, tagged ? 22 : 0)
    Rectangle {
        id: appTag
        visible: root.tagged && root.app !== ""
        anchors.verticalCenter: parent.verticalCenter
        width: appTxt.implicitWidth + 16; height: 22
        color: root.look === "plate" ? root.light : "transparent"
        MText {
            id: appTxt; anchors.centerIn: parent
            raw: root.app; maxLength: 24
            font.family: Theme.headline; font.weight: Font.Black; font.pixelSize: 13
            color: root.look === "plate" ? Theme.bg : Theme.accent
        }
    }
    Turned {
        id: t; on: vertical; cw: topDown
        x: root.tagged && root.app ? appTag.width + 10 : 0
        anchors.verticalCenter: parent.verticalCenter
        ScrambleText {
            id: subtitle
            width: Math.min(implicitWidth, maxW)
            target: !Compositor.focusedTitle ? "" : root.tagged ? Compositor.focusedTitle : "—" + Compositor.focusedTitle + "—"
            maxLength: 140
            elide: Text.ElideMiddle
            font.pixelSize: 12
            color: root.tagged ? Qt.alpha(root.light, 0.7) : root.light
        }
    }
    Connections { target: frame; function onPerfTick() { subtitle.play(); } }
}
