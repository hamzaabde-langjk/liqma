import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Volume + mute (PipeWire service) and bass (PipeWire filter-chain, see config/zephyr-bass.conf)
Item {
    id: root
    visible: false
    width: 0
    height: 0

    // ---------- volume / mute ----------
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: !!(sink && sink.audio)
    readonly property real volume: available ? Math.min(sink.audio.volume, 1.0) : 0
    readonly property bool muted: available ? sink.audio.muted : false

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    function setVolume(v) {
        if (!available) return
        var nv = Math.max(0, Math.min(1, v))
        if (sink.audio.muted && nv > 0) sink.audio.muted = false
        sink.audio.volume = nv
    }

    function toggleMute() {
        if (!available) return
        sink.audio.muted = !sink.audio.muted
    }

    // ---------- bass ----------
    property real bass: 0.5                       // 0..1, 0.5 = flat
    readonly property real bassDb: (bass - 0.5) * 24   // -12 .. +12 dB
    property bool bassAvailable: false
    property bool bassDirty: false

    function setBass(v) {
        var nv = Math.max(0, Math.min(1, v))
        if (Math.abs(nv - 0.5) < 0.02) nv = 0.5   // snap to flat
        bass = nv
        bassTimer.restart()
    }

    Timer {
        id: bassTimer
        interval: 90
        onTriggered: root.applyBass()
    }

    function applyBass() {
        if (bassProc.running) {
            bassDirty = true
            return
        }
        bassProc.command = ["bash", Quickshell.shellPath("scripts/bass-set.sh"), bassDb.toFixed(1)]
        bassProc.running = true
    }

    Process {
        id: bassProc
        onExited: (exitCode, exitStatus) => {
            if (root.bassDirty) {
                root.bassDirty = false
                root.applyBass()
            }
        }
    }

    // is the virtual bass sink installed?
    function checkBass() {
        if (!bassCheck.running) bassCheck.running = true
    }

    Process {
        id: bassCheck
        command: ["bash", "-c", "pactl list short sinks | grep -q zephyr_bass_sink"]
        onExited: (exitCode, exitStatus) => { root.bassAvailable = (exitCode === 0) }
    }

    Component.onCompleted: checkBass()
}
