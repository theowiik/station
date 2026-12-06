import QtQuick
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // The running containers, as { name, image, status, ports }.
    property var containers: []

    Process {
        id: ps
        command: ["docker", "ps", "--format", "{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.containers = text.split("\n").filter(line => line.length > 0).map(line => {
                    const [name, image, status, ports] = line.split("\t");
                    return { name, image, status, ports };
                });
            }
        }
    }

    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 5000
        onTriggered: ps.running = true
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DankNFIcon {
                name: "docker"
                size: root.iconSize
                color: Theme.widgetIconColor
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.containers.length
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                color: Theme.widgetTextColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: 1

            DankNFIcon {
                name: "docker"
                size: root.iconSize
                color: Theme.widgetIconColor
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.containers.length
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                color: Theme.widgetTextColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    // "0.0.0.0:5173->5173/tcp, [::]:5173->5173/tcp" becomes "5173 → 5173".
    function shortPorts(ports) {
        const seen = [];
        for (const part of ports.split(", ")) {
            const m = part.match(/:(\d+(?:-\d+)?)->(\S+?)(?:\/tcp)?$/);
            const p = m ? m[1] + " → " + m[2] : part.replace("/tcp", "");
            if (p && !seen.includes(p))
                seen.push(p);
        }
        return seen.join(", ");
    }

    // Table columns as parts of the width.
    readonly property var columns: [0.3, 0.26, 0.24, 0.2]

    component Cells: Row {
        id: cells

        property var texts: []
        property bool header: false

        width: parent.width
        height: 34

        Repeater {
            model: cells.texts

            StyledText {
                required property int index
                required property string modelData

                width: cells.width * root.columns[index]
                height: cells.height
                leftPadding: Theme.spacingM + (!cells.header && index === 2 ? 12 : 0)
                rightPadding: Theme.spacingS
                verticalAlignment: Text.AlignVCenter
                text: modelData
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                maximumLineCount: 1
                font.pixelSize: cells.header ? Theme.fontSizeSmall : Theme.fontSizeMedium
                font.weight: cells.header || index === 0 ? Font.Medium : Font.Normal
                color: cells.header || index === 0 ? Theme.surfaceText : Theme.surfaceVariantText
            }
        }
    }

    popoutContent: Component {
        PopoutComponent {
            headerText: "Docker"
            detailsText: root.containers.length === 1 ? "1 container running" : root.containers.length + " containers running"
            showCloseButton: true

            StyledRect {
                width: parent.width
                height: table.implicitHeight
                radius: Theme.cornerRadius
                color: Theme.surfaceContainerHigh
                clip: true

                Column {
                    id: table
                    width: parent.width

                    Cells {
                        header: true
                        texts: ["NAME", "IMAGE", "STATUS", "PORTS"]
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.outlineVariant
                    }

                    StyledText {
                        visible: root.containers.length === 0
                        width: parent.width
                        height: 48
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "No containers are running"
                        color: Theme.surfaceVariantText
                    }

                    Repeater {
                        model: root.containers

                        Rectangle {
                            required property int index
                            required property var modelData

                            width: table.width
                            height: 34
                            color: index % 2 ? Theme.surfaceContainerHighest : "transparent"

                            Cells {
                                texts: [modelData.name, modelData.image, modelData.status, root.shortPorts(modelData.ports)]
                            }

                            // Green when running and healthy, orange otherwise.
                            Rectangle {
                                x: table.width * root.columns[0] + table.width * root.columns[1] + Theme.spacingM
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: /unhealthy|starting|Restarting|Paused/.test(modelData.status) ? Theme.warning : Theme.success
                            }
                        }
                    }
                }
            }
        }
    }

    popoutWidth: 880
}
