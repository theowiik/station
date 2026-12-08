import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // What he says now and then, in a speech bubble to his right.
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

    // Whether the point (x, y) on his flat face, from -1 to 1 with y down, is
    // part of an eye or the mouth. `half` is half the line width of the mouth.
    function onFeature(x, y, half) {
        // The eyes: two upright ovals.
        for (const ex of [-0.28, 0.28]) {
            const dx = (x - ex) / 0.1;
            const dy = (y + 0.28) / 0.24;
            if (dx * dx + dy * dy <= 1)
                return true;
        }
        // The smile: an arc round the middle, from 25 to 155 degrees.
        const d = Math.hypot(x, y);
        const angle = Math.atan2(y, x);
        if (Math.abs(d - 0.6) <= half && angle >= 0.436 && angle <= 2.705)
            return true;
        // Round ends of the smile, and the little creases at both ends.
        const ax = Math.abs(x);
        if (Math.hypot(ax - 0.544, y - 0.254) <= half)
            return true;
        const t = Math.max(0, Math.min(1, ((ax - 0.48) * 0.12 + (y - 0.2) * 0.11) / 0.0265));
        return Math.hypot(ax - 0.48 - 0.12 * t, y - 0.2 - 0.11 * t) <= half;
    }

    // Draws him as a lit ball on the n by n canvas `ctx`, turned to look at
    // (lookX, lookY). Each pixel is a point on the ball: turning it back by the
    // look angles tells where it is on his face.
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

                // Undo the turn to the side, then the tilt up or down.
                const x1 = u * ca - z * sa;
                const z1 = u * sa + z * ca;
                const y2 = v * cb - z1 * sb;
                const z2 = v * sb + z1 * cb;
                const isInk = z2 > 0 && onFeature(x1, y2, half);

                // Light from the upper left, in a few flat bands like pixel art.
                const light = Math.max(0, -0.45 * u - 0.55 * v + 0.7 * z);
                const shade = Math.round((0.75 + 0.25 * light) * 10) / 10;
                // A soft shine up and to the left, above his eye: a faint
                // ring with a slightly brighter middle, mixed toward white.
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
        // How many pixels wide he is drawn, before being scaled up to size.
        property int pixels: 32
        // Where he looks, from -1 to 1 on each axis.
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

        // Drawn at `pixels` resolution, then shown at full size through a
        // texture without smoothing (the canvas's own `smooth: false` isn't
        // reliable and blurs him after a restart).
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

            // He follows the cursor anywhere in the popout, and looks straight
            // ahead again when it leaves (outside it, Wayland doesn't tell
            // where the cursor is). Before it moves, the cursor is still on
            // the bar above, where he was clicked.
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
