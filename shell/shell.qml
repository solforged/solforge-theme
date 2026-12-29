import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    // Loaded only while open, so a closed panel costs nothing.
    LazyLoader {
        active: Shell.panelScreen !== null

        SystemPanel {}
    }

    IpcHandler {
        target: "panel"

        function toggle(): void {
            Shell.togglePanel(null);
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
