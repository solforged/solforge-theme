pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which screen shows the system panel, and where on that screen its leader line starts.
Singleton {
    id: root

    property var panelScreen: null
    // Screen name -> x of the status words, reported by each bar.
    property var wordsX: ({})

    function reportWordsX(name: string, x: real): void {
        const next = Object.assign({}, wordsX);
        next[name] = x;
        wordsX = next;
    }

    function togglePanel(screen: var): void {
        if (panelScreen) {
            panelScreen = null;
            return;
        }
        const focused = Hyprland.focusedMonitor?.name;
        panelScreen = screen ?? Quickshell.screens.find(s => s.name === focused) ?? Quickshell.screens[0] ?? null;
        if (panelScreen)
            Machine.refresh();
    }
}
