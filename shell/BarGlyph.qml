import QtQuick

// 1px architectural wireframe glyphs for the right side of the bar:
//   "wired", "wifi", "offline", "bt", "vol"
Canvas {
    id: root

    property string kind: ""
    property color color: Theme.dim
    property color hair: Theme.hair
    property color sheet: Theme.sheet
    // 0..100 for wifi signal or volume level; -1 when unknown.
    property int level: -1
    // Marks a connected Bluetooth device.
    property bool active: false
    // Draws a muted / disabled / offline slash.
    property bool slashed: false

    implicitWidth: 16
    implicitHeight: 16
    antialiasing: true

    onKindChanged: requestPaint()
    onColorChanged: requestPaint()
    onHairChanged: requestPaint()
    onSheetChanged: requestPaint()
    onLevelChanged: requestPaint()
    onActiveChanged: requestPaint()
    onSlashedChanged: requestPaint()

    function strokeSlash(ctx: var): void {
        ctx.save();
        ctx.lineCap = "round";
        ctx.strokeStyle = root.sheet;
        ctx.lineWidth = 3.0;
        ctx.beginPath();
        ctx.moveTo(2.4, 13.6);
        ctx.lineTo(13.6, 2.4);
        ctx.stroke();

        ctx.strokeStyle = root.color;
        ctx.lineWidth = 1.25;
        ctx.beginPath();
        ctx.moveTo(2.4, 13.6);
        ctx.lineTo(13.6, 2.4);
        ctx.stroke();
        ctx.restore();
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.clearRect(0, 0, width, height);
        ctx.strokeStyle = root.color;
        ctx.fillStyle = root.color;
        ctx.lineWidth = 1.2;
        ctx.lineCap = "square";
        ctx.lineJoin = "miter";

        if (kind === "wired") {
            // Orthogonal three-node bus diagram.
            ctx.strokeRect(6.2, 1.8, 3.6, 3.6);
            ctx.strokeRect(1.8, 10.6, 3.6, 3.6);
            ctx.strokeRect(10.6, 10.6, 3.6, 3.6);
            ctx.beginPath();
            ctx.moveTo(8.0, 5.4);
            ctx.lineTo(8.0, 8.2);
            ctx.moveTo(3.6, 8.2);
            ctx.lineTo(12.4, 8.2);
            ctx.moveTo(3.6, 8.2);
            ctx.lineTo(3.6, 10.6);
            ctx.moveTo(12.4, 8.2);
            ctx.lineTo(12.4, 10.6);
            ctx.stroke();
        } else if (kind === "wifi" || kind === "offline") {
            const cx = 8.0;
            const cy = 13.2;
            const start = -3 * Math.PI / 4;
            const end = -Math.PI / 4;
            const rings = [
                { r: 3.9, min: 15 },
                { r: 7.0, min: 45 },
                { r: 10.1, min: 75 }
            ];
            ctx.lineCap = "round";
            for (const ring of rings) {
                const on = kind === "offline" || root.level < 0 || root.level >= ring.min;
                ctx.strokeStyle = on ? root.color : root.hair;
                ctx.beginPath();
                ctx.arc(cx, cy, ring.r, start, end);
                ctx.stroke();
            }
            ctx.fillStyle = root.color;
            ctx.beginPath();
            ctx.arc(cx, cy - 0.3, 1.15, 0, Math.PI * 2);
            ctx.fill();
            if (kind === "offline" || root.slashed)
                strokeSlash(ctx);
        } else if (kind === "bt") {
            ctx.lineCap = "round";
            ctx.lineJoin = "miter";
            ctx.beginPath();
            ctx.moveTo(8.0, 1.8);
            ctx.lineTo(8.0, 14.2);
            ctx.moveTo(4.4, 5.2);
            ctx.lineTo(11.6, 11.0);
            ctx.lineTo(8.0, 14.2);
            ctx.moveTo(4.4, 10.8);
            ctx.lineTo(11.6, 5.0);
            ctx.lineTo(8.0, 1.8);
            ctx.stroke();

            if (root.active && !root.slashed) {
                ctx.fillStyle = root.color;
                ctx.fillRect(1.3, 7.2, 1.5, 1.5);
                ctx.fillRect(13.2, 7.2, 1.5, 1.5);
            }
            if (root.slashed)
                strokeSlash(ctx);
        } else if (kind === "vol") {
            // Wireframe speaker cone.
            ctx.lineJoin = "miter";
            ctx.beginPath();
            ctx.moveTo(1.6, 6.0);
            ctx.lineTo(4.1, 6.0);
            ctx.lineTo(7.4, 3.0);
            ctx.lineTo(7.4, 13.0);
            ctx.lineTo(4.1, 10.0);
            ctx.lineTo(1.6, 10.0);
            ctx.closePath();
            ctx.stroke();

            ctx.lineCap = "round";
            if (root.slashed) {
                ctx.beginPath();
                ctx.moveTo(10.2, 5.9);
                ctx.lineTo(14.4, 10.1);
                ctx.moveTo(14.4, 5.9);
                ctx.lineTo(10.2, 10.1);
                ctx.stroke();
            } else {
                const arcs = [
                    { r: 2.9, min: 1 },
                    { r: 5.2, min: 34 },
                    { r: 7.5, min: 68 }
                ];
                for (const arc of arcs) {
                    const on = root.level < 0 || root.level >= arc.min;
                    ctx.strokeStyle = on ? root.color : root.hair;
                    ctx.beginPath();
                    ctx.arc(7.6, 8.0, arc.r, -0.72, 0.72);
                    ctx.stroke();
                }
            }
        }
    }
}
