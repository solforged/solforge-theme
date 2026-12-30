pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

// Apps that keep an icon in the tray. Picking one shows its menu: many cannot be opened
// directly and would not say so. One without a menu is opened.
Singleton {
    readonly property var items: SystemTray.items.values.map(item => {
        const title = item.title || item.tooltipTitle || item.id;
        const name = DesktopEntries.heuristicLookup(title)?.name ?? title;
        const attention = item.status === Status.NeedsAttention;
        return {
            source: item,
            name,
            attention,
            detail: attention ? "needs attention" : item.tooltipTitle !== name ? item.tooltipTitle : "",
            menu: item.hasMenu ? item.menu : null
        };
    })
}
