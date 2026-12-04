import QtQuick
import Quickshell
import Quickshell.Io

// Real sound settings (pactl): output and input devices, volume, mute
Item {
    id: root
    property var plugin
    property var store
    property var panel

    width: parent ? parent.width : 360
    implicitHeight: col.implicitHeight

    property var info: ({ sinks: [], sources: [] })
    property real wantSink: -1
    property real wantSrc: -1

    readonly property var sink: pick(info.sinks)
    readonly property var source: pick(info.sources)
    readonly property string headerTitle: "Sound"
    readonly property string headerSub: sink ? sink.desc.toUpperCase() : "NO OUTPUT"

    function pick(list) {
        for (var i = 0; i < list.length; i++) if (list[i].default) return list[i]
        return list.length > 0 ? list[0] : null
    }

    function act(args) {
        if (actProc.running) return
        actProc.command = ["bash", Quickshell.shellPath("scripts/audio-act.sh")].concat(args.map(function (a) { return String(a) }))
        actProc.running = true
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.shellPath("scripts/audio-info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var o = JSON.parse(text)
                    // do not jump the slider while the user is dragging it
                    if (root.wantSink >= 0 && root.sink) for (var i = 0; i < o.sinks.length; i++) if (o.sinks[i].name === root.sink.name) o.sinks[i].volume = root.sink.volume
                    if (root.wantSrc >= 0 && root.source) for (var j = 0; j < o.sources.length; j++) if (o.sources[j].name === root.source.name) o.sources[j].volume = root.source.volume
                    root.info = o
                } catch (e) { }
            }
        }
    }

    Process {
        id: actProc
        onExited: (exitCode, exitStatus) => afterAct.restart()
    }

    Timer {
        id: afterAct
        interval: 500
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    // volume sliders: write at most every 90 ms
    Timer {
        id: volTimer
        interval: 90
        onTriggered: {
            if (actProc.running) { volTimer.restart(); return }
            if (root.wantSink >= 0 && root.sink) {
                root.act(["sink-volume", root.sink.name, Math.round(root.wantSink)])
                root.wantSink = -1
            } else if (root.wantSrc >= 0 && root.source) {
                root.act(["source-volume", root.source.name, Math.round(root.wantSrc)])
                root.wantSrc = -1
            }
        }
    }

    Timer {
        interval: 3000
        running: root.panel && root.panel.opened
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!infoProc.running) infoProc.running = true
    }

    function patch(listName, name, vol) {
        var o = { sinks: info.sinks.slice(), sources: info.sources.slice() }
        o[listName] = o[listName].map(function (d) {
            return d.name === name ? { name: d.name, desc: d.desc, volume: vol, mute: d.mute, default: d.default } : d
        })
        info = o
    }

    Column {
        id: col
        width: root.width
        spacing: 12

        Text {
            text: "OUTPUT"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            visible: root.sink !== null
            WaterHSlider {
                width: (col.width - 8) * 0.72
                label: "VOLUME"
                value: root.sink ? root.sink.volume / 100 : 0
                valueText: root.sink ? root.sink.volume + "%" : ""
                onMoved: v => {
                    var pct = Math.round(v * 100)
                    root.wantSink = pct
                    root.patch("sinks", root.sink.name, pct)
                    volTimer.restart()
                }
            }
            WaterToggle {
                width: (col.width - 8) * 0.28
                height: 46
                compact: true
                glyph: root.sink && root.sink.mute ? "MUTED" : "MUTE"
                level: root.sink && root.sink.mute ? 1.0 : 0.0
                onClicked: root.act(["sink-mute", root.sink.name])
            }
        }
        Repeater {
            model: root.info.sinks
            WaterToggle {
                required property var modelData
                width: col.width
                height: 46
                label: modelData.desc
                sub: modelData.default ? "Default output" : "Tap to use"
                level: modelData.default ? 1.0 : 0.0
                onClicked: root.act(["default-sink", modelData.name])
            }
        }

        Text {
            topPadding: 6
            text: "INPUT"
            color: "#bfe6fa"
            font.pixelSize: 10
            font.letterSpacing: 2
            font.family: "monospace"
        }
        Row {
            spacing: 8
            visible: root.source !== null
            WaterHSlider {
                width: (col.width - 8) * 0.72
                label: "MIC"
                value: root.source ? root.source.volume / 100 : 0
                valueText: root.source ? root.source.volume + "%" : ""
                onMoved: v => {
                    var pct = Math.round(v * 100)
                    root.wantSrc = pct
                    root.patch("sources", root.source.name, pct)
                    volTimer.restart()
                }
            }
            WaterToggle {
                width: (col.width - 8) * 0.28
                height: 46
                compact: true
                glyph: root.source && root.source.mute ? "MUTED" : "MUTE"
                level: root.source && root.source.mute ? 1.0 : 0.0
                onClicked: root.act(["source-mute", root.source.name])
            }
        }
        Repeater {
            model: root.info.sources
            WaterToggle {
                required property var modelData
                width: col.width
                height: 46
                label: modelData.desc
                sub: modelData.default ? "Default input" : "Tap to use"
                level: modelData.default ? 1.0 : 0.0
                onClicked: root.act(["default-source", modelData.name])
            }
        }
        Text {
            visible: root.info.sinks.length === 0
            text: "pactl found no audio devices"
            color: "#9fd2ee"
            font.pixelSize: 11
            font.family: "monospace"
        }
    }
}
