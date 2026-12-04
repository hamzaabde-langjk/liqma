import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs as Shell

// Right wall of water (controls + Omarchy plugin manager) and the hover-only left dock.
Scope {
    id: root

    property bool open: false
    property bool openedByHover: false
    property bool manager: false          // true = plugin manager instead of the controls
    property int tab: 0                   // plugin manager: 0 = enabled, 1 = disabled

    // 0 = hidden, 1 = shown (animated)
    property real slide: open ? 1.0 : 0.0
    Behavior on slide { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }

    readonly property real panelW: 340
    readonly property real screenW: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    readonly property real screenH: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property real winTop: Shell.ZSettings.barAtTop ? Shell.ZSettings.barHeight - overlap : 0
    readonly property real overlap: Shell.ZSettings.barAtTop ? 20 : 0   // reaches up into the top bar so there is no cut corner
    readonly property bool anyPressed: volSlider.pressed || bassSlider.pressed || lightSlider.pressed || fishSim.dragging

    function toScreen(pt) {
        return Qt.point(screenW - win.width + pt.x, winTop + pt.y)
    }

    onOpenChanged: {
        if (open) {
            audioCtl.checkBass()
            plugins.refresh()
            if (openedByHover) closeTimer.restart()
        } else {
            manager = false
        }
    }

    // qs ipc call sidebar toggle
    IpcHandler {
        target: "sidebar"
        function toggle(): void { root.openedByHover = false; root.open = !root.open }
        function show(): void { root.openedByHover = false; root.open = true }
        function hide(): void { root.open = false }
    }

    // thin invisible strip on the right edge: pointer there = open
    PanelWindow {
        anchors.right: true
        implicitWidth: 3
        implicitHeight: 360
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-ui"

        HoverHandler {
            onHoveredChanged: {
                if (hovered && !root.open && Shell.ZSettings.sidebarHover) {
                    root.openedByHover = true
                    root.open = true
                }
            }
        }
    }

    PanelWindow {
        id: win
        visible: root.open || root.slide > 0.002
        anchors {
            top: true
            bottom: true
            right: true
        }
        margins {
            top: Shell.ZSettings.barAtTop ? Shell.ZSettings.barHeight - root.overlap : 0
            bottom: Shell.ZSettings.bottomInset
        }
        implicitWidth: root.panelW
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zephyr-ui"

        // input only below the overlap, so the top bar underneath keeps its clicks
        mask: Region { item: maskBox }
        Item {
            id: maskBox
            x: panel.x
            y: root.overlap + 4
            width: panel.width
            height: win.height - root.overlap - 4
        }

        // shared controllers
        AudioControl { id: audioCtl }
        BrightnessControl {
            id: brightCtl
            active: true
        }
        SystemControl {
            id: sysCtl
            active: true
        }
        OmarchyPlugins { id: plugins }
        AudioTexture { id: atex }

        Timer {
            id: closeTimer
            interval: 1200
            onTriggered: {
                if (root.open && root.openedByHover && !hov.hovered && !root.anyPressed)
                    root.open = false
            }
        }

        Item {
            id: panel
            width: root.panelW
            height: win.height
            x: win.width - root.panelW * root.slide      // flush with the screen edge
            opacity: Math.min(1, root.slide * 1.8)

            HoverHandler {
                id: hov
                onHoveredChanged: if (!hovered) closeTimer.restart()
            }

            property real t: 0
            property real hoverAmt: hov.hovered ? 1.0 : 0.0
            Behavior on hoverAmt { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
            property real mouseX: 0
            property real mouseY: height * 0.5
            Behavior on mouseY { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Connections {
                target: hov
                function onPointChanged() {
                    panel.mouseX = hov.point.position.x
                    panel.mouseY = hov.point.position.y
                }
            }

            FrameAnimation {
                running: root.slide > 0.002
                onTriggered: panel.t += Math.min(frameTime, 0.05)
            }

            FishSim {
                id: fishSim
                w: panel.width
                h: panel.height
                count: Shell.ZSettings.fishCount
                active: root.slide > 0.002 || anyOut
                pointerX: hov.hovered ? panel.mouseX : -1000
                pointerY: hov.hovered ? panel.mouseY : -1000
                screenW: root.screenW
                screenH: root.screenH
                panelOriginX: root.screenW - win.width + panel.x
                panelOriginY: root.winTop
                panelOpen: root.slide > 0.9
                topInset: Shell.ZSettings.topInset
                bottomInset: Shell.ZSettings.bottomInset
                onWantSidebar: {
                    if (!root.open) {
                        root.openedByHover = true
                        root.open = true
                    }
                }
            }

            ShaderEffect {
                anchors.fill: parent
                property real time: panel.t
                property real mouseY: panel.mouseY
                property real hover: panel.hoverAmt
                property real flip: 0.0
                property real edgeBase: 40.0
                property real audioAmp: 10.0 * Shell.ZSettings.edgeScale
                property real barMax: Shell.ZSettings.neonBars ? 120.0 * Shell.ZSettings.barScale : 0.0
                property real topFade: Shell.ZSettings.barAtTop ? 40.0 : 0.0
                property real capR: Shell.ZSettings.barAtTop ? 40.0 : 0.0
                property real fishCount: Shell.ZSettings.fishCount
                property vector4d fa0: fishSim.fa0
                property vector4d fb0: fishSim.fb0
                property vector4d fa1: fishSim.fa1
                property vector4d fb1: fishSim.fb1
                property vector4d fa2: fishSim.fa2
                property vector4d fb2: fishSim.fb2
                property vector4d fa3: fishSim.fa3
                property vector4d fb3: fishSim.fb3
                property vector4d fa4: fishSim.fa4
                property vector4d fb4: fishSim.fb4
                property vector4d fa5: fishSim.fa5
                property vector4d fb5: fishSim.fb5
                property vector4d fa6: fishSim.fa6
                property vector4d fb6: fishSim.fb6
                property vector4d fa7: fishSim.fa7
                property vector4d fb7: fishSim.fb7
                property vector2d resolution: Qt.vector2d(width, height)
                property variant audio: atex.texture
                fragmentShader: Qt.resolvedUrl("WaterPanel.frag.qsb")
            }

            // =============== controls ===============
            Item {
                id: mainView
                anchors.fill: parent
                opacity: root.manager ? 0 : 1
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

                Item {
                    id: content
                    width: root.panelW
                    height: 572
                    y: root.overlap + (parent.height - root.overlap - height) / 2

                    Text {
                        text: "CONTROL"
                        color: "#f2fbff"
                        font.pixelSize: 12
                        font.letterSpacing: 3
                        font.bold: true
                        x: 54
                        y: 6
                    }
                    WaterToggle {
                        x: 242
                        y: 0
                        width: 76
                        height: 26
                        compact: true
                        glyph: "PLUGINS"
                        active: root.slide > 0.002
                        onClicked: root.manager = true
                    }

                WaterSlider {
                    id: volSlider
                    x: 54
                    y: 30
                    width: 76
                    height: 300
                    active: root.slide > 0.002
                    value: audioCtl.volume
                    hue: 0.0
                    dimmed: audioCtl.muted || !audioCtl.available
                    interactive: audioCtl.available
                    onMoved: v => audioCtl.setVolume(v)
                }
                Column {
                    x: 54
                    y: 336
                    width: 76
                    spacing: 2
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: !audioCtl.available ? "n/a" : (audioCtl.muted ? "muted" : Math.round(audioCtl.volume * 100) + "%")
                        color: "#f2fbff"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "VOLUME"
                        color: "#cdeeff"
                        font.pixelSize: 10
                        font.letterSpacing: 2
                    }
                }

                WaterSlider {
                    id: bassSlider
                    x: 148
                    y: 30
                    width: 76
                    height: 300
                    active: root.slide > 0.002
                    value: audioCtl.bass
                    hue: 1.0
                    dimmed: !audioCtl.bassAvailable
                    interactive: audioCtl.bassAvailable
                    onMoved: v => audioCtl.setBass(v)
                }
                Column {
                    x: 148
                    y: 336
                    width: 76
                    spacing: 2
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: !audioCtl.bassAvailable ? "setup" : ((audioCtl.bassDb >= 0 ? "+" : "") + audioCtl.bassDb.toFixed(0) + " dB")
                        color: "#f2fbff"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "BASS"
                        color: "#cdeeff"
                        font.pixelSize: 10
                        font.letterSpacing: 2
                    }
                }

                WaterSlider {
                    id: lightSlider
                    x: 242
                    y: 30
                    width: 76
                    height: 300
                    active: root.slide > 0.002
                    value: brightCtl.value
                    hue: 2.9
                    dimmed: !brightCtl.available
                    interactive: brightCtl.available
                    onMoved: v => brightCtl.setValue(v)
                }
                Column {
                    x: 242
                    y: 336
                    width: 76
                    spacing: 2
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: !brightCtl.available ? "n/a" : Math.round(brightCtl.value * 100) + "%"
                        color: "#f2fbff"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "LIGHT"
                        color: "#cdeeff"
                        font.pixelSize: 10
                        font.letterSpacing: 2
                    }
                }

                WaterToggle {
                    x: 54
                    y: 392
                    active: root.slide > 0.002
                    label: "MUTE"
                    sub: audioCtl.muted ? "On" : "Off"
                    level: audioCtl.muted ? 1.0 : 0.0
                    unavailable: !audioCtl.available
                    onClicked: audioCtl.toggleMute()
                }

                WaterToggle {
                    x: 194
                    y: 392
                    active: root.slide > 0.002
                    label: "WI-FI"
                    sub: sysCtl.wifi ? "On" : "Off"
                    level: sysCtl.wifi ? 1.0 : 0.0
                    onClicked: sysCtl.toggle("wifi")
                }

                WaterToggle {
                    x: 54
                    y: 456
                    active: root.slide > 0.002
                    label: "BLUETOOTH"
                    sub: sysCtl.bt ? "On" : "Off"
                    level: sysCtl.bt ? 1.0 : 0.0
                    onClicked: sysCtl.toggle("bt")
                }

                WaterToggle {
                    x: 194
                    y: 456
                    active: root.slide > 0.002
                    label: "NIGHT"
                    sub: sysCtl.night ? "On" : "Off"
                    level: sysCtl.night ? 1.0 : 0.0
                    onClicked: sysCtl.toggle("night")
                }

                WaterToggle {
                    x: 54
                    y: 520
                    active: root.slide > 0.002
                    label: "DND"
                    sub: sysCtl.dnd ? "On" : "Off"
                    level: sysCtl.dnd ? 1.0 : 0.0
                    onClicked: sysCtl.toggle("dnd")
                }

                WaterToggle {
                    x: 194
                    y: 520
                    active: root.slide > 0.002
                    label: "POWER"
                    sub: sysCtl.power === "power-saver" ? "Saver" : (sysCtl.power === "performance" ? "Performance" : "Balanced")
                    level: sysCtl.power === "power-saver" ? 0.33 : (sysCtl.power === "performance" ? 1.0 : 0.66)
                    onClicked: sysCtl.toggle("power")
                }

                }
            }

            // =============== Omarchy plugin manager ===============
            Item {
                id: managerView
                anchors.fill: parent
                opacity: root.manager ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

                Item {
                    width: root.panelW
                    height: 572
                    y: root.overlap + (parent.height - root.overlap - height) / 2

                    Text {
                        text: "PLUGINS"
                        color: "#f2fbff"
                        font.pixelSize: 12
                        font.letterSpacing: 3
                        font.bold: true
                        x: 54
                        y: 6
                    }
                    WaterToggle {
                        x: 242
                        y: 0
                        width: 76
                        height: 26
                        compact: true
                        glyph: "BACK"
                        active: root.slide > 0.002
                        onClicked: root.manager = false
                    }

                    // tabs: enabled / disabled plugins
                    WaterToggle {
                        x: 54
                        y: 40
                        width: 128
                        height: 30
                        compact: true
                        glyph: "ENABLED " + plugins.enabledList.length
                        level: root.tab === 0 ? 1.0 : 0.0
                        active: root.slide > 0.002
                        onClicked: root.tab = 0
                    }
                    WaterToggle {
                        x: 190
                        y: 40
                        width: 128
                        height: 30
                        compact: true
                        glyph: "DISABLED " + plugins.disabledList.length
                        level: root.tab === 1 ? 1.0 : 0.0
                        active: root.slide > 0.002
                        onClicked: root.tab = 1
                    }

                    Text {
                        text: "Tap = enable / disable.  Dot = pin to the left bar."
                        color: "#cdeeff"
                        font.pixelSize: 10
                        x: 54
                        y: 80
                    }

                    ListView {
                        x: 54
                        y: 102
                        width: 264
                        height: 470
                        clip: true
                        spacing: 6
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.tab === 0 ? plugins.enabledList : plugins.disabledList

                        delegate: Item {
                            id: row
                            required property var modelData
                            width: 264
                            height: 44

                            WaterToggle {
                                width: 232
                                height: 44
                                active: root.slide > 0.002
                                label: row.modelData.name
                                sub: plugins.confirmId === row.modelData.id ? "Tap again to disable" : row.modelData.kinds
                                level: row.modelData.enabled ? 1.0 : 0.0
                                onClicked: plugins.request(row.modelData.id)
                            }
                            PinButton {
                                x: 240
                                y: 12
                                pinned: plugins.isPinned(row.modelData.id)
                                onClicked: plugins.togglePin(row.modelData.id)
                            }
                        }
                    }
                }
            }

            // fish that are held or free are drawn above the controls too
            FishLayer {
                anchors.fill: parent
                z: 500
                sim: fishSim
                origin: Qt.vector2d(fishSim.panelOriginX, fishSim.panelOriginY)
            }

            Item {
                id: fhit0
                readonly property vector4d s: fishSim.sa0
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit0.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(0, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(0, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(0, p.x, p.y) }
                }
            }

            Item {
                id: fhit1
                readonly property vector4d s: fishSim.sa1
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit1.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(1, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(1, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(1, p.x, p.y) }
                }
            }

            Item {
                id: fhit2
                readonly property vector4d s: fishSim.sa2
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit2.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(2, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(2, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(2, p.x, p.y) }
                }
            }

            Item {
                id: fhit3
                readonly property vector4d s: fishSim.sa3
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit3.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(3, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(3, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(3, p.x, p.y) }
                }
            }

            Item {
                id: fhit4
                readonly property vector4d s: fishSim.sa4
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit4.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(4, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(4, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(4, p.x, p.y) }
                }
            }

            Item {
                id: fhit5
                readonly property vector4d s: fishSim.sa5
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit5.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(5, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(5, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(5, p.x, p.y) }
                }
            }

            Item {
                id: fhit6
                readonly property vector4d s: fishSim.sa6
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit6.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(6, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(6, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(6, p.x, p.y) }
                }
            }

            Item {
                id: fhit7
                readonly property vector4d s: fishSim.sa7
                readonly property bool mine: s.w === 0 || s.w === 2
                width: mine ? s.z * 0.85 : 0
                height: mine ? s.z * 0.5 : 0
                x: s.x - fishSim.panelOriginX - width / 2
                y: s.y - fishSim.panelOriginY - height / 2
                z: 600
                MouseArea {
                    anchors.fill: parent
                    enabled: fhit7.mine && root.slide > 0.9
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.beginDrag(7, p.x, p.y) }
                    onPositionChanged: mouse => { if (pressed) { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.dragTo(7, p.x, p.y) } }
                    onReleased: mouse => { var p = root.toScreen(mapToItem(null, mouse.x, mouse.y)); fishSim.endDrag(7, p.x, p.y) }
                }
            }
        }
    }

    LeftDock {
        store: plugins
        audio: audioCtl
        brightness: brightCtl
        keepOpen: pluginPanel.opened || settingsWin.opened
        onPluginClicked: (p, y) => pluginPanel.toggleFor(p, y)
        onSettingsRequested: settingsWin.toggle()
    }

    FishOverlay { sim: fishSim }

    Switcher { id: switcherOverlay }

    SettingsWindow {
        id: settingsWin
        store: plugins
        switcher: switcherOverlay
    }

    PluginPanel {
        id: pluginPanel
        store: plugins
    }
}
