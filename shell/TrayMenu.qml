import QtQuick
import Quickshell
import Quickshell.Wayland

// A tray app's own menu, hanging from its icon. Left and right go to the next app's, as
// in a menu bar.
Sheet {
    id: root

    readonly property int at: Tray.items.findIndex(i => i.source === Shell.trayApp)
    // The app, then the submenus gone into, innermost last.
    property var trail: []
    readonly property bool inside: trail.length > 1

    function start(): void {
        trail = at < 0 ? [] : [Tray.items[at]];
        list.current = 0;
    }

    function next(step: int): void {
        const apps = Tray.items.filter(i => i.menu);
        const now = apps.findIndex(i => i.source === Shell.trayApp);
        Shell.trayApp = apps[(now + step + apps.length) % apps.length].source;
    }

    function back(): void {
        const from = trail[trail.length - 1];
        trail = trail.slice(0, -1);
        list.current = Math.max(0, list.items.findIndex(p => p.name === from.name));
    }

    function pick(item: var): void {
        if (item?.menu) {
            trail = [...trail, item];
            list.current = 0;
        } else if (item?.run) {
            // Before closing, which lets go of the menu this belongs to.
            item.run();
            Shell.close();
        }
    }

    // The app quit.
    onAtChanged: if (at < 0)
        Shell.close()
    Component.onCompleted: start()
    Connections {
        target: Shell

        function onTrayAppChanged(): void {
            root.start();
        }
    }

    from: bar?.trayCenter(at) ?? width
    picks: list
    keys: ({
            [Qt.Key_Escape]: () => inside ? back() : Shell.close(),
            [Qt.Key_Backspace]: () => inside && back(),
            [Qt.Key_Left]: () => inside ? back() : next(-1),
            [Qt.Key_Right]: () => list.items[list.current]?.menu ? pick(list.items[list.current]) : inside || next(1)
        })
    WlrLayershell.namespace: "solforge:tray"

    // One per level: a submenu is gone once the menu it is in has been let go.
    Instantiator {
        id: openers

        property var innermost: null

        model: ScriptModel {
            values: root.trail
        }
        delegate: QsMenuOpener {
            required property var modelData

            menu: modelData.menu
        }
        onObjectAdded: innermost = objectAt(count - 1)
        onObjectRemoved: innermost = count > 0 ? objectAt(count - 1) : null
    }

    Item {
        width: 458
        height: 36

        Label {
            x: 20
            y: 13
            width: parent.width - hint.width - 54
            text: root.trail.map(t => t.name).join(", ")
            elide: Text.ElideLeft
        }
        Txt {
            id: hint
            anchors.right: parent.right
            anchors.rightMargin: 20
            y: 11
            width: Math.min(implicitWidth, 260)
            text: root.inside ? "Escape goes back" : root.trail[0]?.detail ?? ""
            color: Theme.dim
            font.pixelSize: Theme.noteSize
            elide: Text.ElideRight
        }
    }
    PickList {
        id: list
        items: {
            const entries = openers.innermost?.children.values ?? [];
            // Apps leave separators at the ends and side by side when they hide entries.
            const kept = entries.filter((e, i) => !e.isSeparator || i > 0 && !entries[i - 1].isSeparator && entries.slice(i).some(o => !o.isSeparator));
            return kept.map(entry => ({
                        name: entry.text,
                        detail: entry.hasChildren ? "more" : entry.buttonType === QsMenuButtonType.None ? "" : entry.checkState === Qt.Unchecked ? "off" : "on",
                        line: entry.isSeparator,
                        menu: entry.hasChildren && entry.enabled ? entry : null,
                        run: entry.enabled && !entry.isSeparator ? () => entry.triggered() : null
                    }));
        }
        onPicked: item => root.pick(item)
    }
    Item {
        width: 1
        height: 10
    }
}
