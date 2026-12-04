import QtQuick
import Quickshell
import Quickshell.Io

// Omarchy toggles and idle timings (omarchy toggle ..., ~/.config/omarchy/shell.json)
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    property var info: ({ nightlight: false, dnd: false, idle: false, screensaverOn: true, barOn: true,
                          suspendOn: true, screensaver: 150, lock: 300 })
    property real wantSs: -1
    property real wantLock: -1
    property string status: ""

    readonly property string headerTitle: "Omarchy"
    readonly property string headerSub: "TOGGLES AND IDLE"

    function fmt(secs) {
        var m = Math.floor(secs / 60)
        var s = secs % 60
        return m > 0 ? (s > 0 ? m + "m " + s + "s" : m + "m") : s + "s"
    }

    function act(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/omarchy-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/omarchy-info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var o = JSON.parse(text)
                    if (root.wantSs >= 0) o.screensaver = root.info.screensaver
                    if (root.wantLock >= 0) o.lock = root.info.lock
                    root.info = o
                } catch (e) { }
            }
        }
    }

    Process {
        id: actProc
        stdout: StdioCollector { id: actOut }
        stderr: StdioCollector { id: actErr }
        onExited: (exitCode, exitStatus) => {
            var msg = (actErr.text + " " + actOut.text).trim()
            root.status = exitCode === 0 ? msg : ("Failed: " + msg)
            afterAct.restart()
        }
    }

    Timer {
        id: afterAct
        interval: 700
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    // idle sliders: write once the slider rests
    Timer {
        id: idleTimer
        interval: 700
        onTriggered: {
            if (actProc.running) { idleTimer.restart(); return }
            if (root.wantSs >= 0) {
                root.act(["idle-set", "screensaver", Math.round(root.wantSs)])
                root.wantSs = -1
            } else if (root.wantLock >= 0) {
                root.act(["idle-set", "lock", Math.round(root.wantLock)])
                root.wantLock = -1
            }
        }
    }

    Timer {
        interval: 4000
        running: root.panel && root.panel.opened
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    function setIdle(key, secs) {
        var o = { nightlight: info.nightlight, dnd: info.dnd, idle: info.idle, screensaverOn: info.screensaverOn,
                  barOn: info.barOn, suspendOn: info.suspendOn, screensaver: info.screensaver, lock: info.lock }
        o[key] = secs
        info = o
        idleTimer.restart()
    }

    Column {
        id: col
        width: root.width
        spacing: 12

        Text {
            text: "TOGGLES"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Grid {
            columns: 2
            columnSpacing: 10
            rowSpacing: 10
            width: col.width
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "NIGHT LIGHT"
                sub: root.info.nightlight ? "On  4000K" : "Off"
                level: root.info.nightlight ? 1.0 : 0.0
                onClicked: root.act(["nightlight"])
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "SILENCE NOTIFICATIONS"
                sub: root.info.dnd ? "On" : "Off"
                level: root.info.dnd ? 1.0 : 0.0
                onClicked: root.act(["dnd"])
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "STAY AWAKE"
                sub: root.info.idle ? "On  no idle lock" : "Off"
                level: root.info.idle ? 1.0 : 0.0
                onClicked: root.act(["idle"])
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "SCREENSAVER"
                sub: root.info.screensaverOn ? "Enabled" : "Disabled"
                level: root.info.screensaverOn ? 1.0 : 0.0
                onClicked: root.act(["screensaver"])
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "TOP BAR"
                sub: root.info.barOn ? "Visible" : "Hidden"
                level: root.info.barOn ? 1.0 : 0.0
                onClicked: root.act(["bar"])
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "SUSPEND"
                sub: root.info.suspendOn ? "In the menu" : "Hidden"
                level: root.info.suspendOn ? 1.0 : 0.0
                onClicked: root.act(["suspend"])
            }
            WaterToggle {
                width: (col.width - 10) / 2
                height: 48
                label: "TOUCHPAD"
                sub: "Tap to switch"
                onClicked: root.act(["touchpad"])
            }
        }

        Text {
            topPadding: 6
            text: "IDLE  (seconds counted from the moment you stop)"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        WaterHSlider {
            width: col.width
            label: "SCREENSAVER AFTER"
            value: (root.info.screensaver - 30) / 870
            valueText: root.fmt(root.info.screensaver)
            onMoved: v => {
                var secs = Math.round((30 + v * 870) / 10) * 10
                root.wantSs = secs
                root.setIdle("screensaver", secs)
            }
        }
        WaterHSlider {
            width: col.width
            label: "LOCK AFTER"
            value: (root.info.lock - 60) / 1740
            valueText: root.fmt(root.info.lock)
            onMoved: v => {
                var secs = Math.round((60 + v * 1740) / 10) * 10
                root.wantLock = secs
                root.setIdle("lock", secs)
            }
        }

        Text {
            visible: root.status !== ""
            width: col.width
            wrapMode: Text.WordWrap
            text: root.status
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
        Text {
            width: col.width
            wrapMode: Text.WordWrap
            text: "Idle times are saved in ~/.config/omarchy/shell.json (a backup is kept as shell.json.zephyr-bak). The shell reloads them by itself."
            color: "#9fd2ee"
            font.pixelSize: 10
            font.family: "monospace"
        }
    }
}
