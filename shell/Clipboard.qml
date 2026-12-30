pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What has been copied, latest first. clip.sh keeps it as files, so it outlives the shell.
Singleton {
    id: root

    property var items: []

    function refresh(): void {
        list.running = true;
    }

    function drop(item: var): void {
        items = items.filter(i => i !== item);
        change.exec([clip, "drop", item.hash]);
    }

    function clear(): void {
        items = [];
        change.exec([clip, "clear"]);
    }

    function ago(seconds: int): string {
        const minutes = Math.floor((Date.now() / 1000 - seconds) / 60);
        if (minutes < 1)
            return "just now";
        if (minutes < 60)
            return `${minutes} min ago`;
        if (minutes < 1440)
            return `${Math.floor(minutes / 60)} h ago`;
        return minutes < 2880 ? "yesterday" : `${Math.floor(minutes / 1440)} days ago`;
    }

    function entry(line: string): var {
        const [hash, date, type, text] = line.split("\t");
        return Search.item({
            hash,
            kind: "",
            name: text.slice(0, 200),
            more: text,
            detail: ago(Number(date)),
            image: type.startsWith("image/") ? `file://${folder}/${hash}` : "",
            // In a scope of its own, because the copy lasts only as long as wl-copy runs.
            run: () => Actions.launch([clip, "copy", hash, type])
        });
    }

    readonly property string clip: Quickshell.shellPath("clip.sh")
    readonly property string folder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/solforge-shell/clipboard"

    Process {
        id: list
        command: [root.clip, "list"]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l).map(root.entry)
        }
    }
    Process {
        id: change
    }

    // One watcher per kind, because a copied picture often comes with a scrap of HTML too.
    Instantiator {
        model: ["text/plain", "image/png"]

        delegate: Process {
            id: watcher

            required property string modelData
            readonly property Timer again: Timer {
                interval: 5000
                onTriggered: watcher.running = true
            }

            running: true
            command: ["wl-paste", "--type", modelData, "--watch", root.clip, "store"]
            onExited: again.start()
        }
    }
}
