pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "features.js" as FeaturesJs

// ONI: the shell's assistant. Talks to Ollama (local), Anthropic or any OpenAI-compatible endpoint
// with curl, streaming the reply. The API key lives in its own file (oni.keyFile, chmod 600) and reaches
// curl on stdin, never in argv or config.json. The conversation stays in memory only.
Singleton {
    id: root
    readonly property var cfg: Config.fileConfig.oni
    readonly property string keyPath: FeaturesJs.home(cfg.keyFile, Quickshell.env("HOME"))
    readonly property bool needsKey: cfg.provider !== "ollama"
    readonly property string key: keyFile.loadedKey
    readonly property string model: cfg.model || FeaturesJs.oniDefaults(cfg.provider).model
    property var log: []             // [{ role: "user"|"assistant"|"error", content }]
    property bool busy: false
    property string partial: ""
    readonly property int maxTurns: 24

    function ask(text) {
        text = String(text || "").trim().slice(0, 8000);
        if (!text || busy) return false;
        if (!cfg.enabled) { log = log.concat([{ role: "error", content: "ONI IS OFF // TURN IT ON IN SETTINGS (P-ONI)" }]); return false; }
        if (Privacy.armed && cfg.provider !== "ollama") { log = log.concat([{ role: "error", content: "SIGNAL SEALED // CLOUD ONI IS OFF IN PRIVACY MODE; LOCAL OLLAMA STILL WORKS" }]); return false; }
        if (needsKey && !key) { log = log.concat([{ role: "error", content: "NO KEY // PUT YOUR API KEY IN " + cfg.keyFile + " (ONE LINE, chmod 600)" }]); return false; }
        log = log.concat([{ role: "user", content: text }]);
        const msgs = log.filter(m => m.role !== "error").slice(-maxTurns).map(m => ({ role: m.role, content: m.content }));
        const req = FeaturesJs.oniRequest(cfg, msgs);
        pendingConfig = FeaturesJs.oniCurlConfig(cfg, req, needsKey ? key : "");
        partial = ""; busy = true;
        curl.running = true;
        return true;
    }
    function stop() { if (curl.running) curl.signal(15); }
    function clear() { stop(); log = []; partial = ""; }
    function finish(error) {
        busy = false;
        const add = [];
        if (partial) add.push({ role: "assistant", content: partial });
        if (error) add.push({ role: "error", content: error });
        log = log.concat(add);
        partial = "";
    }
    readonly property string lastAnswer: { const a = log.filter(m => m.role === "assistant"); return a.length ? a[a.length - 1].content : ""; }

    property string pendingConfig: ""
    property string streamError: ""
    Process {
        id: curl
        command: ["curl", "-K", "-"]
        stdinEnabled: true
        onStarted: { write(root.pendingConfig); root.pendingConfig = ""; stdinEnabled = false; }
        stdout: SplitParser {
            onRead: line => {
                const c = FeaturesJs.oniChunk(root.cfg.provider, line);
                if (c.text) root.partial += c.text;
                if (c.error) root.streamError = c.error;
            }
        }
        stderr: StdioCollector { id: err }
        onExited: code => {
            const e = root.streamError || (code === 0 ? "" : code === 143 ? "STOPPED" : "LINK FAILED // " + ((err.text || "").trim().split("\n").pop() || "curl " + code).slice(0, 200));
            root.streamError = "";
            stdinEnabled = true;
            root.finish(e);
        }
    }
    FileView {
        id: keyFile
        property string loadedKey: ""
        path: root.needsKey ? root.keyPath : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: loadedKey = text().trim().split("\n")[0].trim()
        onLoadFailed: loadedKey = ""
    }
}
