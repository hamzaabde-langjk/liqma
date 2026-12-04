import QtQuick
import Quickshell
import Quickshell.Io

// battery, cpu, ram, temperature (scripts/sysinfo.py)
Item {
    id: root
    visible: false
    width: 0
    height: 0

    property bool active: false
    property var data: ({ bat: null, status: "", cpu: 0, ram: 0, temp: null })

    Process {
        id: proc
        command: ["python3", Quickshell.shellPath("scripts/sysinfo.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.data = JSON.parse(text) } catch (e) { }
            }
        }
    }

    Timer {
        interval: 3000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
