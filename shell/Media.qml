pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// What is playing, or was last.
Singleton {
    id: root

    // playerctld stands in for one of the others.
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle && !p.dbusName.endsWith("playerctld"))
    readonly property var playing: players.find(p => p.isPlaying) ?? null
    readonly property var player: playing ?? players.find(p => p === last) ?? players[0] ?? null
    readonly property string track: [player?.trackTitle, player?.trackArtist].filter(t => t).join(", ")
    property var last: null
    // In the bar while it plays and for five minutes after. Browsers keep a paused video
    // around for as long as its tab is open.
    property bool recent: false

    function toggle(): void {
        if (player?.canTogglePlaying)
            player.togglePlaying();
    }

    function next(): void {
        if (player?.canGoNext)
            player.next();
    }

    function previous(): void {
        if (player?.canGoPrevious)
            player.previous();
    }

    onPlayingChanged: {
        if (playing) {
            last = playing;
            recent = true;
            forget.stop();
        } else {
            forget.restart();
        }
    }

    Timer {
        id: forget
        interval: 300000
        onTriggered: root.recent = false
    }
}
