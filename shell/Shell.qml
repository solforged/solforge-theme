pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which overlay is open and on which screen, and the bars they hang from.
Singleton {
    id: root

    // "panel", "tailscale", "notices", "day", "tray", one of `menus`, or "" for none.
    property string overlay: ""
    // Subview inside "panel": "" (overview), "network", "bluetooth", "audio", or "nix".
    property string panelView: ""
    readonly property var menus: ["menu", "power", "style", "capture", "clipboard", "keys"]
    property var screen: null
    // The app whose menu "tray" shows.
    property var trayApp: null
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null
    // When the last overlay closed; it takes a moment to fade.
    property real closed: 0
    // Screen name -> its bar.
    property var bars: ({})
    // "volume" or "brightness" for a moment after it changes, then "".
    property string level: ""

    function setBar(name: string, bar: var): void {
        const next = Object.assign({}, bars);
        next[name] = bar;
        bars = next;
    }

    function isOpen(name: string, onScreen: var): bool {
        return overlay === name && screen === onScreen;
    }

    function isPanelView(view: string, onScreen: var): bool {
        return overlay === "panel" && panelView === view && screen === onScreen;
    }

    // Opens on the given screen, or on the focused one when it is null.
    function toggle(name: string, onScreen: var): void {
        if (overlay === name) {
            close();
            return;
        }
        screen = onScreen ?? focusedScreen;
        if (!screen)
            return;
        if (name === "panel")
            panelView = "";
        overlay = name;
        Machine.refresh();
        if (name === "panel")
            Net.refresh();
        else if (name === "menu")
            Settings.refresh();
        else if (name === "clipboard")
            Clipboard.refresh();
        else if (name === "keys")
            Shortcuts.refresh();
        else if (name === "tailscale")
            Tailscale.refresh();
    }

    function openPanel(view: string, onScreen: var): void {
        const target = onScreen ?? focusedScreen;
        if (!target)
            return;
        if (overlay === "panel" && panelView === view && screen === target) {
            close();
            return;
        }
        screen = target;
        panelView = view;
        overlay = "panel";
        Machine.refresh();
        Net.refresh();
    }

    function toggleTray(app: var, onScreen: var): void {
        if (overlay === "tray" && trayApp !== app) {
            trayApp = app;
            return;
        }
        trayApp = app;
        toggle("tray", onScreen);
    }

    function close(): void {
        overlay = "";
        panelView = "";
        closed = Date.now();
    }

    function showLevel(name: string): void {
        level = name;
        settle.restart();
    }

    Timer {
        id: settle
        interval: 1500
        onTriggered: root.level = ""
    }
}
