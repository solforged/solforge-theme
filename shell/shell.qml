import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    // Desktop entries are read on first use, which would leave the first menu without apps.
    Component.onCompleted: Search.apps
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    // Loaded only while open, so a closed one costs nothing.
    LazyLoader {
        active: Shell.overlay === "panel"

        SystemPanel {}
    }
    LazyLoader {
        active: Shell.overlay === "menu"

        Menu {}
    }

    // Bind a key to the Hyprland global "solforge:menu".
    GlobalShortcut {
        appid: "solforge"
        name: "menu"
        description: "Menu"
        onPressed: Shell.toggle("menu", null)
    }

    IpcHandler {
        target: "menu"

        function toggle(): void {
            Shell.toggle("menu", null);
        }

        function find(text: string): string {
            return Search.find(text).map(i => [i.name, i.kind, i.detail].join("\t")).join("\n");
        }
    }

    IpcHandler {
        target: "panel"

        function toggle(): void {
            Shell.toggle("panel", null);
        }
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            Theme.setMode(Theme.mode === "dark" ? "light" : "dark");
        }

        function get(): string {
            return Theme.name;
        }
    }

    IpcHandler {
        target: "status"

        function words(): string {
            return Status.words.map(w => w.text).join(", ");
        }
    }
}
