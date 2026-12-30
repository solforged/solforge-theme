pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notifications that have not been dealt with, latest first. Only one program can receive
// them; when another one already does, this waits and takes over once that one stops.
Singleton {
    id: root

    property var list: []
    // Urgent ones first, so newer ones never push them out of sight.
    readonly property var popups: [...list.filter(n => n.shown && n.urgent), ...list.filter(n => n.shown && !n.urgent)]
    // Do not disturb: only urgent ones pop up, the rest go straight to the list.
    property bool quiet: false

    function show(notice: var): void {
        notice.time = new Date();
        notice.shown = notice.urgent || !quiet;
        list = [notice, ...list.filter(n => n !== notice)];
        // Closing it has to wait until the server has finished taking it in.
        if (!notice.shown)
            Qt.callLater(() => notice.leave());
    }

    // The list has been opened, so nothing needs to pop up any more.
    function seen(): void {
        for (const notice of popups)
            notice.leave();
    }

    function clear(): void {
        for (const notice of [...list])
            notice.source.dismiss();
    }

    // Apps send markup even though this server says it wants none.
    function plain(text: string): string {
        const characters = {
            amp: "&",
            lt: "<",
            gt: ">",
            quot: "\"",
            apos: "'",
            "#39": "'"
        };
        return text.replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(a|b|i|u|p|s|em|strong|span|tt|img)(\s[^>]*)?\/?>/gi, "").replace(/&(amp|lt|gt|quot|apos|#39);/g, (_, name) => characters[name]).replace(/\s*\n\s*/g, "\n").trim();
    }

    NotificationServer {
        actionsSupported: true
        persistenceSupported: true

        onNotification: source => {
            source.tracked = true;
            const notice = component.createObject(root, {
                source
            });
            source.closed.connect(() => {
                root.list = root.list.filter(n => n !== notice);
                notice.destroy();
            });
            root.show(notice);
            if (root.list.length > 50)
                root.list[50].source.expire();
        }
    }

    Component {
        id: component

        Notice {}
    }
}
