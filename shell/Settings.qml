pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Settings written in the config checkout, read by settings.sh when the menu opens.
// The last reading stays in place until the next one is done.
Singleton {
    id: root

    property var items: []

    function refresh(): void {
        read.running = true;
    }

    function item(line: string): var {
        const [file, number, path, value] = line.split("\t");
        return Search.item({
            kind: "config",
            name: path.match(/"[^"]*"|[^."]+/g).slice(-2).join("."),
            more: `${path} ${file}`,
            note: value,
            detail: `${file.split("/").slice(-2).join("/")}:${number}`,
            run: () => Actions.launch([...Config.edit, `${Config.repo}/${file}:${number}`])
        });
    }

    Process {
        id: read
        command: [Quickshell.shellPath("settings.sh"), Config.repo]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l).map(root.item)
        }
    }
}
