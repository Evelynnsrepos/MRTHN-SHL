import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.Theme
import qs.Services

// The quick switches: one click each, the state written under the name.
GridLayout {
    id: root
    signal done()                   // an action that leaves the dashboard (lock)
    property bool inverse: false    // on a flood of the main color
    readonly property var bt: Bluetooth.defaultAdapter
    columnSpacing: 10; rowSpacing: 10
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Wi-Fi"; on: Networking.wifiEnabled; detail: on ? "on" : "off"; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Bluetooth"; on: !!root.bt && root.bt.enabled; detail: !root.bt ? "no adapter" : on ? "on" : "off"; onClicked: if (root.bt) root.bt.enabled = !root.bt.enabled }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Quiet"; on: Notifs.dnd; detail: on ? "popups held" : "off"; onClicked: Notifs.dnd = !Notifs.dnd }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Night light"; on: Display.cfg.nightLight.mode !== "off"; detail: Display.cfg.nightLight.mode; onClicked: Display.cycleNight() }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Stay awake"; on: Idle.keepAwake; detail: on ? "on" : Idle.held ? "held by an app" : "off"; onClicked: Idle.keepAwake = !Idle.keepAwake }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Mic"; on: !Audio.micMuted; detail: on ? "live" : "muted"; onClicked: Audio.toggleMic() }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Record"; on: Record.recording; tone: on ? Theme.alarm : Theme.main; detail: on ? "stop · " + Record.elapsed + " s" : "screen"; onClicked: Record.toggle() }
    Toggle { Layout.fillWidth: true; Layout.preferredWidth: 1; inverse: root.inverse; label: "Lock"; tone: Theme.alarm; detail: "now"; onClicked: { root.done(); Session.run("lock"); } }
}
