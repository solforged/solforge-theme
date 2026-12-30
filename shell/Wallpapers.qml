pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Which wallpaper is up. Light and dark list the same drawings in the same order.
Singleton {
    id: root

    readonly property int count: Config.wallpapers[Theme.mode].length
    readonly property int index: count > 0 ? file_.index % count : 0
    // From a file name like 1-fucina.png.
    readonly property string name: path(Theme.mode).replace(/^.*\//, "").replace(/^\d+-|\.\w+$/g, "")

    function path(mode: string): string {
        return Config.wallpapers[mode][index] ?? "";
    }

    function next(): void {
        file_.index = (index + 1) % count;
        store.writeAdapter();
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/solforge-shell/wallpaper.json"
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: file_

            property int index: 0
        }
    }
}
