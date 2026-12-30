import QtQuick
import Quickshell
import Quickshell.Wayland

// Tailscale and Mullvad exit-node controls, hanging from the bar.
Sheet {
    id: root

    readonly property var actions: {
        const busy = Tailscale.busy;
        const guard = fn => busy ? null : fn;

        if (Tailscale.backendState === "NeedsLogin") {
            return [
                {
                    name: "log in to tailscale",
                    detail: "opens terminal",
                    run: guard(() => {
                        Shell.close();
                        Tailscale.login();
                    })
                }
            ];
        }

        if (!Tailscale.connected) {
            return [
                {
                    name: "connect tailscale",
                    detail: Tailscale.tailnet,
                    run: guard(() => Tailscale.connect())
                },
                {
                    name: Tailscale.hasMullvad ? "connect with mullvad" : "connect with exit node",
                    detail: Tailscale.quickLabel,
                    run: guard(() => Tailscale.toggleExit())
                }
            ];
        }

        const list = [];
        if (Tailscale.exitActive) {
            list.push({
                name: Tailscale.mullvadActive ? "turn off mullvad" : "turn off exit node",
                detail: Tailscale.exitNode.shortLabel,
                run: guard(() => Tailscale.clearExitNode())
            });
        } else if (Tailscale.locations.length > 0) {
            list.push({
                name: Tailscale.hasMullvad ? "mullvad nearest" : "nearest exit node",
                detail: "auto",
                run: guard(() => Tailscale.useAutoExit())
            });
        }

        list.push({
            name: "disconnect tailscale",
            detail: Tailscale.tailnet,
            run: guard(() => Tailscale.disconnect())
        });

        if (Tailscale.allowLan !== null) {
            list.push({
                name: "allow local network",
                detail: Tailscale.allowLan ? "on" : "off",
                run: guard(() => Tailscale.toggleAllowLan())
            });
        }

        if (Tailscale.locations.length > 0) {
            list.push({ line: true });
            if (Tailscale.exitActive && !Tailscale.autoExit) {
                list.push({
                    name: "nearest",
                    detail: "auto",
                    run: guard(() => Tailscale.useAutoExit())
                });
            }
            for (const loc of Tailscale.locations) {
                list.push({
                    name: loc.name,
                    detail: loc.active ? (Tailscale.autoExit ? "auto" : "active") : !loc.online ? "offline" : loc.mullvad ? loc.country : "tailnet",
                    run: !loc.online && !loc.active ? null : guard(loc.active ? () => Tailscale.clearExitNode() : () => Tailscale.setExitNode(loc.target))
                });
            }
        }

        return list;
    }

    from: bar?.tailscaleCenter ?? width
    picks: list
    keys: ({
            [Qt.Key_Space]: () => {
                if (Tailscale.canToggleExit && !Tailscale.busy)
                    Tailscale.toggleExit();
            },
            [Qt.Key_R]: () => Tailscale.refresh()
        })
    WlrLayershell.namespace: "solforge:tailscale"

    Connections {
        target: Tailscale

        function onAvailableChanged(): void {
            if (!Tailscale.available)
                Shell.close();
        }
    }

    CellRow {
        visible: Tailscale.error !== ""

        Cell {
            width: 458
            label: "error"
            labelColor: Theme.red
            value: Tailscale.error
        }
    }

    CellRow {
        visible: Tailscale.connected && Tailscale.health.length > 0

        Cell {
            width: 458
            label: "notice"
            labelColor: Theme.ink
            value: Tailscale.health.join("\n")
        }
    }

    CellRow {
        Cell {
            width: 229
            label: "tailscale"
            value: Tailscale.busy ? Tailscale.busyLabel : Tailscale.stateLabel
            note: [Tailscale.selfName, Tailscale.selfIp].filter(s => s).join(", ") || Tailscale.tailnet
            noteColor: Tailscale.down ? Theme.ink : Theme.dim
        }
        Cell {
            width: 229
            label: "exit node"
            labelColor: Tailscale.exitOffline ? Theme.red : Theme.dim
            value: Tailscale.exitActive ? Tailscale.exitNode.label : Tailscale.connected ? "off" : ""
            note: {
                if (Tailscale.exitOffline)
                    return "offline";
                if (Tailscale.exitActive) {
                    const parts = [];
                    if (Tailscale.autoExit)
                        parts.push("auto");
                    if (Tailscale.mullvadActive)
                        parts.push("mullvad");
                    if (Tailscale.exitNode.hostName && Tailscale.exitNode.hostName !== Tailscale.exitNode.label)
                        parts.push(Tailscale.exitNode.hostName);
                    else if (Tailscale.exitNode.ip)
                        parts.push(Tailscale.exitNode.ip);
                    return parts.join(", ");
                }
                if (Tailscale.connected)
                    return Tailscale.locations.length > 0 ? "direct internet" : "no exit nodes";
                return "";
            }
            noteColor: Tailscale.exitOffline ? Theme.red : Theme.dim
        }
    }

    Item {
        width: 1
        height: 10
    }
    PickList {
        id: list
        items: root.actions
        onItemsChanged: {
            if (items.length === 0)
                current = 0;
            else if (current >= items.length || items[current]?.line)
                current = 0;
        }
        onPicked: item => item.run?.()
    }
    Item {
        width: 1
        height: 10
    }
}
