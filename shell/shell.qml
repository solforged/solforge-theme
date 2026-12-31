import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    // These start on first use. Later than this, the first menu would have no apps,
    // programs that start early would find no tray, and early copies would be missed.
    Component.onCompleted: {
        Search.apps;
        Tray.items;
        Clipboard.items;
    }
    Variants {
        model: Quickshell.screens

        Bar {}
    }
    Variants {
        model: Wallpapers.count > 0 ? Quickshell.screens : []

        Backdrop {}
    }

    // Loaded only while open, so a closed one costs nothing.
    LazyLoader {
        active: Shell.overlay === "panel"

        SystemPanel {}
    }
    LazyLoader {
        active: Shell.overlay === "tailscale"

        TailscalePanel {}
    }
    LazyLoader {
        active: Shell.menus.includes(Shell.overlay)

        Menu {
            scope: Shell.overlay
        }
    }
    LazyLoader {
        active: Shell.overlay === "day"

        Day {}
    }
    LazyLoader {
        active: Shell.overlay === "tray"

        TrayMenu {}
    }
    LazyLoader {
        active: Shell.overlay === "notices"

        NoticeList {}
    }
    LazyLoader {
        active: Notices.popups.length > 0 && Shell.overlay !== "notices"

        NoticePopups {}
    }
    LazyLoader {
        active: Shell.level !== ""

        LevelPopup {}
    }

    // Bind keys to the Hyprland globals "solforge:menu", "solforge:power", "solforge:style",
    // "solforge:capture", "solforge:clipboard", "solforge:keys", "solforge:panel",
    // "solforge:tailscale", "solforge:notices", "solforge:day", "solforge:capture-region",
    // "solforge:capture-screen", "solforge:capture-text", "solforge:capture-color", and
    // "solforge:record".
    GlobalShortcut {
        appid: "solforge"
        name: "menu"
        description: "Menu"
        onPressed: Shell.toggle("menu", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "power"
        description: "Power menu"
        onPressed: Shell.toggle("power", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "style"
        description: "Theme and wallpaper"
        onPressed: Shell.toggle("style", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "capture"
        description: "Capture menu"
        onPressed: Shell.toggle("capture", null)
    }
    Instantiator {
        model: ["region", "screen", "text", "color"]

        GlobalShortcut {
            required property string modelData

            appid: "solforge"
            name: `capture-${modelData}`
            description: `Capture: ${modelData}`
            onPressed: Capture.take(modelData)
        }
    }
    GlobalShortcut {
        appid: "solforge"
        name: "record"
        description: "Start or stop recording"
        onPressed: Capture.since ? Capture.stop() : Capture.record("region")
    }
    GlobalShortcut {
        appid: "solforge"
        name: "clipboard"
        description: "Clipboard history"
        onPressed: Shell.toggle("clipboard", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "keys"
        description: "Keyboard shortcuts"
        onPressed: Shell.toggle("keys", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "panel"
        description: "System panel"
        onPressed: Shell.toggle("panel", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "tailscale"
        description: "Tailscale and Mullvad"
        onPressed: Shell.toggle("tailscale", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "notices"
        description: "Notifications"
        onPressed: Shell.toggle("notices", null)
    }
    GlobalShortcut {
        appid: "solforge"
        name: "day"
        description: "Calendar and media"
        onPressed: Shell.toggle("day", null)
    }

    IpcHandler {
        target: "menu"

        function toggle(): void {
            Shell.toggle("menu", null);
        }

        function find(text: string): string {
            return Search.find(text, "menu").map(i => [i.name, i.kind, i.detail].join("\t")).join("\n");
        }
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            Shell.toggle("power", null);
        }
    }

    IpcHandler {
        target: "style"

        function toggle(): void {
            Shell.toggle("style", null);
        }
    }

    IpcHandler {
        target: "capture"

        function toggle(): void {
            Shell.toggle("capture", null);
        }

        function take(what: string): void {
            Capture.take(what);
        }

        function record(what: string): void {
            Capture.record(what);
        }

        function stop(): void {
            Capture.stop();
        }
    }

    IpcHandler {
        target: "nightlight"

        function toggle(): void {
            NightLight.on = !NightLight.on;
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            Shell.toggle("clipboard", null);
        }
    }

    IpcHandler {
        target: "keys"

        function toggle(): void {
            Shell.toggle("keys", null);
        }
    }

    IpcHandler {
        target: "awake"

        function toggle(): void {
            Awake.on = !Awake.on;
        }
    }

    // For media keys: they act on the player the bar shows.
    IpcHandler {
        target: "media"

        function toggle(): void {
            Media.toggle();
        }

        function next(): void {
            Media.next();
        }

        function previous(): void {
            Media.previous();
        }
    }

    IpcHandler {
        target: "brightness"

        function change(step: int): void {
            Brightness.change(step);
        }
    }

    IpcHandler {
        target: "wallpaper"

        function next(): void {
            if (Wallpapers.count > 0)
                Wallpapers.next();
        }
    }

    IpcHandler {
        target: "panel"

        function toggle(): void {
            Shell.toggle("panel", null);
        }

        function open(view: string): void {
            Shell.openPanel(view, null);
        }
    }

    IpcHandler {
        target: "tailscale"

        function toggle(): void {
            Shell.toggle("tailscale", null);
        }

        function connect(): void {
            Tailscale.toggle();
        }

        function mullvad(): void {
            Tailscale.toggleExit();
        }

        function exit(node: string): void {
            if (node)
                Tailscale.setExitNode(node);
            else
                Tailscale.clearExitNode();
        }

        function status(): string {
            return Tailscale.summary;
        }
    }

    IpcHandler {
        target: "day"

        function toggle(): void {
            Shell.toggle("day", null);
        }
    }

    IpcHandler {
        target: "notices"

        function toggle(): void {
            Shell.toggle("notices", null);
        }

        function quiet(): void {
            Notices.quiet = !Notices.quiet;
        }

        function list(): string {
            return Notices.list.map(n => [n.app, n.summary, n.body, n.shown ? "shown" : ""].join("\t")).join("\n");
        }
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            Theme.switchMode();
        }

        function pick(family: string): void {
            Theme.pickFamily(family);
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
