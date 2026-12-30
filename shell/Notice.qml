import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// One notification: what the app sent, when, and whether it is popped up right now.
Scope {
    id: root

    required property Notification source

    readonly property bool urgent: source?.urgency === NotificationUrgency.Critical
    readonly property string app: source?.appName || "unnamed app"
    readonly property string summary: Notices.plain(source?.summary ?? "")
    readonly property string body: Notices.plain(source?.body ?? "")
    // From capture.sh, maybe with a picture to show. Other apps mostly send their icon.
    readonly property bool capture: source?.hints["x-solforge-capture"] ?? false
    readonly property string picture: source?.hints["x-solforge-picture"] ?? ""
    // What a click does, and the choices the app offers beside it.
    readonly property var action: source?.actions.find(a => a.identifier === "default") ?? null
    readonly property var choices: source?.actions.filter(a => a.identifier !== "default" && a.text) ?? []

    property date time
    property bool shown: false
    // The pointer is on it, so it should not go away.
    property bool held: false

    // Off the screen; it stays in the list unless the app meant it only for the moment.
    function leave(): void {
        shown = false;
        if (source?.transient)
            source.expire();
    }

    function choose(choice: var): void {
        shown = false;
        if (choice)
            choice.invoke();
        else
            source.dismiss();
    }

    // An app that updates its notification sends new text and nothing else.
    Connections {
        target: root.source

        function onSummaryChanged(): void {
            again.restart();
        }
        function onBodyChanged(): void {
            again.restart();
        }
    }
    Timer {
        id: again
        interval: 0
        onTriggered: {
            if (Notices.list.includes(root))
                Notices.show(root);
        }
    }
    // Urgent ones, and those sent with a timeout of 0, stay until they are dealt with.
    Timer {
        readonly property real asked: root.source?.expireTimeout ?? -1

        interval: asked > 0 ? asked : 6000
        running: root.shown && !root.held && !root.urgent && asked !== 0
        onTriggered: root.leave()
    }
}
