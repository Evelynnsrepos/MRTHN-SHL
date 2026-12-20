pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "privacy.js" as PrivacyJs

// Hardened privacy mode ("SIGNAL SEALED"). The root helper `mrthn-privacy` (scripts/, installed by the
// NixOS module nix/privacy.nix) holds the locks: a VPN-only kill switch and an OpenSnitch deny-all
// with your whitelist. This only reads its state file and asks it, through pkexec, to arm or disarm.
// While armed, Weather, Calendar and cloud ONI stay off (they check `armed`).
Singleton {
    id: root
    readonly property string statePath: Quickshell.env("MRTHN_PRIVACY_STATE_FILE") || "/run/mrthn-privacy/state.json"
    property bool installed: false        // the state file exists: the NixOS module is on
    property bool armed: false
    property bool breach: false           // armed, but the VPN tunnel is gone (everything is blocked)
    property string provider: ""
    property var tunnels: []
    property bool busy: false
    property string error: ""
    property var allowed: []              // [{ name, account }], from `mrthn-privacy list`
    property var accounts: ({})           // lowercased name -> what that account learns
    property string probeOut: ""
    property bool probing: false
    readonly property string word: !armed ? "OPEN" : breach ? "NO VPN" : "SEALED"

    function arm() { run("arm"); }
    function disarm() { run("disarm"); }
    function toggle() { run(armed ? "disarm" : "arm"); }
    // whitelist changes go through pkexec too; names are checked here and again by the helper
    function allow(name, accountOk) { return PrivacyJs.NAME.test(name) && run("allow", accountOk ? [name, "--account-ok"] : [name]); }
    function deny(name) { return PrivacyJs.NAME.test(name) && run("deny", [name]); }
    function accountNote(name) { return PrivacyJs.accountNote(name, accounts); }
    function reloadList() { if (!lister.running) lister.running = true; if (!acctReader.running && !Object.keys(accounts).length) acctReader.running = true; }
    onInstalledChanged: if (installed) reloadList()   // the settings page shows the list without opening SIGNAL first
    function probe() { if (probing) return; probeOut = ""; probing = true; prober.running = true; }
    function run(verb, args) {
        if (busy) return false;
        if (!installed) { error = "NOT INSTALLED // ENABLE mrthn-shl.privacy IN YOUR NIXOS CONFIG"; return false; }
        busy = true; error = "";
        helper.command = ["pkexec", "mrthn-privacy", verb].concat(args || []);
        helper.running = true;
        return true;
    }
    function read(text) {
        let s = null;
        try { s = JSON.parse(text); } catch (e) { s = null; }
        installed = !!s;
        armed = !!(s && s.armed === true);
        breach = armed && s.breach === true;
        provider = s && typeof s.provider === "string" ? s.provider : "";
        tunnels = s && Array.isArray(s.tunnels) ? s.tunnels.filter(t => typeof t === "string") : [];
    }

    FileView {
        id: file
        path: root.statePath
        printErrors: false
        onLoaded: root.read(text())
        onLoadFailed: root.read("")
    }
    // tmpfs, tiny file: a re-read every two seconds is cheaper than keeping a watch alive across re-creation
    Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: file.reload() }
    Process {
        id: helper
        stderr: StdioCollector { id: errOut }
        onExited: code => {
            root.busy = false;
            // 126/127: pkexec was dismissed or refused
            root.error = code === 0 ? "" : code === 3 ? "NO TUNNEL // CONNECT YOUR VPN FIRST"
                : code === 126 || code === 127 ? "NOT AUTHORIZED" : ((errOut.text || "").trim().split("\n").pop() || "HELPER FAILED " + code).slice(0, 160);
            file.reload();
            root.reloadList();
        }
    }
    Process { id: lister; command: ["mrthn-privacy", "list"]; stdout: StdioCollector { onStreamFinished: root.allowed = PrivacyJs.parseList(text) } }
    Process { id: acctReader; command: ["mrthn-privacy", "accounts"]; stdout: StdioCollector { onStreamFinished: root.accounts = PrivacyJs.parseAccounts(text) } }
    Process {
        id: prober
        command: ["mrthn-privacy", "test"]
        stdout: StdioCollector { onStreamFinished: root.probeOut = text.trim().slice(0, 2000) }
        onExited: root.probing = false
    }
}
