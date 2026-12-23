import QtQuick
import qs.Widgets.Kit
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.Theme
import qs.Services
import qs.Components

// Quick toggles: Wi-Fi, Bluetooth, do not disturb, mute, mic.
KitBase {
    id: root
    title: ""
    bodyHeight: flow.implicitHeight
    Flow {
        id: flow
        width: parent.width
        spacing: 8
        Chip { tone: root.tone; label: "WI-FI"; selected: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
        Chip { tone: root.tone; visible: !!Bluetooth.defaultAdapter; label: "BT"; selected: !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled; onClicked: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled }
        Chip { tone: root.tone; label: "DND"; selected: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
        Chip { visible: Audio.ready; label: "MUTE"; selected: Audio.muted; tone: Audio.muted ? Theme.alarm : root.tone; onClicked: Audio.toggleMute() }
        Chip { label: "MIC"; selected: !Audio.micMuted; tone: Audio.micMuted ? Theme.alarm : root.tone; onClicked: Audio.toggleMic() }
        Chip { tone: root.tone; visible: !!root.panels; label: "CFG"; onClicked: root.panels.settings.toggle() }
    }
}
