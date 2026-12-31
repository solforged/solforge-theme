pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Everything the shell can do, for the panel and the menu, and how it starts programs.
//   run: null when it cannot be done now   confirm: needs a second Enter
//   group: the smaller menu it is also in, "power", "style", or "capture"
Singleton {
    id: root

    readonly property var machine: [
        {
            name: "rebuild",
            more: "switch update apply",
            detail: Machine.pending ? `applies ${Machine.pending}` : Machine.comparable ? "nothing new" : "",
            run: () => root.inTerminal(Config.rebuild)
        },
        {
            name: "roll back",
            more: "undo previous generation",
            detail: Machine.previous > 0 ? `to ${Machine.previous}` : "nothing to go back to",
            run: Machine.previous > 0 ? () => root.inTerminal(Config.rollback) : null
        },
        {
            name: "open config",
            more: "nix settings edit",
            detail: Config.repoLabel,
            run: () => root.launch(Config.open)
        }
    ]
    readonly property var all: [
        ...machine,
        {
            name: "control center",
            more: "system panel status generation kernel memory network bluetooth audio",
            detail: Machine.generation > 0 ? `generation ${Machine.generation}` : "",
            run: () => Shell.openPanel("", Shell.screen)
        },
        {
            name: "network",
            more: "wifi ethernet internet ip nmtui",
            detail: Net.primaryLabel,
            run: () => Shell.openPanel("network", Shell.screen)
        },
        ...(Bluez.available ? [
            {
                name: "bluetooth",
                more: "headphones devices pair bluetui",
                detail: Bluez.summaryValue,
                run: () => Shell.openPanel("bluetooth", Shell.screen)
            }
        ] : []),
        {
            name: "audio",
            more: "volume sound speaker microphone sink wiremix",
            detail: Audio.muted ? "muted" : Audio.volume >= 0 ? `${Audio.volume}%` : "",
            run: () => Shell.openPanel("audio", Shell.screen)
        },
        ...(Tailscale.available ? [
            {
                name: "tailscale",
                more: "vpn mullvad exit node tailnet",
                detail: Tailscale.summary,
                run: () => Shell.toggle("tailscale", Shell.screen)
            },
            {
                name: Tailscale.hasMullvad ? "mullvad" : "exit node",
                more: "vpn mullvad exit node tailscale privacy toggle",
                detail: Tailscale.exitActive ? `off, ${Tailscale.exitNode.shortLabel}` : `on, ${Tailscale.quickLabel}`,
                run: Tailscale.canToggleExit && !Tailscale.busy ? () => Tailscale.toggleExit() : null
            },
            {
                name: Tailscale.connected ? "disconnect tailscale" : "connect tailscale",
                more: "vpn tailnet toggle",
                detail: Tailscale.tailnet,
                run: !Tailscale.busy ? () => Tailscale.toggle() : null
            }
        ] : []),
        {
            name: "notifications",
            more: "messages alerts history",
            detail: Notices.list.length > 0 ? `${Notices.list.length}` : "none",
            run: () => Shell.toggle("notices", Shell.screen)
        },
        {
            name: "do not disturb",
            more: "quiet silence notifications",
            detail: Notices.quiet ? "on" : "off",
            run: () => Notices.quiet = !Notices.quiet
        },
        {
            name: "clipboard",
            more: "history copy paste",
            detail: "",
            run: () => Shell.toggle("clipboard", Shell.screen)
        },
        {
            name: "clear clipboard history",
            more: "forget delete copy",
            detail: "",
            confirm: true,
            run: () => Clipboard.clear()
        },
        {
            name: "keyboard shortcuts",
            more: "keys bindings help cheatsheet",
            detail: "",
            run: () => Shell.toggle("keys", Shell.screen)
        },
        {
            name: "keep awake",
            more: "caffeine idle lock screen on",
            detail: Awake.on ? "on" : "off",
            run: () => Awake.on = !Awake.on
        },
        ...Theme.families.map(family => ({
                    name: family,
                    kind: "theme",
                    more: "style colors palette",
                    detail: family === Theme.family ? "in use" : "",
                    group: "style",
                    image: picture(Wallpapers.files(family, Theme.mode)[Wallpapers.index]),
                    imageWidth: 1200,
                    run: () => Theme.pickFamily(family)
                })),
        {
            name: "light or dark",
            more: "style theme mode switch",
            detail: Theme.mode === "dark" ? "to light" : "to dark",
            group: "style",
            run: () => Theme.switchMode()
        },
        {
            name: "night light",
            more: "style warm blue sunset temperature",
            detail: NightLight.on ? "on" : "off",
            group: "style",
            run: () => NightLight.on = !NightLight.on
        },
        ...Wallpapers.names.map((name, index) => ({
                    name,
                    kind: "wallpaper",
                    more: "style background picture",
                    detail: index === Wallpapers.index ? "in use" : "",
                    group: "style",
                    image: picture(Wallpapers.paths[index]),
                    imageWidth: 1200,
                    run: () => Wallpapers.pick(index)
                })),
        ...(Capture.since ? [
                {
                    name: "stop recording",
                    more: "capture video screen end",
                    detail: Capture.time,
                    group: "capture",
                    run: () => Capture.stop()
                }
            ] : []),
        {
            name: "screenshot region",
            more: "capture picture window",
            detail: "drag, or click a window",
            group: "capture",
            run: () => Capture.take("region")
        },
        {
            name: "screenshot screen",
            more: "capture picture full",
            detail: "",
            group: "capture",
            run: () => Capture.take("screen")
        },
        {
            name: "copy text",
            more: "capture screen ocr read extract",
            detail: "from a region",
            group: "capture",
            run: () => Capture.take("text")
        },
        {
            name: "pick a color",
            more: "capture screen picker hex",
            detail: "copies its hex code",
            group: "capture",
            run: () => Capture.take("color")
        },
        ...(Capture.since ? [] : [["region", "drag, or click a window"], ["screen", "without sound"], ["sound", "screen and what plays"]].map(([what, detail]) => ({
                        name: what === "sound" ? "record with sound" : `record ${what}`,
                        more: "capture video screen recording audio",
                        detail,
                        group: "capture",
                        run: () => Capture.record(what)
                    }))),
        {
            name: "lock",
            more: "screen",
            detail: "",
            group: "power",
            run: () => root.session("lock", Config.lock)
        },
        {
            name: "suspend",
            more: "sleep",
            detail: "",
            group: "power",
            run: () => root.session("suspend", ["systemctl", "suspend"])
        },
        {
            name: "log out",
            more: "logout exit quit",
            detail: "",
            group: "power",
            confirm: true,
            run: () => root.session("log out", ["uwsm", "stop"])
        },
        {
            name: "restart",
            more: "reboot",
            detail: Machine.restartNeeded ? "needed" : "",
            group: "power",
            confirm: true,
            run: () => root.session("restart", ["systemctl", "reboot"])
        },
        {
            name: "shut down",
            more: "shutdown power off poweroff",
            detail: "",
            group: "power",
            confirm: true,
            run: () => root.session("shut down", ["systemctl", "poweroff"])
        }
    ]

    function picture(path: var): string {
        return path ? `file://${path}` : "";
    }

    // Each program gets its own systemd scope, so it outlives the shell. An app's desktop
    // entry, when there is one, names the scope and may set the working directory.
    function launch(command: var, entry: var): void {
        Quickshell.execDetached({
            command: ["uwsm", "app", ...(entry ? ["-a", entry.id] : []), "--", ...command],
            workingDirectory: entry?.workingDirectory || Quickshell.env("HOME")
        });
    }

    function inTerminal(command: var): void {
        launch([...Config.terminal, Quickshell.shellPath("run.sh"), ...command]);
    }

    function session(name: string, command: var): void {
        sessionCommand.name = name;
        sessionCommand.exec(command);
    }

    Process {
        id: sessionCommand

        property string name

        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (code !== 0)
                Quickshell.execDetached(["notify-send", "--app-name=Solforge", "--urgency=critical", `Could not ${name}`, errors.text.trim()]);
        }
    }
}
