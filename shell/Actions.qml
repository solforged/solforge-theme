pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Everything the shell can do, for the panel and the menu, and how it starts programs.
//   run: null when it cannot be done now   confirm: needs a second Enter
//   power: also in the power menu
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
            name: "system panel",
            more: "status generation kernel memory",
            detail: Machine.generation > 0 ? `generation ${Machine.generation}` : "",
            run: () => Shell.toggle("panel", Shell.screen)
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
        {
            name: "light or dark",
            more: "theme mode switch",
            detail: Theme.mode === "dark" ? "to light" : "to dark",
            run: () => Theme.switchMode()
        },
        {
            name: "next wallpaper",
            more: "background picture",
            detail: Wallpapers.count > 0 ? `${Wallpapers.name}, ${Wallpapers.index + 1} of ${Wallpapers.count}` : "",
            run: Wallpapers.count > 1 ? () => Wallpapers.next() : null
        },
        {
            name: "lock",
            more: "screen",
            detail: "",
            power: true,
            run: () => root.session("lock", Config.lock)
        },
        {
            name: "suspend",
            more: "sleep",
            detail: "",
            power: true,
            run: () => root.session("suspend", ["systemctl", "suspend"])
        },
        {
            name: "log out",
            more: "logout exit quit",
            detail: "",
            power: true,
            confirm: true,
            run: () => root.session("log out", ["uwsm", "stop"])
        },
        {
            name: "restart",
            more: "reboot",
            detail: Machine.restartNeeded ? "needed" : "",
            power: true,
            confirm: true,
            run: () => root.session("restart", ["systemctl", "reboot"])
        },
        {
            name: "shut down",
            more: "shutdown power off poweroff",
            detail: "",
            power: true,
            confirm: true,
            run: () => root.session("shut down", ["systemctl", "poweroff"])
        }
    ]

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
