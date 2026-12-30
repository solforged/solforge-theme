pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which overlay is open and on which screen, and where the panel's leader line starts.
Singleton {
    id: root

    // "panel", "menu", "notices", or "" for none.
    property string overlay: ""
    property var screen: null
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null
    // Screen name -> x of the status words, reported by each bar.
    property var wordsX: ({})

    function reportWordsX(name: string, x: real): void {
        const next = Object.assign({}, wordsX);
        next[name] = x;
        wordsX = next;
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
        overlay = name;
        Machine.refresh();
        if (name === "menu")
            Settings.refresh();
    }

    function close(): void {
        overlay = "";
    }
}
