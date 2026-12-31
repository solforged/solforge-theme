pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Optional settings from ~/.config/solforge-shell/config.json; every key has a default.
Singleton {
    // Until another one is picked in the style menu.
    readonly property string family: file_.family
    readonly property string repo: file_.repo.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    readonly property string repoLabel: repo.replace(Quickshell.env("HOME"), "~")
    readonly property var terminal: file_.terminal
    readonly property var rebuild: file_.rebuild.length > 0 ? file_.rebuild : ["nh", "os", "switch", repo]
    readonly property var rollback: file_.rollback
    readonly property var open: file_.open.length > 0 ? file_.open : ["tern", repo]
    // Gets FILE:LINE added.
    readonly property var edit: file_.edit
    readonly property var lock: file_.lock
    // Terminal TUIs for deep network, Bluetooth, and audio setup.
    readonly property var network: file_.network.length > 0 ? file_.network : ["nmtui"]
    readonly property var bluetooth: file_.bluetooth.length > 0 ? file_.bluetooth : ["bluetui"]
    readonly property var audio: file_.audio.length > 0 ? file_.audio : ["wiremix"]
    // Gets "dark" or "light", the family, and the wallpaper's place in its list added, at
    // the start and after every change.
    readonly property var onTheme: file_.onTheme
    // Family -> { dark, light }, files to choose from. Without any, another program draws
    // the wallpaper.
    readonly property var wallpapers: file_.wallpapers
    // One that ffmpeg knows. The graphics card's own, like h264_nvenc, spare the processor.
    readonly property string videoCodec: file_.videoCodec
    // Monitor scale the Nix config asks for; 0 when unknown.
    readonly property real declaredScale: file_.declaredScale

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/solforge-shell/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: file_

            property string family: "solforge"
            property string repo: "~/src/nix-config"
            property list<string> terminal: ["tern", "-e"]
            property list<string> rebuild: []
            property list<string> rollback: ["nh", "os", "rollback"]
            property list<string> open: []
            property list<string> edit: ["tern"]
            property list<string> lock: ["loginctl", "lock-session"]
            property list<string> network: ["nmtui"]
            property list<string> bluetooth: ["bluetui"]
            property list<string> audio: ["wiremix"]
            property list<string> onTheme: []
            property var wallpapers: ({})
            property string videoCodec: "libx264"
            property real declaredScale: 0
        }
    }
}
