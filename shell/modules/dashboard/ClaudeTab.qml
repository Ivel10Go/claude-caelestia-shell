pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services
import qs.utils
import "../mascot"

Item {
    id: root

    // Anthropic/Claude palette
    readonly property color cCoral: "#D97757"
    readonly property color cSurface: "#1F1E1D"
    readonly property color cRaised: "#262624"
    readonly property color cBorder: "#3E3E3B"
    readonly property color cText: "#F5F4EF"
    readonly property color cMuted: "#8F8B82"

    property string claudeBin: ""
    property string sessionId: ""
    property bool hasSession: false
    property bool busy: false
    property string transcript: ""
    property int elapsed: 0

    // What the little mascot in the status row is doing when it is not busy —
    // it hops once after a reply lands, then goes back to idling.
    property string mascotMood: "idle"

    readonly property bool ready: claudeBin !== "" && sessionId !== ""

    function escapeHtml(str) {
        return str.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    // Minimal markdown: fenced code, inline code, bold. Everything else stays literal.
    function renderMarkdown(str) {
        const parts = escapeHtml(str).split("```");
        let out = "";

        for (let i = 0; i < parts.length; i++) {
            if (i % 2 === 1) {
                const body = parts[i].replace(/^[a-zA-Z0-9_+-]*\n/, "");
                out += "<pre style=\"background-color: #262624; color: " + root.cText + "; padding: 8px; margin: 6px 0;\">" + body + "</pre>";
            } else {
                out += parts[i].replace(/`([^`\n]+)`/g, "<span style=\"color: " + root.cCoral + ";\">$1</span>").replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>").replace(/\n/g, "<br>");
            }
        }
        return out;
    }

    // Claude Code shows your turn as "> text" and its own as a coral "⏺" bullet.
    function appendEntry(role, text) {
        if (role === "user")
            transcript += "<p style=\"margin: 0 0 14px 0; color: " + root.cMuted + ";\">&gt; " + escapeHtml(text).replace(/\n/g, "<br>") + "</p>";
        else
            transcript += "<p style=\"margin: 0 0 16px 0; color: " + root.cText + ";\">" + "<span style=\"color: " + root.cCoral + ";\">⏺</span>  " + renderMarkdown(text) + "</p>";

        chatArea.text = transcript;
        scrollToBottom();
    }

    function scrollToBottom() {
        Qt.callLater(() => {
            chatFlickable.contentY = Math.max(0, chatFlickable.contentHeight - chatFlickable.height);
        });
    }

    function newSession() {
        transcript = "";
        chatArea.text = "";
        hasSession = false;
        busy = false;
        uuidGen.running = true;
    }

    function send(text) {
        const prompt = text.trim();
        if (prompt === "" || busy || !ready)
            return;

        appendEntry("user", prompt);
        busy = true;
        elapsed = 0;

        // Prompt is its own argv entry — never interpolated into a shell string.
        askProc.command = hasSession ? [claudeBin, "-p", "--resume", sessionId, prompt] : [claudeBin, "-p", "--session-id", sessionId, prompt];
        askProc.running = true;
    }

    implicitWidth: 840
    implicitHeight: 500

    Component.onCompleted: {
        uuidGen.running = true;
        binResolver.running = true;
    }

    Timer {
        running: root.busy
        interval: 1000
        repeat: true
        onTriggered: root.elapsed++
    }

    Process {
        id: binResolver

        running: false
        // Login shell so PATH additions like ~/.local/bin are picked up.
        command: ["zsh", "-lc", "command -v claude || echo $HOME/.local/bin/claude"]
        stdout: StdioCollector {
            onStreamFinished: root.claudeBin = this.text.trim().split("\n").pop()
        }
    }

    Process {
        id: uuidGen

        running: false
        command: ["uuidgen"]
        stdout: StdioCollector {
            onStreamFinished: root.sessionId = this.text.trim()
        }
    }

    Process {
        id: askProc

        property string errBuf: ""

        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const reply = this.text.trim();
                if (reply !== "") {
                    root.appendEntry("assistant", reply);
                    root.hasSession = true;
                    root.mascotMood = "celebrate";
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: askProc.errBuf = this.text.trim()
        }
        onExited: code => {
            if (code !== 0)
                root.appendEntry("assistant", qsTr("Failed") + " (exit " + code + ")" + (errBuf !== "" ? "\n\n```\n" + errBuf + "\n```" : ""));
            errBuf = "";
            root.busy = false;
        }
    }

    StyledRect {
        anchors.fill: parent

        radius: Tokens.rounding.large
        color: root.cSurface

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Tokens.padding.large
            spacing: Tokens.spacing.small

            // ── Title row ─────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: Tokens.spacing.small
                spacing: Tokens.spacing.small

                Image {
                    source: Qt.resolvedUrl("../../assets/claude-code.svg")
                    sourceSize.width: 22
                    sourceSize.height: 22
                    smooth: true
                }

                StyledText {
                    text: "Claude Code"
                    color: root.cText
                    font: Tokens.font.mono.small
                }

                Item {
                    Layout.fillWidth: true
                }

                StyledText {
                    text: root.hasSession ? "session " + root.sessionId.substring(0, 8) : root.ready ? qsTr("ready") : qsTr("starting…")
                    color: root.cMuted
                    font: Tokens.font.mono.small
                }

                StyledRect {
                    implicitWidth: 26
                    implicitHeight: 26

                    radius: Tokens.rounding.small
                    color: "transparent"

                    StateLayer {
                        radius: parent.radius
                        color: root.cText
                        onClicked: root.newSession()
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "restart_alt"
                        color: root.cMuted
                    }
                }
            }

            // ── Conversation / welcome ────────────────────────────────
            StyledFlickable {
                id: chatFlickable

                Layout.fillWidth: true
                Layout.fillHeight: true

                contentWidth: width
                contentHeight: Math.max(chatArea.implicitHeight, welcome.implicitHeight) + Tokens.padding.small * 2
                flickableDirection: Flickable.VerticalFlick

                StyledScrollBar.vertical: StyledScrollBar {
                    flickable: chatFlickable
                }

                TextEdit {
                    id: chatArea

                    width: chatFlickable.width - Tokens.padding.small * 2
                    x: Tokens.padding.small
                    y: Tokens.padding.small

                    visible: root.transcript !== ""
                    readOnly: true
                    selectByMouse: true
                    cursorVisible: false
                    textFormat: TextEdit.RichText
                    wrapMode: TextEdit.Wrap
                    font: Tokens.font.mono.small
                    color: root.cText
                    selectionColor: Qt.alpha(root.cCoral, 0.4)
                }

                // The CLI's splash: spark, greeting, hints, cwd.
                ColumnLayout {
                    id: welcome

                    x: Tokens.padding.small
                    y: Tokens.padding.small
                    width: chatFlickable.width - Tokens.padding.small * 2

                    visible: root.transcript === ""
                    spacing: Tokens.spacing.small

                    RowLayout {
                        spacing: Tokens.spacing.small

                        Image {
                            source: Qt.resolvedUrl("../../assets/claude-spark.svg")
                            sourceSize.width: 17
                            sourceSize.height: 17
                            smooth: true
                        }

                        StyledText {
                            text: qsTr("Welcome to Claude Code!")
                            color: root.cText
                            font: Tokens.font.mono.small
                        }
                    }

                    StyledText {
                        Layout.topMargin: Tokens.spacing.small
                        Layout.leftMargin: 25
                        text: qsTr("Ask anything — this talks to your local claude CLI.")
                        color: root.cMuted
                        font: Tokens.font.mono.small
                    }

                    StyledText {
                        Layout.leftMargin: 25
                        text: "cwd: " + Paths.home
                        color: root.cMuted
                        font: Tokens.font.mono.small
                    }

                    // Waves once when the splash appears, then settles into
                    // breathing — and dozes off if you leave it sitting there.
                    ClaudeMascot {
                        id: splashMascot

                        property string mood: "wave"

                        Layout.topMargin: Tokens.spacing.large
                        Layout.leftMargin: 25

                        mascotSize: 56
                        markColor: root.cCoral
                        holeColor: root.cSurface
                        animation: mood

                        onFinished: mood = "idle"
                        onVisibleChanged: if (visible)
                            mood = "wave"

                        Timer {
                            running: splashMascot.visible
                            interval: 45000
                            onTriggered: splashMascot.mood = "sleep"
                        }
                    }
                }
            }

            // ── Composer, drawn like the CLI's bordered prompt box ────
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 42

                radius: Tokens.rounding.small
                color: "transparent"
                border.width: 1
                border.color: promptInput.activeFocus ? root.cCoral : root.cBorder

                Behavior on border.color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Tokens.padding.medium
                    anchors.rightMargin: Tokens.padding.medium
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: ">"
                        color: root.busy ? root.cCoral : root.cMuted
                        font: Tokens.font.mono.small
                    }

                    // Own placeholder — StyledTextField's built-in one floats up
                    // as an outlined label and would cut through the border.
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        StyledText {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter

                            visible: promptInput.text === "" && !root.busy
                            text: qsTr("Try \"explain this error\"")
                            color: root.cMuted
                            font: Tokens.font.mono.small
                        }

                        StyledTextField {
                            id: promptInput

                            anchors.fill: parent

                            leftPadding: 0
                            rightPadding: 0
                            topPadding: 0
                            bottomPadding: 0

                            enabled: !root.busy && root.ready
                            placeholderText: ""
                            color: root.cText
                            font: Tokens.font.mono.small
                            background: null
                            focus: true

                            onVisibleChanged: if (visible)
                                forceActiveFocus()

                            onAccepted: {
                                const text = this.text;
                                this.text = "";
                                root.send(text);
                            }
                        }
                    }
                }
            }

            // ── Status line ───────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.padding.medium
                spacing: Tokens.spacing.small

                // Lifting while it thinks, a hop when the answer lands.
                ClaudeMascot {
                    Layout.alignment: Qt.AlignVCenter

                    mascotSize: 22
                    markColor: root.busy ? root.cCoral : root.cMuted
                    holeColor: root.cSurface
                    animation: root.busy ? "curl" : root.mascotMood

                    onFinished: root.mascotMood = "idle"
                }

                StyledText {
                    text: root.busy ? qsTr("Thinking…") + " (" + root.elapsed + "s)" : "⏵⏵ " + qsTr("ready")
                    color: root.busy ? root.cCoral : root.cMuted
                    font: Tokens.font.mono.small
                }

                Item {
                    Layout.fillWidth: true
                }

                StyledText {
                    text: "claude -p"
                    color: root.cMuted
                    font: Tokens.font.mono.small
                }
            }
        }
    }
}
