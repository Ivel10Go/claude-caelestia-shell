// Every mascot animation side by side, without installing the shell.
//
//     qml mascot/preview.qml        (qt6-declarative / qt6-tools)
//
// The one-shots (wave, celebrate) replay themselves on a delay so the whole
// board keeps moving; in the shell they fire once, on a hover or a reply.

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import "../shell/modules/mascot"

Window {
    id: win

    readonly property color surface: "#1F1E1D"
    readonly property color raised: "#262624"
    readonly property color muted: "#8F8B82"
    readonly property color coral: "#D97757"

    width: 780
    height: 300
    visible: true
    title: "Claude mascot animations"
    color: surface

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 24

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 16

            Repeater {
                model: ["idle", "think", "curl", "wave", "celebrate", "sleep"]

                ColumnLayout {
                    id: card

                    required property string modelData

                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 112
                        Layout.preferredHeight: 132

                        radius: 10
                        color: win.raised

                        ClaudeMascot {
                            id: mascot

                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 8

                            mascotSize: 64
                            markColor: win.coral
                            holeColor: win.raised
                            sparkSource: Qt.resolvedUrl("../assets/claude-spark.svg")
                            animation: card.modelData

                            onFinished: replay.restart()
                        }

                        // One-shots go quiet for a beat, then run again.
                        Timer {
                            id: replay

                            interval: 1400
                            onTriggered: {
                                mascot.playing = false;
                                Qt.callLater(() => mascot.playing = true);
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: card.modelData
                        color: win.muted
                        font.family: "monospace"
                        font.pixelSize: 13
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "shell/modules/mascot/ClaudeMascot.qml"
            color: win.muted
            font.family: "monospace"
            font.pixelSize: 12
            opacity: 0.7
        }
    }
}
