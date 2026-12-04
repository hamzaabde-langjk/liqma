import QtQuick
import Quickshell
import Quickshell.Wayland
import qs as Shell

// Left water bar (hover only, or always visible from Settings).
// Top: clock and live info gauges. Then pinned Omarchy plugins, then open windows.
// Bottom: the SET button for the settings window.
Scope {
    id: root

    property var store
    property var audio
    property var brightness
    property bool keepOpen: false          // true while a plugin panel / settings is open

    signal pluginClicked(var plugin, real y)
    signal settingsRequested()

    property bool open: false
    readonly property bool pinned: !Shell.ZSettings.dockHover
    property real slide: (open || pinned) ? 1.0 : 0.0
    Behavior on slide { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

    readonly property real dockW: 112
    readonly property real overlap: Shell.ZSettings.barAtTop ? 20 : 0   // reaches up into the top bar so there is no cut corner

    onOpenChanged: {
        if (open) {
            if (store) store.refresh()
            closeTimer.restart()
        }
    }

    // thin hot-edge on the left side of the screen (below the top bar)
    PanelWindow {
        anchors {
            left: true
            top: true
            bottom: true
        }
        margins {
            top: Shell.ZSettings.topInset
            bottom: Shell.ZSettings.bottomInset
        }
        implicitWidth: 2
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-ui"

        HoverHandler {
            onHoveredChanged: if (hovered) root.open = true
        }
    }

    PanelWindow {
        id: win
        visible: root.open || root.slide > 0.002
        anchors {
            left: true
            top: true
            bottom: true
        }
        margins {
            top: Shell.ZSettings.barAtTop ? Shell.ZSettings.barHeight - root.overlap : 0
            bottom: Shell.ZSettings.bottomInset
        }
        implicitWidth: root.dockW
        color: "transparent"
        exclusionMode: root.pinned ? ExclusionMode.Auto : ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-ui"

        // input only below the overlap, so the top bar underneath keeps its clicks
        mask: Region { item: maskBox }
        Item {
            id: maskBox
            x: body.x
            y: root.overlap + 4
            width: body.width
            height: win.height - root.overlap - 4
        }

        Timer {
            id: closeTimer
            interval: 1000
            onTriggered: {
                if (root.open && !hov.hovered && !root.keepOpen && !root.pinned) root.open = false
            }
        }

        AudioTexture { id: atex }
        SysInfo {
            id: sysinfo
            active: root.slide > 0.002
        }

        Item {
            id: clockTick
            property var now: new Date()
            Timer {
                interval: 10000
                running: root.slide > 0.002
                repeat: true
                triggeredOnStart: true
                onTriggered: clockTick.now = new Date()
            }
        }

        Item {
            id: body
            width: root.dockW
            height: win.height
            x: -root.dockW * (1.0 - root.slide)
            opacity: Math.min(1, root.slide * 1.8)

            property real t: 0
            property real hoverAmt: hov.hovered ? 1.0 : 0.0
            Behavior on hoverAmt { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
            property real mouseY: height * 0.5
            Behavior on mouseY { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            HoverHandler {
                id: hov
                onHoveredChanged: if (!hovered) closeTimer.restart()
            }
            Connections {
                target: hov
                function onPointChanged() { body.mouseY = hov.point.position.y }
            }

            FrameAnimation {
                running: root.slide > 0.002
                onTriggered: body.t += Math.min(frameTime, 0.05)
            }

            ShaderEffect {
                anchors.fill: parent
                property real time: body.t
                property real mouseY: body.mouseY
                property real hover: body.hoverAmt
                property real flip: 1.0
                property real edgeBase: 36.0
                property real audioAmp: 8.0 * Shell.ZSettings.edgeScale
                property real barMax: Shell.ZSettings.neonBars ? 22.0 * Shell.ZSettings.barScale : 0.0
                property real topFade: Shell.ZSettings.barAtTop ? 40.0 : 0.0
                property real capR: Shell.ZSettings.barAtTop ? 36.0 : 0.0
                property real fishCount: 0
                property vector4d fa0: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb0: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa1: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb1: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa2: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb2: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa3: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb3: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa4: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb4: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa5: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb5: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa6: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb6: Qt.vector4d(0, 0, 0, 0)
                property vector4d fa7: Qt.vector4d(0, 0, 0, 0)
                property vector4d fb7: Qt.vector4d(0, 0, 0, 0)
                property vector2d resolution: Qt.vector2d(width, height)
                property variant audio: atex.texture
                fragmentShader: Qt.resolvedUrl("WaterPanel.frag.qsb")
            }

            Flickable {
                x: 8
                y: root.overlap + 14
                width: 52
                height: parent.height - root.overlap - 14 - 76
                contentWidth: 52
                contentHeight: col.height
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: col
                    x: 4
                    width: 44
                    spacing: 8

                    // ---- clock ----
                    Text {
                        width: 44
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatTime(clockTick.now, "hh:mm")
                        color: "#f2fbff"
                        font.pixelSize: 15
                        font.bold: true
                        font.family: "monospace"
                    }
                    Text {
                        width: 44
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(clockTick.now, "ddd d")
                        color: "#cdeeff"
                        font.pixelSize: 9
                        font.letterSpacing: 1
                        font.family: "monospace"
                    }

                    // ---- info gauges ----
                    InfoGauge {
                        visible: sysinfo.data.bat !== null
                        label: sysinfo.data.status === "Charging" ? "BAT +" : "BAT"
                        valueText: sysinfo.data.bat + "%"
                        level: sysinfo.data.bat / 100
                        dimmed: sysinfo.data.bat <= 15 && sysinfo.data.status !== "Charging"
                        active: root.slide > 0.002
                    }
                    InfoGauge {
                        label: "VOL"
                        valueText: !root.audio || !root.audio.available ? "n/a" : (root.audio.muted ? "MUTE" : Math.round(root.audio.volume * 100) + "%")
                        level: root.audio ? root.audio.volume : 0
                        dimmed: !root.audio || !root.audio.available || root.audio.muted
                        active: root.slide > 0.002
                        wheelEnabled: true
                        onClicked: if (root.audio) root.audio.toggleMute()
                        onWheeled: dir => { if (root.audio) root.audio.setVolume(root.audio.volume + dir * 0.03) }
                    }
                    InfoGauge {
                        label: "LIGHT"
                        valueText: !root.brightness || !root.brightness.available ? "n/a" : Math.round(root.brightness.value * 100) + "%"
                        level: root.brightness ? root.brightness.value : 0
                        dimmed: !root.brightness || !root.brightness.available
                        active: root.slide > 0.002
                        wheelEnabled: true
                        onWheeled: dir => { if (root.brightness) root.brightness.setValue(root.brightness.value + dir * 0.04) }
                    }
                    InfoGauge {
                        label: "CPU"
                        valueText: sysinfo.data.cpu + "%"
                        level: sysinfo.data.cpu / 100
                        active: root.slide > 0.002
                    }
                    InfoGauge {
                        label: "RAM"
                        valueText: sysinfo.data.ram + "%"
                        level: sysinfo.data.ram / 100
                        active: root.slide > 0.002
                    }
                    InfoGauge {
                        visible: sysinfo.data.temp !== null
                        label: "TEMP"
                        valueText: sysinfo.data.temp + "C"
                        level: Math.min(1, sysinfo.data.temp / 100)
                        dimmed: false
                        active: root.slide > 0.002
                    }

                    Rectangle {
                        width: 30
                        height: 2
                        radius: 1
                        x: 7
                        color: "#66d8f2ff"
                    }

                    // ---- pinned Omarchy plugins ----
                    Repeater {
                        model: root.store ? root.store.pinnedList : []
                        WaterToggle {
                            required property var modelData
                            width: 44
                            height: 44
                            compact: true
                            glyph: modelData.initials
                            level: modelData.enabled ? 1.0 : 0.0
                            dimmed: !modelData.enabled
                            active: root.slide > 0.002
                            onClicked: {
                                if (!modelData.enabled) root.store.request(modelData.id)
                                else root.pluginClicked(modelData, mapToItem(null, 0, height / 2).y + (Shell.ZSettings.barAtTop ? Shell.ZSettings.barHeight - root.overlap : 0))
                            }
                            onSecondaryClicked: root.store.request(modelData.id)
                        }
                    }

                    Rectangle {
                        width: 30
                        height: 2
                        radius: 1
                        x: 7
                        color: "#66d8f2ff"
                    }

                    // ---- open windows ----
                    Repeater {
                        model: ToplevelManager.toplevels
                        Item {
                            id: wnd
                            required property var modelData
                            width: 44
                            height: 44

                            property var entry: DesktopEntries.heuristicLookup(modelData.appId)
                            property string iconName: entry && entry.icon ? entry.icon : modelData.appId

                            Rectangle {
                                anchors.fill: parent
                                radius: 22
                                color: wnd.modelData.activated ? "#6658b8ff" : "#26d8f2ff"
                                border.width: wnd.modelData.activated ? 2 : 1
                                border.color: "#aaf2fbff"
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                            Image {
                                anchors.centerIn: parent
                                width: 26
                                height: 26
                                sourceSize: Qt.size(52, 52)
                                fillMode: Image.PreserveAspectFit
                                source: Quickshell.iconPath(wnd.iconName, "application-x-executable")
                            }

                            scale: wma.pressed ? 0.94 : 1.0
                            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                            MouseArea {
                                id: wma
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: mouse => {
                                    if (mouse.button === Qt.MiddleButton) wnd.modelData.close()
                                    else wnd.modelData.activate()
                                }
                            }
                        }
                    }
                }
            }

            // ---- settings button ----
            WaterToggle {
                x: 12
                y: parent.height - 62
                width: 44
                height: 44
                compact: true
                glyph: "SET"
                active: root.slide > 0.002
                onClicked: root.settingsRequested()
            }
        }
    }
}
