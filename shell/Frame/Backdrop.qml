import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Theme
import qs.Services
import qs.Effects

// Desktop background, only when config says `background: true` (another tool may own the wallpaper).
// Draws colors.wallpaper (or the one set over IPC); a new image wipes in over the old one.
// Privacy mode drops the wallpaper for black with a field of dim dots, on every monitor.
Variants {
    model: (Config.background && Config.wallpaper) || Privacy.armed ? Quickshell.screens : []
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        color: Theme.bg
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "mrthn-backdrop"
        WlrLayershell.layer: WlrLayer.Background

        readonly property string url: Config.wallpaper ? "file://" + Config.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
        onUrlChanged: { back.source = front.source; front.source = url; wipe.progress = 0; }

        MouseArea { anchors.fill: parent; onPressed: OnePopup.chain = [] }
        Item {
            anchors.fill: parent
            // the edits from Settings › Wallpaper; without any, the picture is drawn directly
            layer.enabled: Config.wallpaperEdited
            layer.effect: Grade {}
            Image {
                id: back
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(win.width, win.height)
            }
            Wipe {
                id: wipe
                anchors.fill: parent
                dir: "right"
                progress: 1
                barColor: Theme.main
                Image {
                    id: front
                    anchors.fill: parent
                    source: win.url
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(win.width, win.height)
                    onStatusChanged: if (status === Image.Ready && wipe.progress < 1) wipe.show(Theme.tSlow * 2)
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            color: Theme.palette.void
            opacity: Privacy.armed ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.tSlow } }
            MarkGrid { anchors.fill: parent; kind: "dot"; pitch: 28; color: Theme.palette.paper; opacity: 0.16 }
            MarkGrid { anchors.fill: parent; kind: "plus"; pitch: 224; color: Theme.alarm; opacity: 0.35 }
        }
    }
}
