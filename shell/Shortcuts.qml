pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Every key binding that has a description, as Hyprland itself reports them.
Singleton {
    id: root

    property var items: []

    readonly property var modifiers: [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
    readonly property var names: ({
            slash: "/",
            "mouse:272": "left mouse",
            "mouse:273": "right mouse",
            mouse_up: "wheel up",
            mouse_down: "wheel down"
        })
    // Bindings by place on the keyboard rather than by symbol.
    readonly property string row: "1234567890-="

    function refresh(): void {
        read.running = true;
    }

    function chord(bind: var): string {
        const symbol = bind.key.replace(/^XF86(Audio|Mon)?/, "").replace(/([a-z])([A-Z])/g, "$1 $2");
        const key = bind.keycode > 0 ? row[bind.keycode - 10] ?? `key ${bind.keycode}` : names[bind.key] ?? (symbol.length === 1 ? symbol.toUpperCase() : symbol);
        const keys = [...modifiers.filter(m => bind.modmask & m[0]).map(m => m[1]), key].join("+");
        return bind.submap ? `${bind.submap}, then ${keys}` : keys;
    }

    // Bindings that do the same share a line.
    function merged(binds: var): var {
        const lines = new Map();
        for (const bind of binds.filter(b => b.description))
            lines.set(bind.description, [...lines.get(bind.description) ?? [], chord(bind)]);
        return [...lines].map(([description, chords]) => Search.item({
                    kind: "",
                    name: description,
                    more: chords.join(" ").replace(/\+/g, " "),
                    detail: chords.join("  or  "),
                    run: () => {}
                }));
    }

    Process {
        id: read
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.items = root.merged(JSON.parse(text))
        }
    }
}
