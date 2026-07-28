import QtQuick
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services
import qs.utils
import "../../mascot"

Item {
    id: root

    // What the logo is doing. It sits perfectly still as the plain mark until
    // you touch it, so the bar stays quiet.
    property string mood: ""

    implicitWidth: Math.round(Tokens.font.body.large.pointSize * 1.2)
    implicitHeight: Math.round(Tokens.font.body.large.pointSize * 1.2)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onEntered: root.mood = "wave"
        onExited: root.mood = ""
        onClicked: {
            root.mood = "celebrate";
            const screenState = ShellState.forActive();
            screenState.launcher = !screenState.launcher;
        }
    }

    Loader {
        asynchronous: true
        anchors.centerIn: parent
        sourceComponent: claudeCodeLogo
    }

    Component {
        id: claudeCodeLogo

        // The rig draws the same rectangles as assets/claude-code.svg, so with
        // nothing playing this is the mark, unchanged.
        ClaudeMascot {
            mascotSize: Math.round(Tokens.font.body.large.pointSize * 1.5)
            markColor: Colours.palette.m3primary
            holeColor: Colours.palette.m3surface

            animation: root.mood
            playing: root.mood !== ""

            onFinished: root.mood = ""
        }
    }

    Component {
        id: caelestiaLogo

        Logo {
            implicitWidth: Math.round(Tokens.font.body.large.pointSize * 1.6)
            implicitHeight: Math.round(Tokens.font.body.large.pointSize * 1.6)
        }
    }

    Component {
        id: distroIcon

        ColouredIcon {
            source: SysInfo.osLogo
            implicitSize: Math.round(Tokens.font.body.large.pointSize * 1.2)
            colour: Colours.palette.m3tertiary
        }
    }
}
