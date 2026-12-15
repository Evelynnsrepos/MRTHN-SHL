import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Services

// Window previews for the overview. take() captures every screen once, cuts each window that
// niri says is on screen out of its screen's picture, and keeps the cut as an image until the
// next take(), so windows on other workspaces show their last picture. Needs niri's tile
// positions (floating windows on 26.04, every window on newer niri); without them: no picture.
// Lives offscreen in the overview window, which is still fully transparent while this runs.
Item {
    id: root
    signal ready()
    property var store: ({})          // window id -> ItemGrabResult (holds the image in memory)
    property int rev: 0               // bumped when store changes, so url() bindings re-read
    property bool busy: false
    property var cuts: []             // [{ id, screen, x, y, w, h }] for this take

    x: -100000; y: -100000            // painted offscreen: the cuts render into textures only

    function url(id) { return rev >= 0 && store[id] ? store[id].url : ""; }

    function take() {
        busy = true;
        cuts = [];
        views.active = false; views.active = true;     // fresh views: one new frame each
        timeout.restart();
    }
    // the screens arrived: cut out the windows that are on screen right now
    function cut() {
        const list = [];
        Compositor.allWindows.forEach(w => {
            const ws = Compositor.niriState.workspaces.find(x => x.id === w.workspaceId);
            if (!ws || !ws.isActive || !w.layout.onScreen || w.layout.w < 8 || w.layout.h < 8) return;
            list.push({ id: w.id, screen: ws.output, x: w.layout.x, y: w.layout.y, w: w.layout.w, h: w.layout.h });
        });
        cuts = list;
        // keep only windows that still exist
        const alive = {};
        Compositor.allWindows.forEach(w => alive[w.id] = true);
        Object.keys(store).forEach(k => { if (!alive[k]) delete store[k]; });
        grabber.start();
    }
    function finish() { busy = false; cuts = []; views.active = false; ready(); }

    Timer { id: timeout; interval: 250; onTriggered: if (root.busy && root.cuts.length === 0) root.cut() }
    // one frame for the cut textures to render, then copy them out
    Timer {
        id: grabber; interval: 32
        onTriggered: {
            let pending = cutRep.count;
            if (!pending) { root.finish(); return; }
            for (let i = 0; i < cutRep.count; i++) {
                const it = cutRep.itemAt(i);
                const id = it.winId;
                if (!it.grabToImage(r => { root.store[id] = r; root.rev++; if (--pending === 0) root.finish(); }, Qt.size(it.width, it.height)))
                    if (--pending === 0) root.finish();
            }
        }
    }

    Loader {
        id: views
        active: false
        sourceComponent: Item {
            readonly property bool allIn: rep.count > 0 && [...Array(rep.count).keys()].every(i => rep.itemAt(i) && rep.itemAt(i).hasContent)
            onAllInChanged: if (allIn && root.busy && root.cuts.length === 0) root.cut()
            function viewFor(name) { for (let i = 0; i < rep.count; i++) if (rep.itemAt(i).name === name) return rep.itemAt(i); return null; }
            Repeater {
                id: rep
                model: Quickshell.screens
                ScreencopyView {
                    required property var modelData
                    readonly property string name: modelData.name
                    captureSource: modelData
                    live: false
                    width: modelData.width; height: modelData.height
                }
            }
        }
    }
    Repeater {
        id: cutRep
        model: root.cuts
        ShaderEffectSource {
            required property var modelData
            readonly property int winId: modelData.id
            sourceItem: views.item ? views.item.viewFor(modelData.screen) : null
            sourceRect: Qt.rect(modelData.x, modelData.y, modelData.w, modelData.h)
            // previews never need more than this; keeps the copies small
            readonly property real k: Math.min(1, 640 / modelData.w)
            width: modelData.w * k; height: modelData.h * k
            live: false
        }
    }
}
