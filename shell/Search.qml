pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// One ranked list of apps, actions, and config settings, or of one kind of thing.
Singleton {
    id: root

    // Names of the apps opened from here, latest first. Actions are left out, or the menu
    // would offer to restart right after a restart.
    readonly property var recent: file_.apps

    // Latest opened first, then by name.
    readonly property var apps: {
        const age = name => recent.includes(name) ? recent.indexOf(name) : recent.length;
        return [...DesktopEntries.applications.values].sort((a, b) => age(a.name) - age(b.name) || a.name.localeCompare(b.name)).map(entry => item({
                    kind: "app",
                    name: entry.name,
                    more: [entry.genericName, ...entry.keywords].join(" "),
                    detail: entry.genericName === entry.name ? "" : entry.genericName,
                    run: () => Actions.launch(entry.runInTerminal ? [...Config.terminal, ...entry.command] : entry.command, entry)
                }));
    }
    readonly property var actions: Actions.all.map(action => item(Object.assign({
                kind: "action"
            }, action)))

    // Adds the lowercase forms that find() compares.
    function item(fields: var): var {
        const words = text => text.replace(/([a-z0-9])([A-Z])/g, "$1 $2").toLowerCase().split(/[\s._:;,\/"()-]+/);
        fields.lowerName = fields.name.toLowerCase();
        fields.nameWords = words(fields.name);
        fields.allWords = [...fields.nameWords, ...words(fields.more)];
        return fields;
    }

    // How well an item matches, 0 best, -1 not at all.
    function rank(item: var, query: string, words: var): int {
        if (item.lowerName === query)
            return 0;
        if (item.lowerName.startsWith(query))
            return 1;
        if (words.every(w => item.nameWords.some(n => n.startsWith(w))))
            return 2;
        if (words.every(w => item.lowerName.includes(w)))
            return 3;
        if (words.every(w => item.allWords.some(n => n.startsWith(w))))
            return 4;
        return -1;
    }

    // Best match first; equal matches keep their order, apps before actions. Settings come
    // last, so they never push an app down, and only once something is typed.
    //   scope: "menu" for all of that, "clipboard", "keys", or a group of actions
    function find(text: string, scope: string): var {
        const query = text.trim().toLowerCase();
        const first = scope === "menu" ? [...apps, ...actions] : scope === "clipboard" ? Clipboard.items : scope === "keys" ? Shortcuts.items : actions.filter(a => a.group === scope);
        if (!query)
            return first;
        const words = query.split(/\s+/);
        const matches = items => {
            const byRank = [[], [], [], [], []];
            for (const item of items) {
                const rank = root.rank(item, query, words);
                if (rank >= 0)
                    byRank[rank].push(item);
            }
            return [].concat(...byRank);
        };
        return [...matches(first), ...matches(scope === "menu" ? Settings.items : [])];
    }

    function pick(item: var): void {
        if (item.kind === "app") {
            file_.apps = [item.name, ...recent.filter(n => n !== item.name)].slice(0, 50);
            store.writeAdapter();
        }
        item.run();
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/solforge-shell/recent.json"
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: file_

            property list<string> apps: []
        }
    }
}
