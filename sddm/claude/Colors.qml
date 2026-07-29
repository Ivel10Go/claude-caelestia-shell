pragma Singleton
import QtQuick

// The Claude palette, under the names the theme's Main.qml already uses.
// Those names come from Catppuccin by way of the matugen template this theme
// was derived from; they are kept so Main.qml needs no renaming, but the values
// are the ones in scheme/claude/main/dark.txt.
QtObject {
    readonly property color base: "#1f1e1d"        // background
    readonly property color crust: "#141312"       // surfaceContainerLowest
    readonly property color mantle: "#232221"      // surfaceContainerLow
    readonly property color text: "#f5f4ef"        // onBackground
    readonly property color subtext0: "#8f8b82"    // outline
    readonly property color surface0: "#1f1e1d"    // surface
    readonly property color surface1: "#3e3e3b"    // surfaceVariant
    readonly property color surface2: "#262624"    // surfaceContainer

    readonly property color mauve: "#d97757"       // primary — the coral accent
    readonly property color red: "#ffb4ab"         // error
    readonly property color peach: "#ebdbbc"       // tertiary
    readonly property color blue: "#d4a27f"        // secondary
    readonly property color green: "#8f4529"       // primaryContainer
}
