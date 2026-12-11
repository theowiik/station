import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property var phrases: ["hi!", "hello there", "looking good today", "drink some water", "nice code", "time to stretch?", "I'm watching you", "have a great day"]
    property string speech: ""
    property bool talking: false

    Timer {
        running: true
        repeat: true
        interval: 5000
        onTriggered: {
            root.speech = root.phrases[Math.floor(Math.random() * root.phrases.length)];
            root.talking = true;
            quietTimer.restart();
            interval = (30 + Math.random() * 40) * 60 * 1000;
        }
    }

    Timer {
        id: quietTimer
        interval: 5000
        onTriggered: root.talking = false
    }

    component Bubble: Item {
        id: bubble

        readonly property real tail: 6

        height: root.iconSize
        width: root.talking ? body.width + tail : 0
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            id: body
            anchors.left: tip.right
            anchors.leftMargin: -1
            height: parent.height
            width: label.implicitWidth + 2 * Theme.spacingS
            radius: height / 2
            color: "white"

            StyledText {
                id: label
                anchors.centerIn: parent
                text: root.speech
                color: "black"
                font.pixelSize: Theme.fontSizeSmall
            }
        }

        Shape {
            id: tip
            anchors.left: parent.left
            width: bubble.tail
            height: parent.height
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"
                fillColor: "white"
                startX: tip.width
                startY: tip.height * 0.3
                PathLine {
                    x: 0
                    y: tip.height * 0.5
                }
                PathLine {
                    x: tip.width
                    y: tip.height * 0.7
                }
            }
        }
    }

    // Whether (x, y) on his face, -1 to 1 with y down, is an eye or the mouth.
    function onFeature(x, y, half) {
        for (const ex of [-0.28, 0.28]) {
            const dx = (x - ex) / 0.1;
            const dy = (y + 0.28) / 0.24;
            if (dx * dx + dy * dy <= 1)
                return true;
        }
        const d = Math.hypot(x, y);
        const angle = Math.atan2(y, x);
        if (Math.abs(d - 0.6) <= half && angle >= 0.436 && angle <= 2.705)
            return true;
        const ax = Math.abs(x);
        if (Math.hypot(ax - 0.544, y - 0.254) <= half)
            return true;
        const t = Math.max(0, Math.min(1, ((ax - 0.48) * 0.12 + (y - 0.2) * 0.11) / 0.0265));
        return Math.hypot(ax - 0.48 - 0.12 * t, y - 0.2 - 0.11 * t) <= half;
    }

    // Draws him as a lit ball looking at (lookX, lookY).
    function paintFace(ctx, n, lookX, lookY) {
        const yaw = lookX * 0.6;
        const pitch = lookY * 0.45;
        const ca = Math.cos(yaw), sa = Math.sin(yaw);
        const cb = Math.cos(pitch), sb = Math.sin(pitch);
        const half = Math.max(0.05, 1.1 / n);
        const skin = Theme.primary;
        const ink = Theme.primaryText;

        for (let j = 0; j < n; j++) {
            for (let i = 0; i < n; i++) {
                const u = (i + 0.5) / n * 2 - 1;
                const v = (j + 0.5) / n * 2 - 1;
                const r2 = u * u + v * v;
                if (r2 > 1)
                    continue;
                const z = Math.sqrt(1 - r2);

                const x1 = u * ca - z * sa;
                const z1 = u * sa + z * ca;
                const y2 = v * cb - z1 * sb;
                const z2 = v * sb + z1 * cb;
                const isInk = z2 > 0 && onFeature(x1, y2, half);

                const light = Math.max(0, -0.45 * u - 0.55 * v + 0.7 * z);
                const shade = Math.round((0.75 + 0.25 * light) * 10) / 10;
                // A soft shine above his eye.
                const spot = -0.45 * u - 0.6 * v + 0.661 * z;
                const shine = spot > 0.993 ? 0.25 : spot > 0.975 ? 0.12 : 0;
                const r = skin.r * shade, g = skin.g * shade, b = skin.b * shade;
                ctx.fillStyle = isInk ? ink : Qt.rgba(r + (1 - r) * shine, g + (1 - g) * shine, b + (1 - b) * shine, 1);
                ctx.fillRect(i, j, 1, 1);
            }
        }
    }

    component Face: Item {
        id: face

        property real size: 20
        property int pixels: 32
        // -1 to 1 on each axis.
        property real lookX: 0
        property real lookY: 0

        Behavior on lookX {
            NumberAnimation {
                duration: 500
                easing.type: Easing.OutCubic
            }
        }
        Behavior on lookY {
            NumberAnimation {
                duration: 500
                easing.type: Easing.OutCubic
            }
        }

        width: size
        height: size

        readonly property var paintInputs: [lookX, lookY, pixels, Theme.primary, Theme.primaryText]
        onPaintInputsChanged: canvas.requestPaint()

        // Canvas `smooth: false` isn't reliable, so scale through a texture.
        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: canvas
            hideSource: true
            smooth: false
        }

        Canvas {
            id: canvas
            width: face.pixels
            height: face.pixels

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                root.paintFace(ctx, width, face.lookX, face.lookY);
            }
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            Face {
                size: root.iconSize
                pixels: 16
            }

            Bubble {}
        }
    }

    verticalBarPill: Component {
        Face {
            size: root.iconSize
            pixels: 16
        }
    }

    popoutContent: Component {
        PopoutComponent {
            id: popout

            headerText: "Station"
            showCloseButton: true

            // Follows the cursor inside the popout; Wayland doesn't say where it is outside.
            HoverHandler {
                onPointChanged: {
                    if (!hovered)
                        return;
                    const p = bigFace.mapFromItem(popout, point.position.x, point.position.y);
                    bigFace.lookX = Math.max(-1, Math.min(1, (p.x - bigFace.width / 2) / 120));
                    bigFace.lookY = Math.max(-1, Math.min(1, (p.y - bigFace.height / 2) / 120));
                }
                onHoveredChanged: {
                    if (!hovered) {
                        bigFace.lookX = 0;
                        bigFace.lookY = 0;
                    }
                }
            }

            Item {
                width: parent.width
                height: 260

                Face {
                    id: bigFace
                    anchors.centerIn: parent
                    size: 220
                    pixels: 44
                    lookY: -1
                }
            }
        }
    }

    popoutWidth: 320
    popoutHeight: 340
}
