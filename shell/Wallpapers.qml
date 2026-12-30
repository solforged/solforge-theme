pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Which wallpaper is up. Every theme lists the same drawings in the same order.
Singleton {
    id: root

    readonly property var paths: files(Theme.family, Theme.mode)
    readonly property int count: paths.length
    readonly property int index: count > 0 ? file_.index % count : 0
    // From a file name like 1-fucina.png.
    readonly property var names: paths.map(p => p.replace(/^.*\//, "").replace(/^\d+-|\.\w+$/g, ""))

    function files(family: string, mode: string): var {
        return Config.wallpapers[family]?.[mode] ?? [];
    }

    function path(mode: string): string {
        return files(Theme.family, mode)[index] ?? "";
    }

    function pick(number: int): void {
        file_.index = number;
        store.writeAdapter();
        Theme.apply();
    }

    function next(): void {
        pick((index + 1) % count);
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
