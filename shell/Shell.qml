pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which overlay is open and on which screen, and where the panel's leader line starts.
Singleton {
    id: root

    // "panel", "menu", or "" for neither.
    property string overlay: ""
    property var screen: null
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
        const focused = Hyprland.focusedMonitor?.name;
        screen = onScreen ?? Quickshell.screens.find(s => s.name === focused) ?? Quickshell.screens[0] ?? null;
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
