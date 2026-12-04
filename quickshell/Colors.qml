pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // أسماء خصائص فريدة لتجنب التعارض مع Quickshell signals
    readonly property color cPrimary: "#ffb68e"
    readonly property color cOnPrimary: "#1e1e2e"
    readonly property color cSecondary: "#f5c2e7"
    readonly property color cTertiary: "#89b4fa"
    readonly property color cSurface: "#313244"
    readonly property color cSurfaceBright: "#45475a"
    readonly property color cBackground: "#1e1e2e"
    readonly property color cText: "#cdd6f4"
    readonly property color cSubtext: "#a6adc8"
}
