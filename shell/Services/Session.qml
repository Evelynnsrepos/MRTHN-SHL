pragma Singleton
import QtQuick
import Quickshell

// Session actions for the power menu. Every command is a fixed argument list.
// Inside `mrthn-shl preview` (MRTHN_SIMULATE_POWER=1) suspend/reboot/shutdown are only simulated,
// so testing the menu in a window can never power off the real machine.
Singleton {
    id: root
    readonly property bool simulated: Quickshell.env("MRTHN_SIMULATE_POWER") === "1"
    readonly property var actions: ["lock", "suspend", "logout", "reboot", "shutdown"]
    signal lockRequested()
    signal simulatedAction(string action)

    function run(action) {
        if (action === "lock") { lockRequested(); return true; }
        if (action === "logout") { Compositor.quit(); return true; }
        const cmd = { suspend: ["systemctl", "suspend"], reboot: ["systemctl", "reboot"], shutdown: ["systemctl", "poweroff"] }[action];
        if (!cmd) return false;
        if (simulated) { console.log("preview: simulated " + action); simulatedAction(action); return true; }
        if (action === "suspend") lockRequested();   // never wake up to an unlocked session
        Quickshell.execDetached(cmd);
        return true;
    }
}
