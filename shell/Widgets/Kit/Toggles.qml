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
        Chip { label: "WI-FI"; selected: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
        Chip { visible: !!Bluetooth.defaultAdapter; label: "BT"; selected: !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled; onClicked: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled }
        Chip { label: "DND"; selected: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
        Chip { visible: Audio.ready; label: "MUTE"; selected: Audio.muted; tone: Audio.muted ? Theme.alarm : Theme.main; onClicked: Audio.toggleMute() }
        Chip { label: "MIC"; selected: !Audio.micMuted; tone: Audio.micMuted ? Theme.alarm : Theme.main; onClicked: Audio.toggleMic() }
        Chip { visible: !!root.panels; label: "CFG"; onClicked: root.panels.settings.toggle() }
    }
}
