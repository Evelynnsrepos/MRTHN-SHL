import QtQuick
import qs.Widgets.Kit
import qs.Theme
import qs.Services
import qs.Components
import Quickshell
import Qt.labs.folderlistmodel
import "../../Services/kit.js" as KitJs

// Your last screenshot come in by fax: dithered into blocks. Click opens it.
KitBase {
    id: root
    readonly property string dir: (Quickshell.env("XDG_PICTURES_DIR") || (Quickshell.env("HOME") + "/Pictures")) + "/Screenshots"
    readonly property string file: shots.count > 0 ? String(shots.get(0, "filePath")) : ""
    readonly property var when: shots.count > 0 ? shots.get(0, "fileModified") : null
    art: Qt.size(400, 240); clickable: true
    FolderListModel { id: shots; folder: "file://" + root.dir; nameFilters: ["*.png", "*.jpg"]; showDirs: false; sortField: FolderListModel.Time }
    // decoded small, so a huge picture never lands on the canvas
    Image { id: src; visible: false; sourceSize: Qt.size(100, 60); asynchronous: true; source: root.file ? "file://" + root.file.split("/").map(encodeURIComponent).join("/") : ""; onStatusChanged: { cv.requestPaint(); again.restart(); } }
    Timer { id: again; interval: 200; onTriggered: cv.requestPaint() }      // a canvas gets no pixels from an image on its first paint
    Rectangle { width: 400; height: 240; color: Theme.bg }
    Canvas {
        id: cv
        property color ink: root.tone
        width: 400; height: 240
        onInkChanged: requestPaint()
        onPaint: {
            const g = getContext("2d"); g.reset();
            if (src.status !== Image.Ready) return;
            g.drawImage(src, 0, 0, 100, 60);
            const d = g.getImageData(0, 0, 100, 60).data; g.clearRect(0, 0, 400, 240); g.fillStyle = ink;
            KitJs.dither(g, 400, 240, 4, (x, y) => { const i = (y / 4 * 100 + x / 4) * 4; return 0.08 + 0.95 * Math.pow((0.3 * d[i] + 0.59 * d[i + 1] + 0.11 * d[i + 2]) / 255, 0.7); });
        }
    }
    Rectangle { y: 208; width: t.implicitWidth + 18; height: 32; color: Theme.bg; Micro { id: t; x: 8; anchors.verticalCenter: parent.verticalCenter; text: root.when ? "SHOT " + Qt.formatDateTime(root.when, "dd MMM HH:mm") : "NO SHOTS YET"; font.pixelSize: 14 } }
    MouseArea { anchors.fill: parent; enabled: !!root.file; cursorShape: Qt.PointingHandCursor; onClicked: Session.launch(["xdg-open", root.file]) }
}
